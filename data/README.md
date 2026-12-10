# Documentación de Datos — AgroSmart Predict

## 1. Fuentes de datos utilizadas

| Id | Fuente | Enlace | Acceso |
|---|---|---|---|
| H | Hugging Face `mohanty/PlantVillage` | https://huggingface.co/datasets/mohanty/PlantVillage | `datasets` (sin API key) |
| A | Kaggle `mohitsingh1804/plantvillage` | https://www.kaggle.com/datasets/mohitsingh1804/plantvillage | `kagglehub` |
| B | Kaggle `adilmubashirchaudhry/plant-village-dataset` | https://www.kaggle.com/datasets/adilmubashirchaudhry/plant-village-dataset | `kagglehub` |
| C | Open-Meteo Historical Weather API | https://open-meteo.com/en/docs/historical-weather-api | API REST sin API key |

## 2. Cómo obtener los datos y generar la capa Silver

Por buenas prácticas de versionado, ni las imágenes ni los CSV de `data/raw/` y `data/silver/` se suben a GitHub (están en `.gitignore`). Para reproducirlos desde cero:

1. Instalar las dependencias desde la raíz del repositorio:

```bash
pip install -r requirements.txt
```

2. (Solo si `kagglehub` pide credenciales) crear un token en Kaggle → *Settings → API* y definir las variables de entorno `KAGGLE_USERNAME` y `KAGGLE_KEY`, o colocar `kaggle.json` en `~/.kaggle/`.

3. Ejecutar **`notebooks/01_eda_plantvillage.ipynb`** (EDA base de Hugging Face) y **`notebooks/02_eda_fuentes_clima.ipynb`** (pipeline unificado de imágenes y clima) completos (necesita conexión a internet). Las imágenes de Kaggle se descargan a la caché local de `kagglehub`; en el repositorio solo se generan catálogos CSV.

## 3. Ficheros generados (dos bloques independientes en capa Silver)

Al carecer las fotografías de fecha y coordenadas GPS, la capa Silver mantiene **dos bloques desacoplados** sin cruce artificial entre imágenes y clima:

| Capa | Fichero | Registros | Contenido |
|---|---|---|---|
| raw | `data/raw/plantvillage_raw.csv` | 162.916 | Fuente H sin modificar (`text`, `split`) |
| raw | `data/raw/kaggle_a_catalog_raw.csv` | 54.305 | Catálogo de imágenes de la fuente A |
| raw | `data/raw/kaggle_b_catalog_raw.csv` | 61.914 | Catálogo de imágenes de la fuente B |
| raw | `data/raw/openmeteo_hourly_raw.csv` | 262.920 | Clima horario sin modificar (5 regiones, 2018–2023) |
| silver | `data/silver/plantvillage_silver.csv` | 237.859 | **Bloque 1 (Imágenes H + A + B):** catálogo unificado con `clave_hoja` y partición anti-fuga `split_modelo` |
| silver | `data/silver/openmeteo_daily_silver.csv` | 10.955 | **Bloque 2 (Contexto climático):** serie diaria por región agrícola (independiente de las fotos) |

## 4. Cómo filtrar `plantvillage_silver.csv` sin duplicados ni fuga de datos

Las fuentes se solapan y H incluye tres variantes (`Color`, `Grayscale`, `Segmented`) de cada hoja. Ninguna fila válida se borra; se filtra según el caso de uso:

| Necesidad | Filtro recomendado | Filas resultantes |
|---|---|---|
| Entrenar / validar / evaluar sin fuga de datos (`0` hojas compartidas) | `split_modelo IN ('train', 'val', 'test')` | 54.309 (`38.015` / `8.146` / `8.148`) |
| Una fila canónica en color por hoja física | `es_canonica = TRUE` | 54.309 (`54.305` hojas únicas) |
| Solo la fuente de H sin triplicar variantes | `fuente = 'hf_mohanty' AND tipo_imagen = 'Color'` | 54.305 |
| Excluir imágenes repetidas entre fuentes | `duplicado_entre_fuentes = FALSE` | 108.615 |

## 5. Diccionario de variables de la capa Silver

### 5.1 `data/silver/plantvillage_silver.csv` (14 columnas)

| Columna | Tipo | Descripción |
|---|---|---|
| `fuente` | `string` | Origen del registro (`hf_mohanty`, `kaggle_A`, `kaggle_B`). |
| `split` | `string` | Partición original declarada en la fuente (`train`, `val`, `test`). |
| `tipo_imagen` | `string` | Modalidad de procesamiento (`Color`, `Grayscale`, `Segmented` o `No indicado` en Kaggle). |
| `cultivo` | `string` | Especie agrícola normalizada (14 cultivos, ej. `Tomato`, `Apple`, `Corn`). |
| `enfermedad` | `string` | Patología normalizada o `Healthy` si la hoja está sana (38 clases). |
| `es_sana` | `boolean` | `True` si la hoja está sana; `False` si presenta alguna enfermedad. |
| `es_canonica` | `boolean` | `True` para la fila representativa en color de cada hoja física; `False` en copias o variantes. |
| `duplicado_entre_fuentes` | `boolean` | `True` si la misma fotografía base aparece en más de un repositorio (H, A o B). |
| `nombre_archivo` | `string` | Nombre original del fichero de imagen con su extensión. |
| `nombre_clave` | `string` | Nombre del fichero normalizado (minúsculas y sin extensión) para cruce entre repositorios. |
| `extension` | `string` | Extensión del archivo de imagen (`.jpg`, `.JPG`, etc.). |
| `ruta_relativa` | `string` | Ruta de trazabilidad dentro del catálogo de origen. |
| `clave_hoja` | `string` | Identificador único de hoja física (`cultivo__enfermedad__nombre_clave`). |
| `split_modelo` | `string` | Partición estratificada sin fuga de datos (`train` 70 %, `val` 15 %, `test` 15 %, o `excluida_duplicada`). |

### 5.2 `data/silver/openmeteo_daily_silver.csv` (contexto climático diario)

| Variable | Tipo | Descripción |
|---|---|---|
| `region` | `string` | Zona agrícola de referencia (Pennsylvania, Iowa, Florida, California Salinas, California Napa). |
| `fecha` | `date` | Día natural (`2018-01-01` a `2023-12-31`, 2.191 días completos por región). |
| `temp_max_c` | `float` | Temperatura máxima diaria a 2 m (°C). |
| `temp_min_c` | `float` | Temperatura mínima diaria a 2 m (°C). |
| `temp_media_c` | `float` | Temperatura media diaria a 2 m (°C). |
| `humedad_media_pct` | `float` | Humedad relativa media diaria (%). |
| `precipitacion_mm` | `float` | Precipitación acumulada diaria (mm). |
| `horas_hr_ge90` | `int` | Horas al día con humedad relativa ≥ 90 % (indicador ambiental favorable a hongos foliares). |
