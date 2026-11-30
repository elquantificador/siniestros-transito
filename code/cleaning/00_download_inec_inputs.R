# ============================================================
# Download official INEC traffic-crash inputs
# Author: Daniel Sanchez
# Purpose: Download and extract the official INEC files needed to reproduce
#   the traffic-crash article. Original downloads are cached in data/raw;
#   stable copies for analysis are written to data/intermediate.
#   Extraction requires Python 3 (standard library only); set INEC_PYTHON
#   to choose the interpreter.
# Inputs:  Official INEC URLs for traffic crashes (2016-2025, including the
#   pre-2022 transport-yearbook archives) and population projections
# Outputs: Official INEC files in data/raw and stable analysis copies.
# ============================================================

# 0. Setup ----

library(utils)
library(zip)

download_timeout <- 600
raw_directory <- "data/raw"
normalized_directory <- file.path("data/intermediate", "normalized_inputs")
download_state_directory <- file.path(
  "data/intermediate",
  "download_state"
)
traffic_base_url <- paste0(
  "https://www.ecuadorencifras.gob.ec/documentos/web-inec/",
  "Estadisticas_Economicas/Estadistica%20de%20Transporte"
)
population_base_url <- paste0(
  "https://www.ecuadorencifras.gob.ec/documentos/web-inec/",
  "Poblacion_y_Demografia/Proyecciones_Poblacionales/censo_2022/revision_2024"
)

tabulations_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/IVT_2025_TABULADOS_SINIESTROS.xlsx"
)
dictionary_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/2025_SINIESTROS_TRANSITO_DICCIONARIO_VARIABLES_IVT.xlsx"
)
siniestros_2022_url <- paste0(
  traffic_base_url,
  "/2022/IV-Trimeste/2022_SINIESTROS_IVTRIMESTRE_DATOS%20ABIERTOS.zip"
)
siniestros_2023_url <- paste0(
  traffic_base_url,
  "/2023/iv_trimestre/2023_SINIESTROS_IVTRIMESTRE_DATOS%20ABIERTOS.zip"
)
siniestros_2024_url <- paste0(
  traffic_base_url,
  "/2024/iv_trimestre/2024_SINIESTROS_IVTRIMESTRE_DATOS_ABIERTOS.zip"
)
siniestros_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/2025_SINIESTROS_IVTRIMESTRE_DATOS_ABIERTOS.zip"
)
spss_2023_url <- paste0(
  traffic_base_url,
  "/2023/iv_trimestre/2023_SINIESTROS_BDD_IVTRIMESTRE_SPSS.zip"
)
spss_2024_url <- paste0(
  traffic_base_url,
  "/2024/iv_trimestre/2024_SINIESTROS_BDD_IVTRIMESTRE_SPSS.zip"
)
spss_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/2025_SINIESTROS_BDD_IVTRIMESTRE_SPSS.zip"
)
population_url <- paste0(population_base_url, "/1_TABULADOS_excel.zip")
syntax_2023_url <- paste0(
  traffic_base_url,
  "/2023/iv_trimestre/2023_SINIESTROS_SINTAXIS_TABULADOS_IVT.zip"
)
syntax_2024_url <- paste0(
  traffic_base_url,
  "/2024/iv_trimestre/2024_SINIESTROS_SINTAXIS_IVT.zip"
)
syntax_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/2025_SINIESTROS_SINTAXIS_IVT.zip"
)
results_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/2025_RESULTADOS_SINIESTROS_IVT.pdf"
)
technical_note_2025_url <- paste0(
  traffic_base_url,
  "/2025/iv_trimestre/2025_NOTA_TECNICA_SINIESTROS_IVT.pdf"
)
population_bulletin_url <- paste0(
  population_base_url,
  "/Boletin_tecnico_proy_rev2024.pdf"
)

# Before 2022, crash microdata were published inside the transport yearbook
# (ANET) open-data archives, under a different folder for 2016 and 2017.

