# Cleaning

## Propósito

Descarga y limpieza de cada fuente.

## Contenido

- `00_download_inec_inputs.R`: descarga los archivos del INEC a `data/raw/` y deja copias con nombres estables en `data/intermediate/normalized_inputs/`.
- `01_download_province_boundaries.R`: descarga los límites provinciales del INEC a `data/raw/`.
- `02_prepare_data.R`: prepara la serie provincial, los microdatos recientes y la población en `data/intermediate/`.

## Convención de nombres

`NN_verbo_descripcion.R`, en el orden de `MASTER.R`.

## Dependencias

Lee las URL oficiales del INEC y `code/functions/`.
