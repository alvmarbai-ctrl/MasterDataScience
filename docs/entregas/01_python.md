# Entrega 1 — Python: Fuentes de datos, EDA y limpieza

- **Proyecto:** AgroSmart Predict
- **Código ejecutable:**
  - Análisis individual Hugging Face: [`notebooks/01_eda_plantvillage.ipynb`](../../notebooks/01_eda_plantvillage.ipynb)
  - Pipeline unificado (4 fuentes y clima): [`notebooks/02_eda_fuentes_clima.ipynb`](../../notebooks/02_eda_fuentes_clima.ipynb)
- **Instrucciones de datos:** [`data/README.md`](../../data/README.md)

---

## 1. Qué datos necesitamos y para qué

Tras evaluar las alternativas de la Actividad 0, elegimos **AgroSmart Predict** con el dataset `mohanty/PlantVillage` por su disponibilidad inmediata, acceso abierto sin bloqueos legales y alto volumen de registros reales (`162.916` muestras). Para abordar el proyecto estructuramos los datos en **dos bloques analíticos independientes**, evitando mezclar variables sin vínculo causal directo:

- **Bloque 1 — Reconocimiento visual de patologías foliares (Fuentes H, A y B):**
  - **Fuente H — `mohanty/PlantVillage` (Hugging Face):** catálogo completo (`162.916` registros repartidos en `train` y `test`), del cual extraemos la especie de cultivo, el diagnóstico de enfermedad, el estado sano/enfermo y el tipo de procesamiento de imagen.
  - **Fuentes A y B — Datasets de PlantVillage en Kaggle** (`mohitsingh1804/plantvillage` con `54.305` imágenes y `adilmubashirchaudhry/plant-village-dataset` con `61.914` archivos / `20.638` imágenes únicas): aportan los ficheros físicos de hojas en color y permiten auditar solapamientos entre repositorios.
  - *Objetivo del bloque:* entrenar y evaluar modelos capaces de reconocer si una hoja está sana o presenta una enfermedad concreta.
- **Bloque 2 — Contexto agrometeorológico regional (Fuente C):**
  - **Fuente C — Open-Meteo Historical Weather API:** serie histórica horaria (`262.920` registros entre `2018-01-01` y `2023-12-31`) de temperatura, humedad relativa y precipitación en 5 regiones agrícolas de referencia.
  - *Objetivo del bloque:* caracterizar de forma descriptiva las condiciones ambientales favorables al desarrollo de patologías (por ejemplo, acumulación de horas con humedad ≥ 90 %).
- **Separación metodológica y limitaciones detectadas:**
  - La versión del dataset en Hugging Face almacena las rutas jerárquicas y etiquetas del catálogo (`text`), sin tensores de píxeles (cubiertos mediante las fuentes de Kaggle).
  - **No cruce imagen–clima:** ninguna fuente de fotografías incluye coordenadas GPS ni fecha de captura. Por ello, **no se cruzan ni se utilizan los datos meteorológicos para explicar los casos individuales de las fotos**; ambos bloques se mantienen separados tanto en la capa Silver (`plantvillage_silver.csv` y `openmeteo_daily_silver.csv`) como en el modelado posterior.
  - Por buenas prácticas de versionado (`.gitignore`), ni las imágenes ni los ficheros CSV completos se suben a GitHub, sino el código reproducible que los genera automáticamente.

---

## 2. Fichas de las fuentes de datos

### 2.1 Fuente H — `mohanty/PlantVillage` (Hugging Face)

- **Origen y acceso:**
  - *Proveedor:* Repositorio público en Hugging Face (`mohanty/PlantVillage`), basado en el proyecto académico PlantVillage (Penn State University).
  - *Enlace:* https://huggingface.co/datasets/mohanty/PlantVillage
  - *Método de obtención:* Descarga automatizada en Python mediante la función `load_dataset("mohanty/PlantVillage", "default")` de la librería `datasets`. No requiere credenciales ni API Key.
  - *Formato:* DatasetDict de Hugging Face exportado a CSV sin modificar en `data/raw/plantvillage_raw.csv`.
  - *Pasos para reproducir:* Ejecutar las celdas de `notebooks/01_eda_plantvillage.ipynb` (o `02_eda_fuentes_clima.ipynb`) con conexión a internet.
