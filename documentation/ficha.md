# Ficha del artículo

Completa esta ficha al crear el repositorio y mantenla al día. Es el único
lugar con datos propios del artículo; el README es igual en todos los
repositorios.

## Identificación

- **Título:** Una mirada integral a los siniestros de tránsito en Ecuador
- **Descripción del repositorio:** Articulo de El Quantificador sobre siniestros de transito.
- **Autoría:** Carolina Espinosa Espinoza (en el sitio aparece como Carolina Espinosa)
- **Fecha de publicación:** 2026-11-09 (fecha programada en el sitio; aún no se publica)
- **Artículo publicado:** Aún no está publicado. En el sitio es un borrador (`draft: true`). Cuando se publique, la ruta prevista es <https://elquantificador.org/post/valores/2026-11-09-una-mirada-integral-a-los-siniestros-de-transito-en-ecuador/> (deducida del front matter y de las rutas de otros artículos; no verificada en línea).
- **Categoría:** Valores y comportamiento
- **Edición:** Julio-Diciembre 2026

## Estado

En revisión editorial. El artículo está en el sitio como borrador con fecha
2026-11-09, y el repositorio es privado. Según el README anterior, las
proporciones redondeadas de la prosa ("un tercio", "ocho de cada diez") están
escritas a mano y hay que verificarlas contra las tablas de `output/tables/`
cada vez que se actualicen los datos.

## Pregunta y alcance

El artículo pregunta cómo han evolucionado los siniestros de tránsito y sus
víctimas en el Ecuador, qué provincias tienen las tasas de fallecidos más altas
y cuáles son las causas y circunstancias más frecuentes. Cubre 2016 a 2025 a
nivel nacional y provincial, con un detalle mayor para 2025. La unidad de
análisis es el siniestro registrado (y sus fallecidos y lesionados), con tasas
de fallecidos por población provincial al 30 de junio de cada año.

## Requisitos

- R: la versión no está documentada en el repositorio (los scripts imprimen
  `sessionInfo()` al final, pero el resultado no se guarda).
- Paquetes de R: cowplot, dplyr (1.2.0 o posterior, por `recode_values()`),
  forcats, ggplot2, ggrepel, haven, janitor, jsonlite, knitr, openxlsx2, png,
  purrr, ragg, readr, rmarkdown, scales, sf, stringr, tibble, tidyr, zip.
  `cowplot` y `png` los carga `scripts/utils.R` (gráfico complementario);
  `knitr` y `rmarkdown` solo se usan para renderizar los reportes. Para revisar
  el estilo del código se usan además `lintr` y `styler`.
- Python 3, solo con la biblioteca estándar, para extraer los datos de los ZIP
  del INEC (`scripts/extract_inec_member.py`); se puede indicar el intérprete
  con la variable de entorno `INEC_PYTHON`. El paquete `python-docx` solo hace
  falta para dar estilo al Word con `scripts/format_article_docx.py`.

## Fuentes de datos

El inventario completo, con una fila por archivo y su enlace oficial, está en
`documentation/fuentes.csv` y en `data/sources/source_manifest.csv`.

| Fuente | Institución | Periodo | Acceso | Script |
|---|---|---|---|---|
| Tabulado de siniestros de tránsito, IV trimestre 2025 (hoja 11, serie nacional y provincial), más resultados y nota técnica | INEC, a partir de los registros de la ANT | 2016-2025 | Descarga automática | `scripts/00_download_inec_inputs.R` |
| Microdatos abiertos de siniestros, IV trimestre (bases abiertas, bases SPSS con etiquetas, diccionario y sintaxis de tabulación) | INEC | 2022-2025 | Descarga automática | `scripts/00_download_inec_inputs.R` |
| Anuario de Estadísticas de Transporte (ANET), datos abiertos, y siniestros de tránsito 2021 | INEC | 2016-2021 | Descarga automática | `scripts/00_download_inec_inputs.R` |
| Estimaciones y proyecciones de población, revisión 2024 (tabulados, boletín y metodología) | INEC | 1990-2035 (se usa 2016-2025) | Descarga automática | `scripts/00_download_inec_inputs.R` |
| Marco Geoestadístico Nacional 2026, sectores censales (capa `sec_simp`) | INEC | 2026 | Descarga automática desde el servidor ArcGIS REST del INEC | `scripts/00_download_province_boundaries.R` |
| División Político Administrativa 2020, polígonos provinciales (para Galápagos) | INEC | 2020 | Descarga automática desde el servidor ArcGIS REST del INEC | `scripts/00_download_province_boundaries.R` |

Todas las fuentes se descargan por código a `data/raw/`, que no se versiona.
Según el INEC, los datos de 2016 a 2020 son definitivos, los de 2021 a 2023
semidefinitivos y los de 2024 a 2025 provisionales. El sitio oficial de las
estadísticas es <https://www.ecuadorencifras.gob.ec/>.

## Salidas