yearbook_base_url <- paste0(
  "https://www.ecuadorencifras.gob.ec/documentos/datos/",
  "Estadisticas_Economicas/Estadisticas_Transporte"
)
yearbook_2016_url <- paste0(
  yearbook_base_url,
  "/bdd_estad_transporte_2016_CSV.zip"
)
yearbook_2017_url <- paste0(
  yearbook_base_url,
  "/DATOS_ABIERTOS_TRANSPORTES_2017.zip"
)
yearbook_2018_url <- paste0(
  traffic_base_url,
  "/2018/2018_ANET_DATOS_ABIERTOS.zip"
)
yearbook_2019_url <- paste0(
  traffic_base_url,
  "/2019/2019_ANET_DATOS_ABIERTOS.zip"
)
yearbook_2020_url <- paste0(
  traffic_base_url,
  "/2020/2020_ANET_DATOS_ABIERTOS.zip"
)
siniestros_2021_url <- paste0(
  traffic_base_url,
  "/2021/2021_SINIESTROS_DATOS_ABIERTOS.zip"
)
population_methodology_url <- paste0(
  population_base_url,
  "/Metodologia_proyecciones_vf.pdf"
)

tabulations_2025_file <- file.path(
  raw_directory,
  "2025_siniestros_tabulados_ivt.xlsx"
)
dictionary_2025_file <- file.path(
  raw_directory,
  "2025_siniestros_diccionario_variables_ivt.xlsx"
)
siniestros_2022_zip <- file.path(
  raw_directory,
  "2022_siniestros_datos_abiertos_ivt.zip"
)
siniestros_2023_zip <- file.path(
  raw_directory,
  "2023_siniestros_datos_abiertos_ivt.zip"
)
siniestros_2024_zip <- file.path(
  raw_directory,
  "2024_siniestros_datos_abiertos_ivt.zip"
)
siniestros_2025_zip <- file.path(
  raw_directory,
  "2025_siniestros_datos_abiertos_ivt.zip"
)
spss_2023_zip <- file.path(raw_directory, "2023_siniestros_spss_ivt.zip")
spss_2024_zip <- file.path(raw_directory, "2024_siniestros_spss_ivt.zip")
spss_2025_zip <- file.path(raw_directory, "2025_siniestros_spss_ivt.zip")
population_zip <- file.path(
  raw_directory,
  "proyecciones_poblacion_revision_2024_tabulados.zip"
)
syntax_2023_zip <- file.path(
  raw_directory,
  "2023_siniestros_sintaxis_ivt.zip"
)
syntax_2024_zip <- file.path(
  raw_directory,
  "2024_siniestros_sintaxis_ivt.zip"
)
syntax_2025_zip <- file.path(
  raw_directory,
  "2025_siniestros_sintaxis_ivt.zip"
)
results_2025_file <- file.path(
  raw_directory,
  "2025_siniestros_resultados_ivt.pdf"
)
technical_note_2025_file <- file.path(
  raw_directory,
  "2025_siniestros_nota_tecnica_ivt.pdf"
)
population_bulletin_file <- file.path(
  raw_directory,
  "proyecciones_poblacion_revision_2024_boletin.pdf"
)
population_methodology_file <- file.path(
  raw_directory,
  "proyecciones_poblacion_revision_2024_metodologia.pdf"
)
yearbook_2016_zip <- file.path(
  raw_directory,
  "2016_transporte_datos_abiertos.zip"
)
yearbook_2017_zip <- file.path(
  raw_directory,
  "2017_transporte_datos_abiertos.zip"
)
yearbook_2018_zip <- file.path(
  raw_directory,
  "2018_transporte_datos_abiertos.zip"
)
yearbook_2019_zip <- file.path(
  raw_directory,
  "2019_transporte_datos_abiertos.zip"
)
yearbook_2020_zip <- file.path(
  raw_directory,
  "2020_transporte_datos_abiertos.zip"
)
siniestros_2021_zip <- file.path(
  raw_directory,
  "2021_siniestros_datos_abiertos.zip"
)

population_directory <- file.path(
  raw_directory,
  "proyecciones_poblacion_revision_2024"
)
syntax_2023_directory <- file.path(
  raw_directory,
  "siniestros_sintaxis_ivt_2023"
)
syntax_2024_directory <- file.path(
  raw_directory,
  "siniestros_sintaxis_ivt_2024"
)
syntax_2025_directory <- file.path(
  raw_directory,
  "siniestros_sintaxis_ivt_2025"
)

population_file <- file.path(
  population_directory,
  "1_TABULADOS",
  "2_PROVINCIAL",
  "Tabulado_provincial_edad_simple_1990-2035_rev2024.xlsx"
)
siniestros_2022_file <- file.path(normalized_directory, "siniestros_2022.csv")
siniestros_2023_file <- file.path(normalized_directory, "siniestros_2023.csv")
siniestros_2024_file <- file.path(normalized_directory, "siniestros_2024.csv")
siniestros_2025_file <- file.path(normalized_directory, "siniestros_2025.xlsx")
spss_2023_file <- file.path(normalized_directory, "siniestros_2023.sav")
spss_2024_file <- file.path(normalized_directory, "siniestros_2024.sav")
spss_2025_file <- file.path(normalized_directory, "siniestros_2025.sav")

