# Una mirada integral a los siniestros de tránsito en Ecuador

Este repositorio organiza la reproducción del artículo de Carolina Espinosa
Espinoza sobre siniestros de tránsito en Ecuador. Mantiene intactos los
materiales recuperados y separa los insumos, el análisis, las salidas y el
artículo actualizado.

## Estructura

```text
article/                 Borrador recuperado en Word y una copia editable en Markdown
figures/                 Gráficos recuperados para consulta editorial
data/raw/                Descargas oficiales sin modificar
data/sources/            Inventario de fuentes y sus enlaces oficiales
data/intermediate/       Bases preparadas durante el análisis
scripts/                 Código reproducible del análisis
output/figures/          Figuras generadas por el código
output/tables/           Tablas generadas por el código
report/report.Rmd        Reporte de trabajo en R Markdown que incorpora el borrador
```

## Material recuperado

- [Borrador en Word](article/Accidentes-de-transito.docx): documento recuperado
  de la carpeta de artículos de Carolina en Google Drive, preservado sin cambios.
- [Borrador en Markdown](article/Accidentes-de-transito.md): transcripción
  editable del Word, con las cinco imágenes originales en `article/media/`.
- [Referencias visuales del 5 de enero de 2024](figures/reference/): gráficos
  preliminares compartidos durante la conversación sobre el artículo.
- [Exportaciones de revisión del 21 de febrero de 2024](figures/review-exports/):
  capturas de tablas provinciales compartidas durante la revisión editorial.

El borrador y los gráficos se conservaron tal como fueron recuperados. No se
corrigieron ni validaron sus cifras.

## Estado actual

La estructura ya está lista para reconstruir el análisis. Aún no hay datos
oficiales descargados, código analítico ni resultados actualizados; por eso las
cifras y los gráficos recuperados no se consideran validados. Las futuras
descargas oficiales vivirán en `data/raw/`, mientras que el código dejará sus
productos reproducibles en `output/`.
