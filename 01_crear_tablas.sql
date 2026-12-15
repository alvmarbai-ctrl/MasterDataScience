-- ----------------------------------------------------------------------
-- 01_crear_tablas.sql  Base de datos -> AgroSmart Predict
-- Crea los esquemas (silver) (datos de la actividad antorior) y (gold)
-- Fichero que crea las tablas tanto para AgroSmart Predict como la BD del tiempo
-- -------------------------------------------------------------------------
CREATE SCHEMA silver;
CREATE SCHEMA gold;

-- ---------------------------------------------------------------------
-- SILVER: copia de los CSV. Sin modificaciones
-- ---------------------------------------------------------------------
CREATE TABLE silver.plantvillage (
    imagen_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, -- orden de carga del CSV
    fuente text NOT NULL,   -- hf_mohanty | kaggle_A | kaggle_B (posibles fuentes de datos)
    split  text NOT NULL,   -- original de la fuente
    tipo_imagen text NOT NULL,   -- Color | Grayscale | Segmented | No conocido
    cultivo text NOT NULL,
    enfermedad text NOT NULL,
    es_sana boolean NOT NULL,
    es_canonica boolean NOT NULL,
    duplicado_entre_fuentes boolean NOT NULL,
    nombre_archivo text NOT NULL,
    nombre_clave text NOT NULL,
    extension text,
    ruta_relativa text,
    clave_hoja text NOT NULL,
    split_modelo text NOT NULL    -- train | val | test | excluida_duplicada
);

CREATE TABLE silver.openmeteo_diario (
    region text NOT NULL,
    fecha date  NOT NULL,
    longitud double precision,
    temp_max_c  numeric(5,2) NOT NULL,
    temp_min_c numeric(5,2) NOT NULL,
    temp_media_c numeric(5,2) NOT NULL,
    humedad_media_pct numeric(5,1) NOT NULL,
    precipitacion_mm numeric(6,2) NOT NULL,
    PRIMARY KEY (region, fecha)
);

-- ---------------------------------------------------------------------
-- GOLD
-- ---------------------------------------------------------------------

-- Una fila por clase de diagnóstico (cultivo + enfermedad).
CREATE TABLE gold.dim_clase (
    clase_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cultivo text NOT NULL,
    enfermedad text NOT NULL,
    es_sana boolean NOT NULL,
    CONSTRAINT uq_dim_clase UNIQUE (cultivo, enfermedad)
);

-- Una fila por hoja física única.
-- cultivo__enfermedad__nombre_archivo

CREATE TABLE gold.hoja (
    clave_hoja text PRIMARY KEY,      
    clase_id smallint NOT NULL REFERENCES gold.dim_clase (clase_id),
    split_modelo text NOT NULL,
    fuente_canonica textNOT NULL,  -- fuente elegida como representante
    ruta_canonica text,
    n_imagenes integer  NOT NULL DEFAULT 0, -- ficheros asociados (todas las fuentes/variantes)
    n_fuentessmallint NOT NULL DEFAULT 0, -- repositorios distintos que la contienen
    CONSTRAINT ck_hoja_split CHECK (split_modelo IN ('train', 'val', 'test'))
);

-- Una fila por fichero de imagen.

CREATE TABLE gold.imagen (
    imagen_id  bigint PRIMARY KEY,   -- = silver.plantvillage.imagen_id
    clave_hoja text REFERENCES gold.hoja (clave_hoja), -- NULL si no se pudo asociar
    fuente  text NOT NULL,
    tipo_imagen   text NOT NULL,
    split_original text NOT NULL,
    nombre_archivo text NOT NULL,
    extension  text,
    ruta_relativa  text,
    es_canonica  boolean  NOT NULL,
    duplicado_entre_fuentes boolean  NOT NULL,
    CONSTRAINT ck_imagen_tipo   CHECK (tipo_imagen IN ('Color', 'Grayscale', 'Segmented', 'No conocido')),
    CONSTRAINT ck_imagen_fuente CHECK (fuente IN ('hf_mohanty', 'kaggle_A', 'kaggle_B')) -- en funcion de la fuente 
);
CREATE INDEX ix_imagen_hoja ON gold.imagen (clave_hoja);

-- Una fila por región agrícola de referencia. 5 filas esperadas.
CREATE TABLE gold.dim_region (
    region_id  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    region     text NOT NULL UNIQUE,
    latitud    double precision,
    longitud   double precision
);

-- Una fila por región y día. (se podrá aplicar para el ML) A tener en cuenta para futuras entregas
CREATE TABLE gold.clima_diario (
    region_id  smallint NOT NULL REFERENCES gold.dim_region (region_id),
    fecha  date  NOT NULL,
    anio smallint NOT NULL,
    mes smallint NOT NULL,
    temp_max_c numeric(5,2) NOT NULL,
    temp_min_c numeric(5,2) NOT NULL,
    temp_media_c  numeric(5,2) NOT NULL,
    temp_rango_c  numeric(5,2) NOT NULL,   -- max - min
    humedad_media_pct numeric(5,1) NOT NULL,
    precipitacion_mm numeric(6,2) NOT NULL,
    horas_hr_ge90 smallint NOT NULL,   -- horas del día con HR >= 90 %
    precip_7d_mm   numeric(7,2),    -- suma de los 7 días hasta la fecha (NULL si hay < 7 días de histórico)
    humedad_media_7d_pct numeric(5,1),  -- media de 7 días
    horas_hr_ge90_7d smallint,  -- suma de 7 días
    PRIMARY KEY (region_id, fecha),
    CONSTRAINT ck_clima_temp CHECK (temp_min_c <= temp_max_c AND temp_media_c BETWEEN temp_min_c AND temp_max_c),
    CONSTRAINT ck_clima_hum CHECK (humedad_media_pct BETWEEN 0 AND 100),
    CONSTRAINT ck_clima_precip CHECK (precipitacion_mm >= 0),
    CONSTRAINT ck_clima_horas CHECK (horas_hr_ge90 BETWEEN 0 AND 24)
);
