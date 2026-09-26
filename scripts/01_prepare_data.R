# ============================================================
# Prepare traffic-crash data for the Ecuador article
# Author: Daniel Sanchez
# Purpose: Prepare the official provincial series, recent records, and
#   population denominators from INEC source files downloaded to data/raw and
#   normalized for analysis in data/intermediate/normalized_inputs.
# Inputs:  INEC traffic-crash tabulations and microdata; INEC population
#   projections, revision 2024
# Outputs: Five CSV files in data/intermediate
# ============================================================

# 0. Setup ----

library(dplyr)
library(haven)
library(janitor)
library(openxlsx2)
library(purrr)
library(readr)
library(stringr)
library(tibble)
library(tidyr)

history_file <- "data/raw/2025_siniestros_tabulados_ivt.xlsx"
population_directory <-
  "data/raw/proyecciones_poblacion_revision_2024/1_TABULADOS/2_PROVINCIAL"
population_file <-
  file.path(
    population_directory,
    "Tabulado_provincial_edad_simple_1990-2035_rev2024.xlsx"
  )
normalized_inputs_path <- "data/intermediate/normalized_inputs"
siniestros_2022_file <- file.path(normalized_inputs_path, "siniestros_2022.csv")
siniestros_2023_file <- file.path(normalized_inputs_path, "siniestros_2023.csv")
siniestros_2024_file <- file.path(normalized_inputs_path, "siniestros_2024.csv")
siniestros_2025_file <-
  file.path(normalized_inputs_path, "siniestros_2025.xlsx")
spss_2025_file <- file.path(normalized_inputs_path, "siniestros_2025.sav")
intermediate_path <- "data/intermediate"

dir.create(intermediate_path, recursive = TRUE, showWarnings = FALSE)

province_codes <- tribble(
  ~province_code, ~province, ~province_2022, ~population_sheet,
  "01", "Azuay", "AZUAY", "azuay_n",
  "02", "Bol\u00edvar", "BOLIVAR", "bolivar_n",
  "03", "Ca\u00f1ar", "CANAR", "canar_n",
  "04", "Carchi", "CARCHI", "carchi_n",
  "05", "Cotopaxi", "COTOPAXI", "cotopaxi_n",
  "06", "Chimborazo", "CHIMBORAZO", "chimborazo_n",
  "07", "El Oro", "EL ORO", "el_oro_n",
  "08", "Esmeraldas", "ESMERALDAS", "esmeraldas_n",
  "09", "Guayas", "GUAYAS", "guayas_n",
  "10", "Imbabura", "IMBABURA", "imbabura_n",
  "11", "Loja", "LOJA", "loja_n",
  "12", "Los R\u00edos", "LOS RIOS", "los_rios_n",
  "13", "Manab\u00ed", "MANABI", "manabi_n",
  "14", "Morona Santiago", "MORONA SANTIAGO", "morona_n",
  "15", "Napo", "NAPO", "napo_n",
  "16", "Pastaza", "PASTAZA", "pastaza_n",
  "17", "Pichincha", "PICHINCHA", "pichincha_n",
  "18", "Tungurahua", "TUNGURAHUA", "tungurahua_n",
  "19", "Zamora Chinchipe", "ZAMORA CHINCHIPE", "zamora_n",
  "20", "Gal\u00e1pagos", "GALAPAGOS", "galapagos_n",
  "21", "Sucumb\u00edos", "SUCUMBIOS", "sucumbios_n",
  "22", "Orellana", "ORELLANA", "orellana_n",
  "23",
  "Santo Domingo de los Ts\u00e1chilas",
  "SANTO DOMINGO DE LOS TSACHILAS",
  "santo_domingo_n",
  "24", "Santa Elena", "SANTA ELENA", "santa_elena_n"
)

normalise_text <- function(x) {
  x |>
    str_to_upper() |>
    str_squish() |>
    str_replace_all(c(
      "\\u00c1" = "A",
      "\\u00c9" = "E",
      "\\u00cd" = "I",
      "\\u00d1" = "N",
      "\\u00d3" = "O",
      "\\u00da" = "U",
      "\\u00dc" = "U"
    ))
}

make_province_key <- function(x) {
  x |>
    str_to_lower() |>
    str_replace_all(c(
      "\\u00e1" = "a",
      "\\u00e9" = "e",
      "\\u00ed" = "i",
      "\\u00f1" = "n",
      "\\u00f3" = "o",
      "\\u00fa" = "u"
    ))
}

province_names <-
  province_codes |>
  transmute(
    province,
    province_key = make_province_key(province)
  )

# 1. Read inputs ----

message("Reading INEC traffic-crash and population source files")

history_workbook <- wb_load(history_file)
population_workbook <- wb_load(population_file)

