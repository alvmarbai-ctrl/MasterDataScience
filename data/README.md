# Documentación de Datos - AgroSmart Predict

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

3. Ejecutar `notebooks/01_eda_plantvillage.ipynb` y `notebooks/02_eda_fuentes_clima.ipynb` completos (necesita conexión a internet). Las imágenes de Kaggle se descargan a la caché local de `kagglehub`; en el repositorio solo se generan catálogos CSV.

## 3. Ficheros generados

| Capa | Fichero | Contenido |
|---|---|---|
| raw | `data/raw/plantvillage_raw.csv` | Fuente H sin modificar (`text`, `split`) |
| raw | `data/raw/kaggle_a_catalog_raw.csv` | Catálogo de imágenes de la fuente A |
| raw | `data/raw/kaggle_b_catalog_raw.csv` | Catálogo de imágenes de la fuente B |
| raw | `data/raw/openmeteo_hourly_raw.csv` | Clima horario sin modificar |
| silver | `data/silver/plantvillage_silver.csv` | Imágenes H + A + B con esquema común (una fila por imagen catalogada) |
| silver | `data/silver/openmeteo_daily_silver.csv` | Clima diario por región |
| silver | `data/silver/cultivo_region_silver.csv` | Tabla puente cultivo → región (clave de cruce en SQL) |

## 4. Cómo usar `plantvillage_silver.csv` sin contar imágenes dos veces

Las fuentes se solapan y H incluye tres variantes de cada hoja. Ninguna fila se borra; se filtra con estas columnas:

| Necesidad | Filtro |
|---|---|
| Una fila por imagen física (recomendado) | `es_canonica = TRUE` |
| Solo la fuente de H sin triplicar | `fuente = 'hf_mohanty' AND tipo_imagen = 'Color'` |
| Excluir imágenes repetidas entre fuentes | `duplicado_entre_fuentes = FALSE` |
| Cruce con clima | `JOIN cultivo_region_silver ON cultivo` y `JOIN openmeteo_daily_silver ON region` |
