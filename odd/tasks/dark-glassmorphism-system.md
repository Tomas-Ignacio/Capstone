# Dark Glassmorphism UI System

Objective: Apply a consistent premium dark glassmorphism and soft-neumorphism visual system to Finanzas App without changing its financial data behavior.
Branch: `feat/dark-glassmorphism-system` · Delivery strategy: `ask-on-risk` · Test runner: `flutter test` and `dart analyze lib test`.
Forecast: more than 400 authored lines across foundation, dashboard, and leaf routes; commits will be sliced by coherent visual behavior.

## Specs

S1. "Transformar la interfaz de usuario de la aplicación de finanzas existente en un sistema de diseño moderno, premium y altamente intuitivo, aplicando una estética coherente de \"Glassmorphism oscuro\" y \"sutil neumorfismo\" a todas las pantallas y componentes."

S2. "Fondo: Negro profundo ( `#000000` o `#121212`) con un sutil gradiente de profundidad (más claro en el centro, oscuro en los bordes)." "Cyan neón vibrante (`#00FFFF`)" is the primary accent, "Morado lavanda (`#9B59B6`)" is the secondary accent, and text retains white titles, neutral descriptions, green income, and red expenses.

S3. "Tarjetas (Cards): Utilizar fondos oscuros semitransparentes con un desenfoque (blur) detrás." "Aplicar un \"borde de luz\" sutil" and soft depth without reducing legibility or system text scaling.

S4. "Barra de Navegación Inferior: Fondo oscuro translúcido con un desenfoque (blur) fuerte." Active icons and labels use cyan and the existing navigation remains accessible.

S5. "Patrimonio disponible": the line chart uses a translucent cyan area, readable data points and halo. "Tarjetas de Ingreso/Gasto/Ahorro" retain clear green/red/lavender semantic roles.

S6. "Gráfico de Barras: Reemplazar los puntos por barras estilizadas" with rounded edges, subtle gradients, visible ordered amounts, a highlighted current month labeled "Actual", and a dotted horizontal monthly-average reference based on the six displayed data buckets.

S7. "Distribución de Gastos (Gráfica Circular):" add depth while accurately representing the included categories; avoid misleading totals when only top categories are shown.

S8. "Asistente Inteligente:" uses clearer dark cards, cyan borders and meaningful status icons. It remains rule-based unless the user separately authorizes a real AI integration.

S9. "Botón circular flotante con gradiente (cyan a morado) y sombra pronunciada" for the quick action. Forms, detail, category and savings screens use the shared visual system without altering their workflows.

S10. Existing debug-only demo-data controls, their confirmation behavior, and their six-month financial scenario must remain intact. No UI refactor may stage unrelated temporary artifacts or documents.

## Tasks

- T1 · S1-S4, S9 · inline · COMPLETE · RED: missing GlassSurface import; GREEN: `flutter test test/glass_surface_test.dart`; commit pending.
- T2 · S5-S8, S10 · inline · COMPLETE · RED exception: visual composition has no deterministic pre-existing widget test; GREEN: `flutter test test/glass_surface_test.dart`, `flutter test`, and `dart analyze lib test` all pass. HomeScreen now follows the supplied dashboard reference while preserving the existing data behavior.
- T3 · S1-S4, S9 · inline · COMPLETE · RED exception: shared visual composition has no deterministic pre-existing widget test; GREEN: `dart analyze lib test` and the full Flutter suite pass. Transaction creation, transaction detail, categories, and savings goals now use the shared palette, transparent scaffolds, focal glass surfaces, and gradient actions without changing their flows.
- T4 · S1-S10 · inline · PARTIAL · `flutter test test/glass_surface_test.dart`, `flutter test`, `dart analyze lib test`, and `flutter build apk --debug` passed. Narrow-layout visual validation remains pending because no Android emulator or USB device is currently attached.

## Log

L1 · 2026-11-19 · User request verbatim:

"### Prompt de Diseño para el Sistema de la App de Finanzas (Estilo \"Neumórfico/Glassmorphism Oscuro\")

**Objetivo del Prompt:** Transformar la interfaz de usuario de la aplicación de finanzas existente en un sistema de diseño moderno, premium y altamente intuitivo, aplicando una estética coherente de \"Glassmorphism oscuro\" y \"sutil neumorfismo\" a todas las pantallas y componentes.

**I. Principios Generales de Estilo (Aplicables a toda la App):**

1. **Paleta de Colores:** Mantener la base oscura, pero potenciar los colores de acento.
   - **Fondo:** Negro profundo ( `#000000` o `#121212`) con un sutil gradiente de profundidad (más claro en el centro, oscuro en los bordes).
   - **Acentos (Primarios):** Cyan neón vibrante (`#00FFFF`) para elementos clave y el mes actual.
   - **Acentos (Secundarios):** Morado lavanda (`#9B59B6`) para elementos complementarios e historial.
   - **Texto:** Blanco puro para títulos, gris claro para descripciones, verde para ingresos, rojo para gastos.
   - **Bordes y Separadores:** Bordes muy finos, translúcidos, con un tono cian/morado muy suave para definir elementos.