# The 2025 SPSS file contains INEC's official labels for the shared codes.
siniestros_2025_spss <- read_sav(spss_2025_file)

category_labels <-
  c("ZONA", "CLASE", "CAUSA") |>
  map_dfr(
    \(variable) {
      labels <- attr(siniestros_2025_spss[[variable]], "labels")

      tibble(
        variable = recode(
          variable,
          "ZONA" = "zone",
          "CLASE" = "class",
          "CAUSA" = "cause"
        ),
        source_value = as.character(unname(labels)),
        label = names(labels)
      )
    }
  )

category_lookup <-
  bind_rows(
    crossing(year = 2023:2025, category_labels),
    category_labels |>
      transmute(
        year = 2022L,
        variable,
        source_value = normalise_text(label),
        label
      ) |>
      mutate(
        source_value = if_else(
          variable == "class" & source_value == "OTRAS CLASES",
          "OTROS",
          source_value
        )
      )
  )

population_sheets <-
  tibble(sheet_name = wb_get_sheet_names(population_workbook)) |>
  filter(str_detect(sheet_name, "_n$")) |>
  mutate(
    population_sheet = str_replace_all(sheet_name, "\\u00f1", "n")
  )

history_raw <-
  wb_to_df(history_workbook, sheet = "11", col_names = FALSE) |>
  as_tibble() |>
  clean_names()

siniestros_2022 <-
  read_delim(
    siniestros_2022_file,
    delim = ";",
    show_col_types = FALSE
  ) |>
  clean_names() |>
  mutate(hora = NA_character_, year = 2022L) |>
  select(
    year,
    mes,
    dia,
    provincia,
    canton,
    hora,
    zona,
    clase,
    causa,
    num_fallecido,
    num_lesionado,
    total_victimas
  ) |>
  mutate(across(-year, as.character))

siniestros_2023 <-
  read_delim(
    siniestros_2023_file,
    delim = ";",
    show_col_types = FALSE
  ) |>
  clean_names() |>
  mutate(year = 2023L) |>
  select(
    year,
    mes,
    dia,
    provincia,
    canton,
    hora,
    zona,
    clase,
    causa,
    num_fallecido,
    num_lesionado,
    total_victimas
  ) |>
  mutate(across(-year, as.character))

siniestros_2024 <-
  read_delim(
    siniestros_2024_file,
    delim = ";",
    show_col_types = FALSE
  ) |>
  clean_names() |>
  mutate(year = 2024L) |>
  select(
    year,
    mes,
    dia,
    provincia,
    canton,
    hora,
    zona,
    clase,
    causa,
    num_fallecido,
    num_lesionado,
    total_victimas
  ) |>
  mutate(across(-year, as.character))

siniestros_2025 <-
  wb_to_df(
    wb_load(siniestros_2025_file),
    sheet = 1
  ) |>
  as_tibble() |>
  clean_names() |>
  mutate(year = 2025L) |>
  select(
    year,
    mes,
    dia,
    provincia,
    canton,
    hora,
    zona,
    clase,
    causa,
    num_fallecido,
    num_lesionado,
    total_victimas
  ) |>
  mutate(across(-year, as.character))

# 2. Prepare provincial history ----

history_columns <- c("b", "c", "d", "e", "f", "g", "h", "i", "j", "k")

history_years <-
  history_raw |>
  slice(2) |>
  select(all_of(history_columns)) |>
  pivot_longer(
    cols = everything(),
    names_to = "source_column",
    values_to = "year_label"
  ) |>
  mutate(
    year = parse_number(year_label),
    data_status = case_when(
      str_detect(year_label, "\\(d\\)") ~ "definitive",
      str_detect(year_label, "\\(sd\\)") ~ "semi_definitive",
      str_detect(year_label, "\\(p\\)") ~ "provisional"
    )
  ) |>
  select(source_column, year, data_status)

# Each metric block opens with INEC's national row, followed by the provinces.
history_metrics <-
  history_raw |>
  mutate(
    metric = case_when(
      str_detect(a, "^N\\u00famero de siniestros") ~ "siniestros",
      str_detect(a, "^N\\u00famero de fallecidos") ~ "fallecidos",
      str_detect(a, "^N\\u00famero de lesionados") ~ "lesionados"
    ),
    national = !is.na(metric),
    province_key = make_province_key(a)
  ) |>
  fill(metric)

siniestros_historia_nacional <-
  history_metrics |>
  filter(national) |>
  select(metric, all_of(history_columns)) |>
  pivot_longer(
    cols = all_of(history_columns),
    names_to = "source_column",
    values_to = "value"
  ) |>
  inner_join(
    history_years,
    by = join_by(source_column),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = "error"
  ) |>
  transmute(
    year = as.integer(year),
    metric,
    value = as.integer(round(as.numeric(value))),
    data_status,
    source_series = "INEC tabulado provincial 11"
  ) |>
  arrange(year, metric)

