# Seguimiento de revisión: descarga y preparación

**Fecha:** 2026-09-26
**Alcance:** `scripts/00_download_inec_inputs.R` y `scripts/01_prepare_data.R`

## Resultado

La revisión anterior señaló que los nombres internos de los ZIP de INEC no
coincidían con las rutas que usaba la preparación. Ese problema está resuelto.
El descargador conserva los ZIP originales en `data/raw/` y copia el único
archivo de datos de cada ZIP a `data/intermediate/normalized_inputs/`, con un
nombre estable. La preparación consume únicamente esas copias de trabajo.

Las etiquetas para zona, clase y causa se obtienen del archivo SPSS oficial de
2025. Las categorías de 2022, que llegan como texto, y los códigos de
2023-2025 quedan en la misma clasificación. Las columnas originales se
conservan como `zone_source`, `class_source` y `cause_source`.

El cantón no se traduce de forma supuesta: 2022 conserva el nombre publicado y
2023-2025 conservan el código publicado.

## Verificación ejecutada

- `Rscript scripts/00_download_inec_inputs.R` terminó correctamente usando la
  caché oficial local.
- `Rscript scripts/01_prepare_data.R` terminó correctamente.
- `lintr` no reportó problemas en ninguno de los dos scripts.
- La preparación produjo 84.299 registros recientes, 720 filas de la serie
  provincial y 240 filas de población.
- No quedaron categorías de zona, clase o causa sin etiqueta.

## Pendiente editorial

Esta etapa prepara los datos. La actualización de las cifras, visualizaciones
y redacción del artículo se hará en los siguientes scripts y en el reporte Rmd.