options(timeout = download_timeout)
dir.create(raw_directory, recursive = TRUE, showWarnings = FALSE)
dir.create(normalized_directory, recursive = TRUE, showWarnings = FALSE)
dir.create(download_state_directory, recursive = TRUE, showWarnings = FALSE)

# INEC_PYTHON overrides the interpreter; otherwise use the first working one.

resolve_python_command <- function() {
  python_override <- Sys.getenv("INEC_PYTHON")
  candidates <- if (nzchar(python_override)) {
    list(python_override)
  } else if (.Platform$OS.type == "windows") {
    list("python3", "python", c("py", "-3"))
  } else {
    list("python3", "python")
  }

  for (candidate in candidates) {
    python_status <- tryCatch(
      suppressWarnings(system2(
        candidate[1],
        args = c(
          candidate[-1],
          "-c",
          shQuote("import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)")
        ),
        stdout = FALSE,
        stderr = FALSE
      )),
      error = function(error) 1L
    )
    if (isTRUE(python_status == 0L)) {
      return(candidate)
    }
  }

  stop(
    "Python 3 is required to extract INEC data files but no working ",
    "interpreter was found. Install Python 3 or set INEC_PYTHON to the ",
    "full path of a Python 3 executable, then rerun this script.",
    call. = FALSE
  )
}

# 1. Download official source files ----

message("Downloading missing INEC source files")

# Existing files are the cache: later runs preserve the original download.
# This helper applies the same safe transfer to every official source file.

download_inec_file <- function(url, destination) {
  temporary_file <- tempfile(
    pattern = "inec_download_",
    tmpdir = raw_directory
  )

  download_status <- tryCatch(
    download.file(
      url = url,
      destfile = temporary_file,
      method = "libcurl",
      mode = "wb",
      quiet = TRUE
    ),
    error = function(error) {
      unlink(temporary_file)
      stop(
        "INEC download failed for ",
        url,
        " to ",
        destination,
        ": ",
        conditionMessage(error),
        call. = FALSE
      )
    }
  )

  if (download_status != 0 || !file.exists(temporary_file)) {
    unlink(temporary_file)
    stop(
      "INEC download failed for ",
      url,
      " to ",
      destination,
      call. = FALSE
    )
  }

  if (!file.rename(temporary_file, destination)) {
    unlink(temporary_file)
    stop(
      "INEC download could not be saved from ",
      url,
      " to ",
      destination,
      call. = FALSE
    )
  }
}

extract_inec_zip <- function(
  zip_file,
  extraction_directory,
  source_id,
  expected_file = NULL
) {
  completion_file <- file.path(
    download_state_directory,
    paste0(source_id, ".complete")
  )

  if (
    !file.exists(completion_file) &&
      !is.null(expected_file) &&
      file.exists(expected_file)
  ) {
    file.create(completion_file)
  }

  if (!file.exists(completion_file)) {
    if (dir.exists(extraction_directory)) {
      stop(
        "INEC extraction directory exists without a completion marker: ",
        extraction_directory,
        ". Remove it after checking its contents, then rerun this script.",
        call. = FALSE
      )
    }

    temporary_directory <- tempfile(
      pattern = "inec_extract_",
      tmpdir = raw_directory
    )
    dir.create(temporary_directory, recursive = TRUE, showWarnings = FALSE)

    on.exit(
      unlink(temporary_directory, recursive = TRUE, force = TRUE),
      add = TRUE
    )

    zip::unzip(
      zipfile = zip_file,
      exdir = temporary_directory,
      overwrite = FALSE
    )

    if (!file.rename(temporary_directory, extraction_directory)) {
      stop(
        "INEC extraction could not be moved to ",
        extraction_directory,
        call. = FALSE
      )
    }

    if (!file.create(completion_file)) {
      stop(
        "INEC extraction completed but its cache marker could not be written: ",
        completion_file,
        call. = FALSE
      )
    }
  }
}

# INEC's ZIP filenames have inconsistent character encodings on Windows.
# The helper copies the sole data table by content, preserving the ZIP.