siniestros_historia_provincial <-
  history_metrics |>
  filter(!is.na(metric), !str_detect(a, "^N\\u00famero de")) |>
  left_join(
    province_names,
    by = join_by(province_key),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = "drop"
  ) |>
  filter(!is.na(province)) |>
  select(province, metric, all_of(history_columns)) |>
  pivot_longer(
    cols = all_of(history_columns),
    names_to = "source_column",
    values_to = "value"
  ) |>
  inner_join(
    history_years,
    by = join_by(source_column),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = "error"
  ) |>
  transmute(
    province,
    year = as.integer(year),
    metric,
    value = as.integer(round(as.numeric(value))),
    data_status,
    source_series = "INEC tabulado provincial 11"
  ) |>
  arrange(province, year, metric)

if (
  nrow(siniestros_historia_nacional) != 30L ||
    anyNA(siniestros_historia_nacional)
) {
  stop(
    "INEC national history must have 3 metrics x 10 years = 30 rows ",
    "without missing values; found ",
    nrow(siniestros_historia_nacional),
    " rows",
    call. = FALSE
  )
}

if (
  nrow(siniestros_historia_provincial) != 720L ||
    n_distinct(siniestros_historia_provincial$province) != 24L ||
    anyNA(siniestros_historia_provincial)
) {
  stop(
    "INEC provincial history must have 24 provinces x 3 metrics x 10 years ",
    "= 720 rows without missing values; found ",
    nrow(siniestros_historia_provincial),
    " rows",
    call. = FALSE
  )
}

history_mismatches <-
  siniestros_historia_provincial |>
  summarise(provincial_value = sum(value), .by = c(year, metric)) |>
  full_join(
    siniestros_historia_nacional |>
      select(year, metric, national_value = value),
    by = join_by(year, metric),
    relationship = "one-to-one",
    multiple = "error"
  ) |>
  filter(
    is.na(provincial_value) |
      is.na(national_value) |
      provincial_value != national_value
  )

if (nrow(history_mismatches) > 0) {
  stop(
    "INEC provincial history does not add up to the national totals for: ",
    history_mismatches |>
      mutate(
        detail = str_glue(
          "{metric} {year} (provinces {provincial_value}, ",
          "national {national_value})"
        )
      ) |>
      pull(detail) |>
      str_flatten(", "),
    call. = FALSE
  )
}

# 3. Prepare recent traffic-crash records ----

siniestros_recientes_raw <-
  bind_rows(
    siniestros_2022,
    siniestros_2023,
    siniestros_2024,
    siniestros_2025
  ) |>
  mutate(
    province_2022 = normalise_text(provincia),
    province_code = str_pad(provincia, width = 2, side = "left", pad = "0")
  )

siniestros_2022_preparados <-
  siniestros_recientes_raw |>
  filter(year == 2022L) |>
  inner_join(
    province_codes |>
      select(province, province_2022),
    by = join_by(province_2022),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = c("error", "drop")
  )

siniestros_recientes_codigos <-
  siniestros_recientes_raw |>
  filter(year >= 2023L) |>
  inner_join(
    province_codes |>
      select(province, province_code),
    by = join_by(province_code),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = c("error", "drop")
  )

siniestros_con_provincia <-
  bind_rows(siniestros_2022_preparados, siniestros_recientes_codigos) |>
  mutate(
    month = recode(
      str_to_upper(mes),
      "ENERO" = 1L,
      "FEBRERO" = 2L,
      "MARZO" = 3L,
      "ABRIL" = 4L,
      "MAYO" = 5L,
      "JUNIO" = 6L,
      "JULIO" = 7L,
      "AGOSTO" = 8L,
      "SEPTIEMBRE" = 9L,
      "OCTUBRE" = 10L,
      "NOVIEMBRE" = 11L,
      "DICIEMBRE" = 12L,
      "01" = 1L,
      "02" = 2L,
      "03" = 3L,
      "04" = 4L,
      "05" = 5L,
      "06" = 6L,
      "07" = 7L,
      "08" = 8L,
      "09" = 9L,
      "10" = 10L,
      "11" = 11L,
      "12" = 12L,
      "1" = 1L,
      "2" = 2L,
      "3" = 3L,
      "4" = 4L,
      "5" = 5L,
      "6" = 6L,
      "7" = 7L,
      "8" = 8L,
      "9" = 9L
    ),
    day = recode(
      str_to_upper(dia) |>
        str_replace_all(c(
          "\\u00c1" = "A",
          "\\u00c9" = "E",
          "\\u00cd" = "I",
          "\\u00d3" = "O",
          "\\u00da" = "U"
        )),
      "LUNES" = 1L,
      "MARTES" = 2L,
      "MIERCOLES" = 3L,
      "JUEVES" = 4L,
      "VIERNES" = 5L,
      "SABADO" = 6L,
      "DOMINGO" = 7L,
      "1" = 1L,
      "2" = 2L,
      "3" = 3L,
      "4" = 4L,
      "5" = 5L,
      "6" = 6L,
      "7" = 7L
    ),
    record_id = row_number(),
    canton_source = canton,
    canton_code = if_else(
      year >= 2023L & str_detect(canton, "^\\d+$"),
      str_pad(canton, width = 4, side = "left", pad = "0"),
      NA_character_
    ),
    canton_name = if_else(year == 2022L, str_to_title(canton), NA_character_),
    zone_source = zona,
    class_source = clase,
    cause_source = causa
  )