2. **Efecto de Profundidad (Glassmorphism + Sombras):**
   - **Tarjetas (Cards):** Utilizar fondos oscuros semitransparentes con un desenfoque (blur) detrás. Aplicar un \"borde de luz\" sutil (un resplandor interior de 1px en tono cian claro).
   - **Sombras (Neumorfismo Suave):** Utilizar sombras dobles: una sombra proyectada (drop shadow) oscura y difusa para separar el elemento del fondo, y una \"luz reflejada\" (highlight shadow) interna muy sutil en el borde superior e izquierdo de los elementos interactivos para darles volumen.
3. **Tipografía:** Usar una fuente sans-serif moderna, geométrica y limpia (como Poppins, Inter o Roboto).
   - **Títulos Grandes:** Negrita, tamaño considerable (para impacto).
   - **Valores Monetarios:** Muy grandes, legibles, a menudo en blanco o en el color de acento (Verde/Rojo).
   - **Etiquetas:** Tamaño pequeño a mediano, peso regular, color gris neutro.

**II. Detalles de los Componentes Clave (Ejemplos de aplicación):**

1. **Barra de Navegación Inferior:**
   - **Efecto:** Fondo oscuro translúcido con un desenfoque (blur) fuerte.
   - **Iconos:** Pasarlos de un estado plano a uno con volumen (pequeño resplandor interior al estar activos, usando el color cyan). La etiqueta de texto activa cambia de color a cyan.
2. **Tarjetas de Resumen (Patrimonio, Ingresos/Gastos):**
   - **\"Patrimonio disponible\":** El gráfico de línea debe ser más orgánico, con un degradado translúcido debajo (cyan claro desvaneciéndose a negro). Los puntos de datos deben tener un pequeño halo de luz.
   - **Tarjetas de Ingreso/Gasto/Ahorro (Verdes/Rojas/Moradas):** Darles un fondo oscuro con un borde de color sutil (1px). Los números deben tener un resplandor sutil del color del indicador.
3. **Sección de Gastos por Mes (El cambio más importante - Aplicar a todas las gráficas):**
   - **Gráfico de Barras:** Reemplazar los puntos por barras estilizadas (esquinas redondeadas, degradados de color sutil).
   - **Mes Actual (Nov):** Debe ser la barra más brillante, en color cyan, con un pequeño indicador flotante de \"Actual\" y el monto.
   - **Línea de Referencia:** Incluir una línea de puntos horizontal que indique el \"Promedio\" de gasto mensual.
   - **Textos de Valor:** Los montos deben colocarse de forma ordenada y visible sobre cada barra, con el valor actual resaltado en tamaño y color.
4. **Distribución de Gastos (Gráfica Circular):**
   - **Efecto:** Darle volumen. Los sectores de la dona no son planos, tienen un ligero gradiente de profundidad y un borde metálico sutil. Los iconos de categoría son blancos y más detallados.
5. **Asistente Inteligente:**
   - **Efecto:** Las tarjetas deben usar un fondo más oscuro con bordes nítidos cyan, con un pequeño icono de estrella o advertencia que resplandece.
6. **Botón de Acción Rápida (+):**
   - **Efecto:** Botón circular flotante con gradiente (cyan a morado) y sombra pronunciada para que parezca \"fuera\" de la pantalla."

L2 · 2026-11-19 · Read-only mapping identified one shared HomeScreen source for all four tabs, private Home-only glass helpers, and existing data-driven custom charts. Existing demo-data changes are unstaged and must be preserved.

L3 · 2026-11-19 · T1 added a reusable palette, clipped glass surface, depth background, and updated app theme. The focused GlassSurface test passes and `dart analyze lib test` has no issues. The existing demo-data files remain unstaged and outside this task's commit surface.

L4 · 2026-11-19 · User provided a concrete dashboard reference with a luminous balance card, horizontal quick actions, six-month bars with an average guide and current-month marker, a category ring, highlighted movements, a gradient action button, and translucent bottom navigation. T2 adapts the existing data-driven HomeScreen to that reference without changing financial calculations.

L5 · 2026-11-19 · T2 completed the visual dashboard migration. It uses the shared clipped blur surface for focal cards, preserves the six-month and category calculations, labels the current month and average, includes an explicit `Otros` donut segment for accurate totals, and keeps the existing debug demo-data behavior untouched. Static analysis and the full nine-test Flutter suite pass.

L6 · 2026-11-19 · T3 migrated transaction creation/detail, categories, and savings goals to the shared dark glass system. The APK compiles successfully. T4 remains partial solely because an emulator or USB device is not attached for the final narrow-screen visual pass.

L7 · 2026-11-19 · User requested visibly less uniform monthly demo spending and clearer category-ring segmentation. The six-month scenario now totals approximately $716k, $1.25M, $838k, $1.416M, $692k, and $1.126M, including an explicit September home repair. The ring uses dark separators and solid segments rather than a white-ending gradient. A new deterministic test pins the low, high, and September-spike months; analysis and all nine tests pass.
