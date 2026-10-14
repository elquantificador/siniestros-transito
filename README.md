# Una mirada integral a los siniestros de tránsito en Ecuador

Este repositorio organiza la reproducción del artículo de Carolina Espinosa
Espinoza sobre siniestros de tránsito en Ecuador. Mantiene intactos los
materiales recuperados y separa los insumos, el análisis, las salidas y el
artículo actualizado.

## Estructura

```text
report/                  Artículo actualizado, reporte de reproducción y archivo original
report/archive/          Borrador recuperado (Word y Markdown) y sus imágenes originales
figures/                 Gráficos recuperados para consulta editorial
data/raw/                Descargas oficiales sin modificar
data/sources/            Inventario de fuentes y sus enlaces oficiales
data/intermediate/       Bases preparadas durante el análisis
scripts/                 Código reproducible del análisis
output/figures/          Figuras generadas por el código
output/tables/           Tablas generadas por el código
report/articulo_actualizado.Rmd  Artículo actualizado en R Markdown
report/articulo_actualizado.html Artículo actualizado en HTML
report/articulo_actualizado.docx Artículo actualizado en Word
report/report.Rmd        Reporte que presenta el artículo actualizado y el borrador
```

## Material recuperado

- [Borrador en Word](report/archive/Accidentes-de-transito.docx): documento recuperado
  de la carpeta de artículos de Carolina en Google Drive, preservado sin cambios.
- [Borrador en Markdown](report/archive/Accidentes-de-transito.md): transcripción
  editable del Word, con las cinco imágenes originales en `report/archive/media/`.
- [Referencias visuales del 5 de enero de 2024](figures/reference/): gráficos
  preliminares compartidos durante la conversación sobre el artículo.
- [Exportaciones de revisión del 21 de febrero de 2024](figures/review-exports/):
  capturas de tablas provinciales compartidas durante la revisión editorial.

El borrador y los gráficos se conservaron tal como fueron recuperados. No se
corrigieron ni validaron sus cifras.

## Estado actual

Para preparar los datos, las tablas y las figuras del artículo, ejecute estos
comandos en orden:

```text
Rscript scripts/00_download_inec_inputs.R
Rscript scripts/00_download_province_boundaries.R
Rscript scripts/01_prepare_data.R
Rscript scripts/02_describe_data.R
Rscript scripts/03_describe_severity.R
Rscript scripts/04_companion_chart.R
```

El primer script descarga los archivos originales de INEC a `data/raw/`. Para
evitar que nombres inconsistentes dentro de los ZIP afecten al análisis, deja
copias de trabajo con nombres estables en `data/intermediate/normalized_inputs/`.
El segundo script descarga los límites provinciales del INEC que usa el mapa.
El tercero prepara la serie provincial de 2016 a 2025, los microdatos de 2022 a
2025 y las cifras provinciales de población. El cuarto escribe las tablas en
`output/tables/` y las figuras en `output/figures/`. El quinto usa los registros
de siniestros de 2016 a 2025 para escribir la tabla de gravedad en
`output/tables/`. El sexto genera un gráfico comparativo independiente en PNG, PDF y SVG a partir de la tabla de totales nacionales.

### Requisitos

- R con los paquetes dplyr, forcats, ggplot2, ggrepel, haven, janitor,
  jsonlite, openxlsx2, purrr, ragg, readr, scales, sf, stringr, tibble, tidyr
  y zip. El reporte requiere además knitr y rmarkdown.
- Python 3, solo con la biblioteca estándar, para extraer los datos de los ZIP
  de INEC. El descargador busca `python3` y `python` (y `py -3` en Windows);
  para usar otro intérprete, defina la variable de entorno `INEC_PYTHON` con
  su ruta completa.

Las bases indican el estado publicado por INEC: 2016 a 2020 son definitivos,
2021 a 2023 semidefinitivos y 2024 a 2025 provisionales.

## Artículo actualizado

[`report/articulo_actualizado.Rmd`](report/articulo_actualizado.Rmd) es la
versión del artículo de Carolina con los datos del INEC de 2016 a 2025. Sus
cifras no están escritas a mano: se leen de las tablas en `output/tables/`, de
modo que se actualizan al volver a ejecutar los scripts. Para verlo junto con
el borrador original, renderice el reporte desde la raíz del repositorio:

```text
Rscript -e 'rmarkdown::render("report/report.Rmd")'
```

Para renderizar el artículo actualizado por separado en HTML y Word:

```text
Rscript -e 'rmarkdown::render("report/articulo_actualizado.Rmd", output_format = "html_document", output_options = list(pandoc_args = c("--metadata", "title=Una mirada integral a los siniestros de tránsito en Ecuador")))'
Rscript -e 'rmarkdown::render("report/articulo_actualizado.Rmd", output_format = "word_document")'
```

El borrador recuperado se conserva sin cambios como referencia editorial. La
versión actualizada no incluye las secciones de sexo, edad y tipo de vehículo,
porque los datos abiertos del INEC no contienen esas variables.
