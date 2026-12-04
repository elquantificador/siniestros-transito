# ============================================================
# Reproducir el artículo sobre siniestros de tránsito
# Author: Daniel Sanchez
# Purpose: Ejecutar en orden los scripts de descarga, limpieza y análisis
#   desde la raíz del repositorio. Las descargas quedan en caché, así que una
#   segunda corrida solo repite la preparación y el análisis. Ver el artículo
#   es un paso aparte, documentado en README.md.
# Inputs:  Los scripts de code/cleaning y code/analysis
# Outputs: data/raw, data/intermediate, outputs/graphs y outputs/tables
# ============================================================

# 0. Setup ----

library(purrr)

pipeline_scripts <- c(
  "code/cleaning/00_download_inec_inputs.R",
  "code/cleaning/01_download_province_boundaries.R",
  "code/cleaning/02_prepare_data.R",
  "code/analysis/01_describe_data.R",
  "code/analysis/02_describe_severity.R",
  "code/analysis/03_plot_companion_chart.R",
  "code/analysis/04_export_observable_json.R"
)

# 1. Run the pipeline ----

# Cada script corre en su propio entorno para que los objetos no pasen de
# un paso a otro; un stop() en cualquier script detiene la corrida.

walk(
  pipeline_scripts,
  \(pipeline_script) {
    source(pipeline_script, local = new.env(), encoding = "UTF-8")
  }
)

# 2. Write run record ----

dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)

writeLines(
  capture.output(sessionInfo()),
  "outputs/tables/session_info.txt"
)

message("Pipeline completo. Revisa outputs/.")