- `data/intermediate/`: bases preparadas por `scripts/01_prepare_data.R`
  (historia provincial y nacional 2016-2025, siniestros recientes 2022-2025,
  equivalencias de categorías y población provincial), más las copias de
  trabajo de los insumos en `normalized_inputs/`. No se versionan.
- `output/tables/totales_nacionales_2016_2025.csv`,
  `tasas_fallecidos_provinciales_2016_2025.csv`, `indicadores_2025.csv`,
  `distribucion_causas_2025.csv`, `distribucion_dias_2025.csv`,
  `distribucion_horas_2025.csv` y `distribucion_zona_clase_2025.csv`: tablas
  descriptivas de `scripts/02_describe_data.R`, junto con
  `tablas_descriptivas_2016_2025.rds`.
- `output/tables/gravedad_siniestros_2016_2025.csv`: clasificación de los
  siniestros por gravedad, de `scripts/03_describe_severity.R`.
- `output/figures/`: figuras en PNG y PDF de totales nacionales, tasas
  provinciales de fallecidos y distribuciones de causas, días, horas y zona y
  clase en 2025 (`scripts/02_describe_data.R`), y
  `siniestros_cambio_2016_2025.png` (gráfico complementario de 4 x 5
  pulgadas, `scripts/04_companion_chart.R`).
- `report/articulo_actualizado.Rmd`, `.html` y `.docx`: artículo actualizado;
  `report/report.Rmd`: reporte que lo presenta junto al borrador original en
  `report/archive/`.

## Cómo replicar en este repositorio

Desde la raíz del repositorio, `Rscript MASTER.R` corre cinco scripts en este
orden, cada uno en su propio entorno, y se detiene si falla una comprobación:

1. `scripts/00_download_inec_inputs.R`: descarga los archivos del INEC a
   `data/raw/` (necesita Python 3) y crea copias con nombres estables en
   `data/intermediate/normalized_inputs/`.
2. `scripts/00_download_province_boundaries.R`: descarga los límites
   provinciales del INEC a `data/raw/`.
3. `scripts/01_prepare_data.R`: prepara la serie provincial 2016-2025, los
   microdatos 2022-2025 y la población provincial en `data/intermediate/`.
4. `scripts/02_describe_data.R`: escribe las tablas en `output/tables/` y las
   figuras en `output/figures/`.
5. `scripts/03_describe_severity.R`: escribe la tabla de gravedad en
   `output/tables/`.

`MASTER.R` no corre el sexto script que menciona el README anterior. El gráfico
complementario se genera aparte con `Rscript scripts/04_companion_chart.R`, que
usa `output/tables/totales_nacionales_2016_2025.csv` y el logo
`quantificador.png`, y guarda solo el PNG (el README anterior habla de PNG, PDF
y SVG, pero el script no escribe PDF ni SVG). No hay descargas manuales. Las
descargas quedan en caché, así que una segunda ejecución repite solo la
preparación y la descripción.

Para renderizar los documentos, desde la raíz:

- `Rscript -e 'rmarkdown::render("report/report.Rmd")'` presenta el artículo
  actualizado junto al borrador.
- `rmarkdown::render("report/articulo_actualizado.Rmd", ...)` en HTML y Word,
  y luego `python scripts/format_article_docx.py report/articulo_actualizado.docx report/articulo_actualizado.docx`
  para aplicar el estilo de El Quantificador al Word. Los comandos completos
  están en el README anterior.

Cuando el INEC publique el tabulado de 2026, la hoja 11 tendrá una columna
más: hay que ampliar `history_columns` y las comprobaciones de 30 y 720 filas
en `scripts/01_prepare_data.R`, que están pensadas para fallar en ese caso.

## README anterior

Texto del README de este repositorio antes de adoptar el README estándar,
conservado sin cambios de contenido para no perder información.

### Una mirada integral a los siniestros de tránsito en Ecuador

Este repositorio organiza la reproducción del artículo de Carolina Espinosa
Espinoza sobre siniestros de tránsito en Ecuador. Mantiene intactos los
materiales recuperados y separa los insumos, el análisis, las salidas y el
artículo actualizado.

#### Estructura

```text
MASTER.R                 Punto de entrada: ejecuta los seis scripts en orden
report/                  Artículo actualizado, reporte de reproducción y archivo original
report/archive/          Borrador recuperado (Word y Markdown) y sus imágenes originales
figures/                 Gráficos recuperados para consulta editorial
data/raw/                Descargas oficiales sin modificar
data/sources/            Inventario de fuentes y sus enlaces oficiales
data/intermediate/       Bases preparadas durante el análisis
scripts/                 Código reproducible del análisis
scripts/functions/       Objetos compartidos por más de un script (códigos de provincia)
output/figures/          Figuras generadas por el código
output/tables/           Tablas generadas por el código
report/articulo_actualizado.Rmd  Artículo actualizado en R Markdown
report/articulo_actualizado.html Artículo actualizado en HTML
report/articulo_actualizado.docx Artículo actualizado en Word
report/report.Rmd        Reporte que presenta el artículo actualizado y el borrador
```

