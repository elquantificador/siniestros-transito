# ============================================================
# Describe traffic-crash severity, 2016-2025
# Author: Daniel Sanchez
# Purpose: Split the registered crashes of each year into crashes with
#   deaths, crashes with injuries only and crashes without victims, and
#   compute national deaths per 100,000 inhabitants. This tests whether the
#   fall in registered crashes comes from less-severe crashes.
# Inputs:  INEC crash microdata 2016-2021 (transport-yearbook ZIPs in
#   data/raw); prepared 2022-2025 records, national series and provincial
#   population in data/intermediate
# Outputs: Severity table gravedad_siniestros_2016_2025.csv in outputs/tables
# ============================================================

# 0. Setup ----

library(dplyr)
library(janitor)
library(purrr)
library(readr)
library(stringr)
library(tibble)
library(tidyr)
library(zip)

history_years <- 2016:2025
tables_path <- "outputs/tables"

# 2016 is comma-delimited; later yearbook files use semicolons.

historical_zips <- tribble(
  ~year, ~zip_file, ~delimiter,
  2016L, "data/raw/2016_transporte_datos_abiertos.zip", ",",
  2017L, "data/raw/2017_transporte_datos_abiertos.zip", ";",
  2018L, "data/raw/2018_transporte_datos_abiertos.zip", ";",
  2019L, "data/raw/2019_transporte_datos_abiertos.zip", ";",
  2020L, "data/raw/2020_transporte_datos_abiertos.zip", ";",
  2021L, "data/raw/2021_siniestros_datos_abiertos.zip", ";"
)

dir.create(tables_path, recursive = TRUE, showWarnings = FALSE)

# 1. Read inputs ----

message("Reading crash microdata 2016-2025")

# Yearbook ZIPs hold several tables; the crash table is the only CSV whose
# name mentions siniestros or accidentes (byte matching avoids the
# inconsistent filename encodings INEC uses).

historical_records <-
  historical_zips |>
  pmap(\(year, zip_file, delimiter) {
    members <- zip_list(zip_file)$filename
    crash_member <- members[
      grepl("(iniestros|ccidentes)[^/]*[.]csv$", members, useBytes = TRUE)
    ]

    if (length(crash_member) != 1L) {
      stop(
        "Expected one crash CSV in ", zip_file, "; found ",
        length(crash_member),
        call. = FALSE
      )
    }

    extraction_directory <- file.path(tempdir(), paste0("siniestros_", year))
    unzip(
      zip_file,
      files = crash_member,
      exdir = extraction_directory,
      junkpaths = TRUE
    )

    read_delim(
      list.files(extraction_directory, full.names = TRUE),
      delim = delimiter,
      col_types = cols(.default = col_character()),
      locale = locale(encoding = "latin1")
    ) |>
      clean_names() |>
      transmute(
        year,
        num_fallecido = parse_number(num_fallecido),
        num_lesionado = parse_number(num_lesionado)
      )
  }) |>
  list_rbind()

recent_records <-
  read_csv(
    "data/intermediate/siniestros_recientes_2022_2025.csv",
    col_select = c(year, num_fallecido, num_lesionado),
    show_col_types = FALSE
  )

national_series <- read_csv(
  "data/intermediate/siniestros_historia_nacional_2016_2025.csv",
  show_col_types = FALSE
)

population <- read_csv(
  "data/intermediate/poblacion_provincial_2016_2025.csv",
  show_col_types = FALSE
)

# 2. Check inputs ----

crash_records <-
  bind_rows(historical_records, recent_records) |>
  mutate(year = as.integer(year))

# A blank count means no victims of that type in the source file.

blank_counts <- sum(
  is.na(crash_records$num_fallecido) | is.na(crash_records$num_lesionado)
)

if (!setequal(unique(crash_records$year), history_years)) {
  stop("Crash microdata do not cover every year 2016-2025", call. = FALSE)
}

# 3. Prepare data ----

crash_severity <-
  crash_records |>
  mutate(
    num_fallecido = coalesce(num_fallecido, 0),
    num_lesionado = coalesce(num_lesionado, 0),
    severity = case_when(
      num_fallecido > 0 ~ "con_fallecidos",
      num_lesionado > 0 ~ "solo_lesionados",
      .default = "sin_victimas"
    )
  )

# 4. Calculate estimates ----

severity_table <-
  crash_severity |>
  summarise(
    siniestros = n(),
    con_fallecidos = sum(severity == "con_fallecidos"),
    solo_lesionados = sum(severity == "solo_lesionados"),
    sin_victimas = sum(severity == "sin_victimas"),
    fallecidos = sum(num_fallecido, na.rm = FALSE),
    .by = year
  ) |>
  left_join(
    population |>
      summarise(poblacion = sum(population, na.rm = FALSE), .by = year),
    by = join_by(year),
    relationship = "one-to-one",
    unmatched = "error"
  ) |>
  mutate(fallecidos_100_mil = fallecidos / poblacion * 1e5) |>
  arrange(year)

# 5. Check results ----

# Microdata must reproduce INEC's published national crash and death totals.

published_totals <-
  national_series |>
  filter(metric %in% c("siniestros", "fallecidos")) |>
  select(year, metric, published = value)

total_mismatches <-
  severity_table |>
  select(year, siniestros, fallecidos) |>
  pivot_longer(
    cols = c(siniestros, fallecidos),
    names_to = "metric",
    values_to = "microdata"
  ) |>
  inner_join(
    published_totals,
    by = join_by(year, metric),
    relationship = "one-to-one",
    unmatched = "error"
  ) |>
  filter(microdata != published)

if (nrow(total_mismatches) > 0) {
  stop(
    "Crash microdata do not match INEC's published totals for: ",
    str_flatten(
      str_glue("{total_mismatches$metric} {total_mismatches$year}"),
      ", "
    ),
    call. = FALSE
  )
}

if (!all(is.finite(severity_table$fallecidos_100_mil))) {
  stop("Deaths per 100,000 are not finite for every year", call. = FALSE)
}

# 6. Write outputs ----

message(
  "Writing crash severity table (", blank_counts,
  " blank victim counts treated as zero)"
)

write_csv(
  severity_table,
  file.path(tables_path, "gravedad_siniestros_2016_2025.csv")
)

sessionInfo()