category_values <-
  siniestros_con_provincia |>
  select(record_id, year, zone_source, class_source, cause_source) |>
  pivot_longer(
    cols = ends_with("_source"),
    names_to = "variable",
    names_pattern = "(.*)_source",
    values_to = "source_value"
  ) |>
  mutate(
    source_value = if_else(
      year == 2022L,
      normalise_text(source_value),
      source_value
    )
  ) |>
  inner_join(
    category_lookup,
    by = join_by(year, variable, source_value),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = c("error", "drop")
  ) |>
  select(record_id, variable, label) |>
  pivot_wider(names_from = variable, values_from = label)

siniestros_recientes <-
  siniestros_con_provincia |>
  inner_join(
    category_values,
    by = join_by(record_id),
    relationship = "one-to-one",
    multiple = "error",
    unmatched = "error"
  ) |>
  transmute(
    year,
    province,
    canton_source,
    canton_code,
    canton_name,
    month,
    day,
    hour = parse_number(hora),
    zone,
    class,
    cause,
    zone_source,
    class_source,
    cause_source,
    num_fallecido = parse_number(num_fallecido),
    num_lesionado = parse_number(num_lesionado),
    total_victimas = parse_number(total_victimas),
    data_status = case_when(
      year <= 2023L ~ "semi_definitive",
      TRUE ~ "provisional"
    ),
    source_series = "INEC microdatos abiertos"
  ) |>
  arrange(year, province, month, day, hour, canton_code, canton_name)

# 4. Prepare population denominators ----

poblacion_provincial <-
  province_codes |>
  select(province, population_sheet) |>
  inner_join(
    population_sheets,
    by = join_by(population_sheet),
    relationship = "one-to-one",
    multiple = "error",
    unmatched = "error"
  ) |>
  mutate(
    population = map(
      sheet_name,
      \(sheet_name) {
        population_raw <-
          wb_to_df(
            population_workbook,
            sheet = sheet_name,
            col_names = FALSE
          ) |>
          as_tibble() |>
          clean_names()

        population_years <-
          population_raw |>
          slice(9) |>
          select(-b) |>
          pivot_longer(
            cols = everything(),
            names_to = "source_column",
            values_to = "year",
            values_transform = list(year = as.character)
          ) |>
          mutate(year = parse_number(year))

        population_values <-
          population_raw |>
          filter(b == "Total") |>
          slice(1) |>
          select(-b) |>
          pivot_longer(
            cols = everything(),
            names_to = "source_column",
            values_to = "population",
            values_transform = list(population = as.character)
          ) |>
          mutate(population = parse_number(population))

        population_years |>
          left_join(
            population_values,
            by = join_by(source_column),
            relationship = "one-to-one",
            multiple = "error",
            unmatched = "error"
          ) |>
          filter(year >= 2016L, year <= 2025L) |>
          select(year, population)
      }
    )
  ) |>
  select(province, population) |>
  unnest(population) |>
  arrange(province, year)

# 5. Write outputs ----

message("Writing prepared data to data/intermediate")

write_csv(
  siniestros_historia_provincial,
  file.path(intermediate_path, "siniestros_historia_provincial_2016_2025.csv")
)

write_csv(
  siniestros_historia_nacional,
  file.path(intermediate_path, "siniestros_historia_nacional_2016_2025.csv")
)

write_csv(
  siniestros_recientes,
  file.path(intermediate_path, "siniestros_recientes_2022_2025.csv")
)

write_csv(
  category_lookup,
  file.path(intermediate_path, "siniestros_category_crosswalk_2022_2025.csv")
)

write_csv(
  poblacion_provincial,
  file.path(intermediate_path, "poblacion_provincial_2016_2025.csv")
)

sessionInfo()