#### Material recuperado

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

#### Estado actual

Para preparar los datos, las tablas y las figuras del artículo, ejecute desde
la raíz del repositorio:

```text
Rscript MASTER.R
```

`MASTER.R` corre estos seis scripts en orden; también se pueden ejecutar uno a uno:

```text
Rscript scripts/00_download_inec_inputs.R
Rscript scripts/00_download_province_boundaries.R
Rscript scripts/01_prepare_data.R
Rscript scripts/02_describe_data.R
Rscript scripts/03_describe_severity.R
Rscript scripts/04_companion_chart.R
```

El primer script descarga los archivos originales de INEC a `data/raw/`,
incluidos los anuarios de transporte de 2016 a 2021 que aportan los microdatos
de esos años. Para evitar que nombres inconsistentes dentro de los ZIP afecten
al análisis, deja copias de trabajo con nombres estables en
`data/intermediate/normalized_inputs/`. El segundo script descarga los límites
provinciales del INEC que usa el mapa. El tercero prepara la serie provincial
de 2016 a 2025, los microdatos de 2022 a 2025 y las cifras provinciales de
población. El cuarto escribe las tablas en `output/tables/` y las figuras en
`output/figures/`. El quinto usa los registros de siniestros de 2016 a 2025
para escribir la tabla de gravedad en `output/tables/`. El sexto genera un
gráfico comparativo independiente en PNG, PDF y SVG a partir de la tabla de
totales nacionales.

Cuando INEC publique el tabulado de 2026, la hoja 11 tendrá una columna más.
Hay que ampliar `history_columns` y las comprobaciones de 30 y 720 filas en
`scripts/01_prepare_data.R`, que están pensadas para fallar en ese caso.

##### Requisitos

- R con los paquetes dplyr (1.2.0 o posterior, por `recode_values()`),
  forcats, ggplot2, ggrepel, haven, janitor, jsonlite, openxlsx2, purrr, ragg,
  readr, scales, sf, stringr, tibble, tidyr y zip. El reporte requiere además
  knitr y rmarkdown.
- Python 3, solo con la biblioteca estándar, para extraer los datos de los ZIP
  de INEC. El descargador busca `python3` y `python` (y `py -3` en Windows);
  para usar otro intérprete, defina la variable de entorno `INEC_PYTHON` con
  su ruta completa.
- El paquete de Python `python-docx`, solo para aplicar el estilo de la casa
  al Word del artículo con `scripts/format_article_docx.py` (ver abajo).
- Para revisar el estilo del código: los paquetes de R `lintr` y `styler`,
  con la configuración de `.lintr` y `scripts/style_project.R`.

Las bases indican el estado publicado por INEC: 2016 a 2020 son definitivos,
2021 a 2023 semidefinitivos y 2024 a 2025 provisionales.

#### Artículo actualizado

[`report/articulo_actualizado.Rmd`](report/articulo_actualizado.Rmd) es la
versión del artículo de Carolina con los datos del INEC de 2016 a 2025, tal
como se publicó en El Quantificador. Las cifras exactas (totales de 2025, tasas
de fallecidos) se leen de las tablas en `output/tables/` y se actualizan al
volver a ejecutar los scripts. Las proporciones redondeadas de la prosa ("un
tercio", "ocho de cada diez") están escritas a mano, como en la versión
publicada; al actualizar los datos hay que verificarlas contra las tablas.
Para ver el artículo junto con el borrador original, renderice el reporte
desde la raíz del repositorio:

```text
Rscript -e 'rmarkdown::render("report/report.Rmd")'
```

Para renderizar el artículo actualizado por separado en HTML y Word:

```text
Rscript -e 'rmarkdown::render("report/articulo_actualizado.Rmd", output_format = "html_document", output_options = list(pandoc_args = c("--metadata", "title=Una mirada integral a los siniestros de tránsito en Ecuador")))'
Rscript -e 'rmarkdown::render("report/articulo_actualizado.Rmd", output_format = "word_document")'
python scripts/format_article_docx.py report/articulo_actualizado.docx report/articulo_actualizado.docx
```

El tercer comando aplica al Word la tipografía, los márgenes y los estilos de
pie de gráfico de El Quantificador; `rmarkdown` por sí solo produce un Word
con el estilo por defecto de Pandoc.

Los archivos `report/articulo_actualizado.html` y `.docx` se versionan como
entregables editoriales. Cada nueva versión suma unos 3 MB al historial de
Git, así que conviene renderizarlos solo cuando cambie el contenido.

El borrador recuperado se conserva sin cambios como referencia editorial. La
versión actualizada no incluye las secciones de sexo, edad y tipo de vehículo,
porque los datos abiertos del INEC no contienen esas variables.
