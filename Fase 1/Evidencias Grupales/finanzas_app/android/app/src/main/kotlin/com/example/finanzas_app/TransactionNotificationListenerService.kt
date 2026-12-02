package com.example.finanzas_app

import android.app.Notification
import android.content.ComponentName
import android.content.ContentValues
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Detecta exclusivamente las notificaciones emitidas por Banco Demo durante
 * pruebas. No procesa mensajes de bancos reales ni de otras aplicaciones.
 */
class TransactionNotificationListenerService : NotificationListenerService() {
    companion object {
        private const val BANK_DEMO_PACKAGE = "com.capstone.banco_demo"
        private const val PREFS_NAME = "detector_transacciones"
        private const val PROCESSED_KEYS = "notificaciones_procesadas"
        private const val MAX_PROCESSED_KEYS = 100
        private val amountPattern = Regex(
            """(?:Compra aprobada por|Abono recibido por)\s*\$\s*([0-9.]+(?:,[0-9]{1,2})?)""",
            RegexOption.IGNORE_CASE,
        )
        private val receivedTransferPattern = Regex(
            """has recibido una transferencia de\s+(.+?)\s+por\s+\$\s*([0-9.]+(?:,[0-9]{1,2})?)\s+a\s+tu\s+cuentarut""",
            RegexOption.IGNORE_CASE,
        )
        private val sentTransferPattern = Regex(
            """has realizado una transferencia a\s+(.+?)\s+por\s+\$\s*([0-9.]+(?:,[0-9]{1,2})?)""",
            RegexOption.IGNORE_CASE,
        )
    }

    override fun onNotificationPosted(notification: StatusBarNotification) {
        if (notification.packageName != BANK_DEMO_PACKAGE) return

        val key = notification.key
        if (wasAlreadyProcessed(key)) return

        val message = notification.notification.extras
            .getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?.toString()
            ?.takeIf { it.isNotBlank() }
            ?: notification.notification.extras
                .getCharSequence(Notification.EXTRA_TEXT)
                ?.toString()
                ?.takeIf { it.isNotBlank() }
            ?: return

        val transaction = parseTransaction(message) ?: return
        if (saveTransaction(transaction, key, message)) {
            markAsProcessed(key)
            sendBroadcast(
                Intent(MainActivity.ACTION_TRANSACTION_REGISTERED).setPackage(packageName),
            )
        }
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        requestRebind(
            ComponentName(this, TransactionNotificationListenerService::class.java),
        )
    }

    private fun parseTransaction(message: String): DetectedTransaction? {
        sentTransferPattern.find(message)?.let { transferMatch ->
            val amount = transferMatch.groupValues[2]
                .replace(".", "")
                .replace(',', '.')
                .toDoubleOrNull()
                ?: return null
            return DetectedTransaction(
                amount = amount,
                type = "gasto",
                category = "Otro",
                description = "Transferencia enviada: ${transferMatch.groupValues[1].trim()}",
            )
        }

        receivedTransferPattern.find(message)?.let { transferMatch ->
            val amount = transferMatch.groupValues[2]
                .replace(".", "")
                .replace(',', '.')
                .toDoubleOrNull()
                ?: return null
            return DetectedTransaction(
                amount = amount,
                type = "ingreso",
                category = "Otro ingreso",
                description = "Transferencia recibida: ${transferMatch.groupValues[1].trim()}",
            )
        }

        val amountMatch = amountPattern.find(message) ?: return null
        val amount = amountMatch.groupValues[1]
            .replace(".", "")
            .replace(',', '.')
            .toDoubleOrNull()
            ?: return null

        return when {
            message.startsWith("Compra aprobada por", ignoreCase = true) -> {
                val merchant = message.substringAfter(" en ", "Compra Banco Demo")
                    .trim()
                    .trimEnd('.')
                DetectedTransaction(
                    amount = amount,
                    type = "gasto",
                    category = categoryForExpense(merchant),
                    description = merchant,
                )
            }
            message.startsWith("Abono recibido por", ignoreCase = true) -> {
                val detail = message.substringAfter(":", "Abono Banco Demo")
                    .trim()
                    .trimEnd('.')
                DetectedTransaction(
                    amount = amount,
                    type = "ingreso",
                    category = if (detail.contains("sueldo", ignoreCase = true)) "Sueldo" else "Otro ingreso",
                    description = detail,
                )
            }
            else -> null
        }
    }

    private fun categoryForExpense(merchant: String): String {
        return when {
            merchant.contains("supermercado", ignoreCase = true) -> "Comida"
            merchant.contains("transporte", ignoreCase = true) -> "Transporte"
            else -> "Otro"
        }
    }