extract_inec_data <- function(zip_file, destination, extension) {
  if (!file.exists(destination)) {
    python_command <- resolve_python_command()
    extraction_status <- system2(
      python_command[1],
      args = c(
        python_command[-1],
        shQuote("code/functions/extract_inec_member.py"),
        shQuote(zip_file),
        shQuote(destination),
        extension
      )
    )
    if (extraction_status != 0L || !file.exists(destination)) {
      stop("Could not extract INEC data file: ", destination, call. = FALSE)
    }
  }
}

if (!file.exists(tabulations_2025_file)) {
  download_inec_file(tabulations_2025_url, tabulations_2025_file)
}

if (!file.exists(dictionary_2025_file)) {
  download_inec_file(dictionary_2025_url, dictionary_2025_file)
}

if (!file.exists(siniestros_2022_zip)) {
  download_inec_file(siniestros_2022_url, siniestros_2022_zip)
}

if (!file.exists(siniestros_2023_zip)) {
  download_inec_file(siniestros_2023_url, siniestros_2023_zip)
}

if (!file.exists(siniestros_2024_zip)) {
  download_inec_file(siniestros_2024_url, siniestros_2024_zip)
}

if (!file.exists(siniestros_2025_zip)) {
  download_inec_file(siniestros_2025_url, siniestros_2025_zip)
}

if (!file.exists(spss_2023_zip)) {
  download_inec_file(spss_2023_url, spss_2023_zip)
}

if (!file.exists(spss_2024_zip)) {
  download_inec_file(spss_2024_url, spss_2024_zip)
}

if (!file.exists(spss_2025_zip)) {
  download_inec_file(spss_2025_url, spss_2025_zip)
}

if (!file.exists(population_zip)) {
  download_inec_file(population_url, population_zip)
}

if (!file.exists(syntax_2023_zip)) {
  download_inec_file(syntax_2023_url, syntax_2023_zip)
}

if (!file.exists(syntax_2024_zip)) {
  download_inec_file(syntax_2024_url, syntax_2024_zip)
}

if (!file.exists(syntax_2025_zip)) {
  download_inec_file(syntax_2025_url, syntax_2025_zip)
}

if (!file.exists(results_2025_file)) {
  download_inec_file(results_2025_url, results_2025_file)
}

if (!file.exists(technical_note_2025_file)) {
  download_inec_file(technical_note_2025_url, technical_note_2025_file)
}

if (!file.exists(population_bulletin_file)) {
  download_inec_file(population_bulletin_url, population_bulletin_file)
}

if (!file.exists(population_methodology_file)) {
  download_inec_file(population_methodology_url, population_methodology_file)
}

if (!file.exists(yearbook_2016_zip)) {
  download_inec_file(yearbook_2016_url, yearbook_2016_zip)
}

if (!file.exists(yearbook_2017_zip)) {
  download_inec_file(yearbook_2017_url, yearbook_2017_zip)
}

if (!file.exists(yearbook_2018_zip)) {
  download_inec_file(yearbook_2018_url, yearbook_2018_zip)
}

if (!file.exists(yearbook_2019_zip)) {
  download_inec_file(yearbook_2019_url, yearbook_2019_zip)
}

if (!file.exists(yearbook_2020_zip)) {
  download_inec_file(yearbook_2020_url, yearbook_2020_zip)
}

if (!file.exists(siniestros_2021_zip)) {
  download_inec_file(siniestros_2021_url, siniestros_2021_zip)
}

# 2. Extract official source files ----

message("Extracting missing INEC source files")

extract_inec_data(siniestros_2022_zip, siniestros_2022_file, ".csv")
extract_inec_data(siniestros_2023_zip, siniestros_2023_file, ".csv")
extract_inec_data(siniestros_2024_zip, siniestros_2024_file, ".csv")
extract_inec_data(siniestros_2025_zip, siniestros_2025_file, ".xlsx")
extract_inec_data(spss_2023_zip, spss_2023_file, ".sav")
extract_inec_data(spss_2024_zip, spss_2024_file, ".sav")
extract_inec_data(spss_2025_zip, spss_2025_file, ".sav")
extract_inec_zip(
  zip_file = population_zip,
  extraction_directory = population_directory,
  source_id = "population_revision_2024",
  expected_file = population_file
)
extract_inec_zip(
  zip_file = syntax_2023_zip,
  extraction_directory = syntax_2023_directory,
  source_id = "syntax_2023"
)
extract_inec_zip(
  zip_file = syntax_2024_zip,
  extraction_directory = syntax_2024_directory,
  source_id = "syntax_2024"
)
extract_inec_zip(
  zip_file = syntax_2025_zip,
  extraction_directory = syntax_2025_directory,
  source_id = "syntax_2025"
)

sessionInfo()
