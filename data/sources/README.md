# Fuentes de datos

Este directorio documenta las descargas oficiales usadas para reconstruir el
artículo. Los archivos originales están en `data/raw/` y no se versionan.

## Cobertura disponible

- La hoja 11 del tabulado de siniestros de 2025 contiene la serie nacional y
  provincial de siniestros, fallecidos y lesionados de 2016 a 2025.
- Las bases abiertas de 2022 a 2025 permiten calcular siniestros, fallecidos,
  lesionados, clase, causa, zona, provincia, cantón, mes, día y hora.
- Las proyecciones revisadas de población contienen población total por
  provincia y año. Los valores provinciales corresponden al 30 de junio.

La fuente abierta no incluye sexo, edad ni tipo de vehículo. Esos temas del
borrador original no se actualizarán sin una fuente oficial adicional.

En la serie histórica, INEC identifica 2016 a 2020 como datos definitivos,
2021 a 2023 como semidefinitivos, y 2024 a 2025 como provisionales. El año
2020 tuvo restricciones excepcionales de movilidad por la pandemia.

`source_manifest.csv` conserva los enlaces oficiales, los archivos descargados
y el papel de cada fuente en el análisis.