- **Condiciones de uso:**
  - *Licencia y condiciones:* El dataset PlantVillage fue publicado originalmente bajo dominio público / licencia abierta para investigación académica y desarrollo de herramientas agrícolas (ver ficha en https://huggingface.co/datasets/mohanty/PlantVillage).
  - *Uso y redistribución:* Permite su descarga, transformación y análisis con fines académicos no comerciales. Para mantener el repositorio ligero y respetar buenas prácticas, no se suben los ficheros CSV completos a GitHub, sino el código reproducible que los genera automáticamente.
- **Protección y privacidad:**
  - No contiene datos personales, sensibles ni confidenciales de agricultores ni explotaciones privadas (únicamente rutas internas de clasificación botánica y fitosanitaria).
  - No existen restricciones de RGPD; los resultados agregados y gráficos pueden publicarse libremente en el repositorio.
- **Frecuencia y cobertura:**
  - *Frecuencia:* Dataset histórico estático (no tiene actualización periódica ni en tiempo real).
  - *Cobertura:* Abarca **14 especies agrícolas** (tomate, naranja, soja, uva, maíz, manzana, patata, frambuesa, etc.) y **38 clases** entre patologías fúngicas, bacterianas y víricas, además de muestras sanas.
  - *Adecuación al producto:* Es idóneo para construir la base taxonómica de cultivos y patologías y entrenar clasificadores visuales.
- **Granularidad y variables:**
  - *Unidad de registro (fila):* Una imagen catalogada de una hoja de cultivo en una variante específica (`Color`, `Grayscale` o `Segmented`).
  - *Identificadores:* Clave compuesta por (`tipo_imagen`, `cultivo`, `enfermedad`, `nombre_archivo`).
  - *Variables principales:* `nombre_archivo` (string), `split` (string: `train`/`test`), `tipo_imagen` (string), `cultivo` (string), `enfermedad` (string), `es_sana` (boolean) y `ruta_original` / `ruta_relativa` (string).

### 2.2 Fuente A — `mohitsingh1804/plantvillage` (Kaggle)

- **Origen y acceso:**
  - *Enlace:* https://www.kaggle.com/datasets/mohitsingh1804/plantvillage
  - *Método de obtención:* Descarga automatizada mediante `kagglehub.dataset_download("mohitsingh1804/plantvillage")` y catalogación en `data/raw/kaggle_a_catalog_raw.csv`.
  - *Formato:* Estructura de carpetas `PlantVillage/<split>/<Cultivo___Enfermedad>/<archivo>` con particiones `train` (`43.444`, 80 %) y `val` (`10.861`, 20 %).
- **Condiciones de uso y privacidad:** Licencia abierta de uso académico en Kaggle (dominio público / CC0 según ficha del repositorio). Contiene únicamente fotografías de hojas, sin datos personales ni implicaciones de RGPD.
- **Frecuencia, cobertura y granularidad:** Dataset estático con **54.305 imágenes** en color (`256×256 px`), **14 cultivos** y **38 clases**. Cada fila del catálogo representa una imagen física en color (`tipo_imagen = No indicado`).

### 2.3 Fuente B — `adilmubashirchaudhry/plant-village-dataset` (Kaggle)

- **Origen y acceso:**
  - *Enlace:* https://www.kaggle.com/datasets/adilmubashirchaudhry/plant-village-dataset
  - *Método de obtención:* Descarga automatizada mediante `kagglehub.dataset_download("adilmubashirchaudhry/plant-village-dataset")` y catalogación en `data/raw/kaggle_b_catalog_raw.csv`.
  - *Formato:* Contiene `PlantVillageDataset/train_val_test/{train,val,test}` (`14.437` / `2.073` / `4.128`) más dos carpetas adicionales sin split (`41.276` archivos) que replican exactamente las mismas imágenes.
- **Condiciones de uso y privacidad:** Licencia abierta para investigación en Kaggle; sin datos personales.
- **Frecuencia, cobertura y granularidad:** Dataset estático que cubre **3 cultivos** (`Pepper Bell`, `Potato`, `Tomato`) en **15 clases**. Totaliza `61.914` archivos que corresponden a **20.638 imágenes únicas** en color (`256×256 px`), presentando nombres de carpeta heterogéneos (`Tomato_Bacterial_spot`, `Pepper__bell___...`) que se armonizan en limpieza.

### 2.4 Fuente C — Open-Meteo Historical Weather API

- **Origen y acceso:**
  - *Enlace y endpoint:* https://open-meteo.com/en/docs/historical-weather-api (`https://archive-api.open-meteo.com/v1/archive` mediante peticiones HTTP GET en Python, sin API Key).
  - *Formato:* Respuesta JSON convertida a DataFrame y exportada sin modificar a `data/raw/openmeteo_hourly_raw.csv`.
- **Condiciones de uso y privacidad:** API gratuita para uso académico no comercial con atribución a Open-Meteo; datos meteorológicos sin información personal.
- **Frecuencia, cobertura y granularidad:** Serie histórica horaria (`2018-01-01` a `2023-12-31`) de reanálisis en malla para 5 puntos agrícolas de referencia con las variables `temperature_2m` (°C), `relative_humidity_2m` (%) y `precipitation` (mm). Granularidad `raw = (región, hora)` y `silver = (región, día)`.

---

## 3. EDA básico e inspección de calidad

### Análisis de la fuente principal (`mohanty/PlantVillage`)

Al inspeccionar la muestra completa descargada (`129.783` filas en `train` y `33.133` filas en `test`; `162.916` filas en total):
- **Estructura original:** El dataset original solo contiene una columna (`text`) con rutas tipo `Raw/Color/Raspberry___Healthy/A37F34F7-022D-46...`. Fue necesario parsear esa cadena por `/` y `___` para obtener variables analizables.
- **Valores ausentes y formatos:** Se verificaron `0` valores nulos en `text` y se comprobó que `0` registros presentaban una estructura de carpetas distinta a 4 niveles.
- **Duplicados:** Se detectaron `0` registros duplicados exactos.
- **Distribución y desbalanceo de clases:** Como muestra el gráfico exploratorio, existe un fuerte desbalanceo entre cultivos (*Tomato* concentra `54.480` registros, seguido de *Orange* con `16.521` y *Soybean* con `15.270`, frente a cultivos minoritarios como *Raspberry* con `1.113`). Asimismo, predominan las hojas con patología frente a las hojas sanas (`27,78 %` sanas frente a `72,22 %` enfermas). Por último, el catálogo triplica registros al incluir variantes `Segmented` (`54.306`), `Color` (`54.305`) y `Grayscale` (`54.305`), lo cual debe filtrarse antes de entrenar para no contar tres veces la misma hoja.

![Resumen EDA PlantVillage](../img/eda_plantvillage.png)

### Diagnóstico comparativo entre fuentes de imagen (H, A y B) y clima (C)

| Aspecto | Fuente H (Hugging Face) | Fuente A (Kaggle) | Fuente B (Kaggle) |
| :--- | :--- | :--- | :--- |
| **Archivos catalogados (Raw)** | 162.916 | 54.305 | 61.914 (20.638 únicos) |
| **Cultivos / Clases** | 14 cultivos / 38 clases | 14 cultivos / 38 clases | 3 cultivos / 15 clases |
| **Valores nulos** | 0 | 0 | 0 |
| **Duplicados exactos de ruta** | 0 | 0 | 0 |
| **Duplicados internos por imagen** | 0 (triplicada por variante) | 0 | 41.276 (copias en carpetas sin split) |
| **Rutas con estructura != 4 niveles** | 0 | — | — |
| **Tipos de imagen** | Segmented 54.306, Color 54.305, Grayscale 54.305 | Solo color (`No indicado`) | Solo color (`No indicado`) |
| **Resolución de imagen** | No disponible (solo rutas) | 256×256 px (muestra de 300) | 256×256 px (muestra de 300) |
| **Splits** | `train` 129.783 / `test` 33.133 | `train` 43.444 / `val` 10.861 | `train` 14.437 / `val` 2.073 / `test` 4.128 / sin split 41.276 |

- **Solapamiento entre fuentes y riesgo de fuga de datos (*data leakage*):** Al comparar los identificadores de hoja física (`clave_hoja`):
  - **H (`Color`) ∩ A:** **54.305 de 54.305 (100 %)** — la fuente A contiene exactamente las mismas imágenes en color catalogadas en H.
  - **A ∩ B y H (`Color`) ∩ B:** **20.634 de 20.638 (99,98 %)** — B es prácticamente un subconjunto de A y H, aportando solo **4 imágenes distintas**.
  - **Total de hojas físicas únicas (`clave_hoja`):** **54.305** hojas distintas (`54.309` filas marcadas con `es_canonica = True`; `129.244` filas base marcadas como solapadas entre fuentes).
  - **Incompatibilidad de particiones originales:** H, A y B reparten las mismas fotografías de forma distinta entre `train`, `val` y `test`. Si se entrenara usando los splits originales sin deduplicar por hoja física, la misma fotografía aparecería tanto en entrenamiento como en evaluación.
- **Clima histórico (Fuente C — bloque independiente):**
  - **Filas horarias:** `262.920` (5 regiones × 2.191 días × 24 h) con `0` valores nulos, `0` duplicados por `(region, fecha_hora)` y `0` días incompletos (`10.955` días completos en Silver).
  - **Rangos físicos:** Temperatura de `−31,6` a `45,6 °C`, humedad relativa de `4` a `100 %` y precipitación máxima de `34,1 mm/h`, todos meteorológicamente plausibles.

![Resumen EDA AgroSmart](../img/eda_agrosmart_fuentes.png)

---

## 4. Pipeline de limpieza con Python

### 4.1 Pipeline base Hugging Face (`notebooks/01_eda_plantvillage.ipynb`)

1. **Carga:** Descarga los splits `train` y `test`, los unifica preservando `split` y guarda `data/raw/plantvillage_raw.csv` intacto.
2. **Transformaciones:**
   - Limpia espacios en blanco extremos (`.str.strip()`) sin modificar las mayúsculas de los UUID de archivo para no romper la trazabilidad con el fichero original.
   - Descompone la ruta en `tipo_imagen`, `cultivo`, `enfermedad` y `nombre_archivo`, y crea la variable booleana `es_sana`.
   - Normaliza las cadenas de `cultivo` y `enfermedad` sustituyendo guiones bajos (`_`) por espacios.
   - Filtra rutas mal formadas (si las hubiera) y elimina duplicados exactos.
3. **Validación y salida:** Ejecuta aserciones automáticas (`assert`) verificando 0 nulos, 0 duplicados por clave compuesta y tipos de datos correctos.

### 4.2 Pipeline unificado y control anti-fuga (`notebooks/02_eda_fuentes_clima.ipynb`)

1. **Bloque 1 — Catálogo de imágenes y partición sin fuga de datos (`plantvillage_silver.csv`):**
   - Convierte H, A y B a un esquema común y parsea clases probando los separadores `___`, `__` y `_`.
   - Normaliza nombres de cultivo (`Corn_(maize)` → `Corn`, `Pepper,_bell` → `Pepper Bell`, `Cherry_(including_sour)` → `Cherry`) y armoniza las etiquetas de enfermedad entre fuentes.
   - Elimina los `41.276` duplicados internos de B conservando prioritariamente los registros con `split`.
   - Identifica cada hoja física mediante `clave_hoja` (`cultivo + enfermedad + nombre de archivo sin extensión ni mayúsculas`, totalizando **54.305 hojas físicas únicas**), marca `duplicado_entre_fuentes` (`129.244` registros) y selecciona las filas canónicas en color (`es_canonica = True`, `54.309` registros) según el orden de prioridad `kaggle_A` > `hf_mohanty` > `kaggle_B`.
   - **Partición limpia agrupada por hoja física (`split_modelo`):** Sobre las `54.305` hojas físicas únicas (`54.309` filas canónicas) genera una partición estratificada por clase (`cultivo + enfermedad`) en **`train` (`38.015` filas, 70 %)**, **`val` (`8.146` filas, 15 %)** y **`test` (`8.148` filas, 15 %)**, marcando el resto de variantes y copias como `excluida_duplicada` (`183.550` filas). Verifica mediante bloques `assert` que **0 hojas físicas** se repiten entre `train`, `val` y `test` (solapamiento `0 / 0 / 0`).
2. **Bloque 2 — Serie climática diaria independiente (`openmeteo_daily_silver.csv`):**
   - Agrega los `262.920` registros horarios a `10.955` registros diarios en 5 regiones agrícolas de referencia (`temp_max_c`, `temp_min_c`, `temp_media_c`, `humedad_media_pct`, `precipitacion_mm` y `horas_hr_ge90` como indicador de riesgo fúngico con humedad ≥ 90 %), manteniendo este fichero completamente desacoplado de las imágenes.

---

## 5. Resultados y conclusiones (Antes vs. Después)

### 5.1 Resultados en la fuente principal (`mohanty/PlantVillage`)

| Métrica / Aspecto | Capa Raw (Original) | Capa Silver (Individual) | Acción realizada |
| :--- | :--- | :--- | :--- |
| **Número de filas** | 162.916 | 162.916 | Verificadas 100 % válidas sin pérdidas |
| **Número de columnas** | 2 (`text`, `split`) | 7 columnas estructuradas | Parseo jerárquico de ruta y creación de `es_sana` |
| **Valores nulos** | 0 | 0 | Verificado mediante control de calidad (`assert`) |
| **Duplicados** | 0 | 0 | Verificados 0 duplicados por clave compuesta |
| **Consistencia textual** | Rutas crudas con `___` | Categorías limpias y tipadas | Normalización de texto sin alterar UUIDs |

### 5.2 Resultados en el repositorio unificado (dos bloques independientes)

| Métrica / Aspecto | Capa Raw (Unificada) | Capa Silver (Unificada) | Acción realizada |
| :--- | :--- | :--- | :--- |
| **Catálogo de imágenes (filas)** | 279.135 (H 162.916 + A 54.305 + B 61.914) | **237.859** (H 162.916 + A 54.305 + B 20.638) | Eliminados 41.276 duplicados internos de B; 0 descartes por formato |
| **Hojas físicas únicas (`clave_hoja`)** | — | **54.305 hojas** (`54.309` filas canónicas) | Deduplicación lógica entre fuentes y variantes de color |
| **Partición anti-fuga (`split_modelo`)** | Splits incompatibles entre H, A y B | **train 38.015 / val 8.146 / test 8.148** | Partición estratificada 70/15/15 por `clave_hoja` (**0 solapamiento**) |
| **Columnas de imágenes** | 2 en H / 8 en A y B (12 en unión raw) | **14** (`plantvillage_silver.csv`) | Parseo taxonómico, `es_sana`, `clave_hoja`, `es_canonica` y `split_modelo` |
| **Clima diario independiente** | 262.920 (horario) | **10.955** (diario en 5 regiones) | Agregación diaria desacoplada de las fotos (`openmeteo_daily_silver.csv`) |
| **Valores nulos / Duplicados clave** | 0 nulos / 41.276 duplicados en B | **0 nulos / 0 duplicados** | Validado mediante bloques `assert` |

### Viabilidad y limitaciones para AgroSmart Predict

- **Viabilidad:** Confirmada. Disponemos de un dataset limpio de **54.305 hojas físicas únicas** particionadas sin fuga de datos (`split_modelo`: `38.015` train / `8.146` val / `8.148` test) para entrenar y evaluar el reconocedor visual de enfermedades, y de una serie climática diaria independiente para contextualizar condiciones ambientales de riesgo.
- **Limitaciones y sesgos:**
  1. **Sesgo de laboratorio:** Las imágenes de PlantVillage fueron tomadas en condiciones controladas con fondo uniforme, por lo que un modelo entrenado solo con ellas puede perder precisión en fotos reales tomadas a pie de campo.
  2. **Imposibilidad de explicar casos individuales con clima:** Al carecer las fotografías de fecha y coordenadas GPS, el bloque meteorológico de Open-Meteo se utiliza únicamente como contexto ambiental regional y nunca como variable explicativa directa de cada hoja fotografiada.
  3. **Datos climáticos de reanálisis:** Open-Meteo ofrece estimaciones en malla geográfica en lugar de mediciones directas de estaciones meteorológicas a pie de parcela.
  4. **Redundancia entre repositorios:** Las fuentes A y H comparten el 100 % de las imágenes base en color y B está contenida al 99,98 %, por lo que todo entrenamiento o evaluación debe filtrarse estrictamente por `es_canonica = TRUE` y usar `split_modelo`.