    private fun saveTransaction(
        transaction: DetectedTransaction,
        notificationKey: String,
        rawMessage: String,
    ): Boolean {
        val databaseFile = File(getDatabasePath("finanzas.db").path)
        if (!databaseFile.exists()) return false

        var database: SQLiteDatabase? = null
        return try {
            val writableDatabase = SQLiteDatabase.openDatabase(
                databaseFile.path,
                null,
                SQLiteDatabase.OPEN_READWRITE,
            )
            database = writableDatabase
            writableDatabase.beginTransaction()
            if (isNotificationRecorded(writableDatabase, notificationKey)) return false

            val institutionId = findOrCreateInstitution(
                writableDatabase,
                "Banco Demo",
                "demo",
            )
            val accountId = findOrCreateAccount(
                database = writableDatabase,
                institutionId = institutionId,
                name = "Cuenta de demostración",
                type = "cuenta",
                identifier = "DEMO",
            )
            val categoryId = findCategoryId(
                writableDatabase,
                transaction.category,
                transaction.type,
            )
                ?: return false
            val values = ContentValues().apply {
                put("categoria_id", categoryId)
                put("cuenta_id", accountId)
                put("monto", transaction.amount)
                put("fecha", SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date()))
                put("descripcion", transaction.description)
                put("tipo", transaction.type)
                put("origen", "automatico")
                put("estado", "confirmado")
                put("institucion", "Banco Demo")
                put("hora", SimpleDateFormat("HH:mm:ss", Locale.US).format(Date()))
            }
            val transactionId = writableDatabase.insertOrThrow(
                "transaccion",
                null,
                values,
            )
            val notificationValues = ContentValues().apply {
                put("clave_notificacion", notificationKey)
                put("paquete_origen", BANK_DEMO_PACKAGE)
                put("contenido", rawMessage)
                put(
                    "fecha_detectada",
                    SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date()),
                )
                put("estado", "procesada")
                put("transaccion_id", transactionId)
                put("institucion_id", institutionId)
            }
            writableDatabase.insertOrThrow(
                "notificacion_detectada",
                null,
                notificationValues,
            )
            writableDatabase.setTransactionSuccessful()
            true
        } catch (_: Exception) {
            false
        } finally {
            if (database?.inTransaction() == true) database?.endTransaction()
            database?.close()
        }
    }

    private fun isNotificationRecorded(
        database: SQLiteDatabase,
        notificationKey: String,
    ): Boolean {
        database.rawQuery(
            "SELECT 1 FROM notificacion_detectada WHERE clave_notificacion = ? LIMIT 1",
            arrayOf(notificationKey),
        ).use { cursor ->
            return cursor.moveToFirst()
        }
    }

    private fun findOrCreateInstitution(
        database: SQLiteDatabase,
        name: String,
        type: String,
    ): Long {
        database.rawQuery(
            "SELECT id FROM institucion_financiera WHERE nombre = ? LIMIT 1",
            arrayOf(name),
        ).use { cursor ->
            if (cursor.moveToFirst()) return cursor.getLong(0)
        }
        return database.insertOrThrow(
            "institucion_financiera",
            null,
            ContentValues().apply {
                put("nombre", name)
                put("tipo", type)
            },
        )
    }

    private fun findOrCreateAccount(
        database: SQLiteDatabase,
        institutionId: Long,
        name: String,
        type: String,
        identifier: String,
    ): Long {
        database.rawQuery(
            "SELECT id FROM cuenta_financiera WHERE institucion_id = ? AND nombre = ? LIMIT 1",
            arrayOf(institutionId.toString(), name),
        ).use { cursor ->
            if (cursor.moveToFirst()) return cursor.getLong(0)
        }
        return database.insertOrThrow(
            "cuenta_financiera",
            null,
            ContentValues().apply {
                put("institucion_id", institutionId)
                put("nombre", name)
                put("tipo", type)
                put("identificador", identifier)
                put("activa", 1)
            },
        )
    }

    private fun findCategoryId(
        database: SQLiteDatabase,
        categoryName: String,
        type: String,
    ): Int? {
        database.rawQuery(
            "SELECT id FROM categoria WHERE nombre = ? AND tipo = ? LIMIT 1",
            arrayOf(categoryName, type),
        ).use { cursor ->
            return if (cursor.moveToFirst()) cursor.getInt(0) else null
        }
    }

    private fun wasAlreadyProcessed(key: String): Boolean {
        return getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
            .getStringSet(PROCESSED_KEYS, emptySet())
            ?.contains(key)
            ?: false
    }

    private fun markAsProcessed(key: String) {
        val preferences = getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
        val keys = preferences.getStringSet(PROCESSED_KEYS, emptySet())
            ?.toMutableList()
            ?: mutableListOf()
        keys.remove(key)
        keys.add(key)
        preferences.edit()
            .putStringSet(PROCESSED_KEYS, keys.takeLast(MAX_PROCESSED_KEYS).toSet())
            .apply()
    }

    private data class DetectedTransaction(
        val amount: Double,
        val type: String,
        val category: String,
        val description: String,
    )
}
