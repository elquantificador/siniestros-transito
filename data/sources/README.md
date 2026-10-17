# Fuentes de datos

Este directorio documenta las descargas oficiales usadas para reconstruir el
artículo. Los archivos originales están en `data/raw/` y no se versionan. El
descargador crea copias de trabajo con nombres estables en
`data/intermediate/normalized_inputs/`; esas copias tampoco se versionan y se
pueden reproducir desde los ZIP originales.

## Cobertura disponible

- La hoja 11 del tabulado de siniestros de 2025 contiene la serie nacional y
  provincial de siniestros, fallecidos y lesionados de 2016 a 2025.
- Las bases abiertas de 2022 a 2025 permiten calcular siniestros, fallecidos,
  lesionados, clase, causa, zona, provincia, cantón, mes, día y hora.
- Los microdatos de 2016 a 2021 provienen de los datos abiertos del Anuario de
  Estadísticas de Transporte (ANET) y, para 2021, de la publicación de
  siniestros. Solo se usan sus conteos de fallecidos y lesionados para
  clasificar cada siniestro por gravedad; el script que los lee comprueba
  que reproduzcan los totales nacionales publicados.
- Las bases SPSS de 2023 a 2025 proporcionan las etiquetas oficiales para los
  códigos de zona, clase y causa. El proceso usa la etiqueta 2025 para dejar
  una clasificación común y conserva el valor publicado en columnas `*_source`.
- Las proyecciones revisadas de población contienen población total por
  provincia y año. Los valores provinciales corresponden al 30 de junio.

La fuente abierta no incluye sexo, edad ni tipo de vehículo. Esos temas del
borrador original no se actualizarán sin una fuente oficial adicional.

En la serie histórica, INEC identifica 2016 a 2020 como datos definitivos,
2021 a 2023 como semidefinitivos, y 2024 a 2025 como provisionales. El año
2020 tuvo restricciones excepcionales de movilidad por la pandemia.

El ZIP de datos abiertos de 2022 del IV trimestre contiene una carpeta cuyo
nombre dice `IIITRIMESTRE`. Es un error de nomenclatura de INEC: sus registros
cubren el año completo y reproducen el total nacional de 2022 del tabulado.

`source_manifest.csv` conserva los enlaces oficiales, los archivos descargados
y el papel de cada fuente en el análisis.
