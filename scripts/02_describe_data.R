# ============================================================
# Describe current traffic-crash data for the Ecuador article
# Author: Daniel Sanchez
# Purpose: Produce article-ready descriptive tables and figures from the
#   prepared INEC provincial series and recent traffic-crash records.
# Inputs:  Prepared provincial history, population, and recent-record CSVs
# Outputs: Descriptive CSV and RDS tables; PNG and PDF figures
# ============================================================

# 0. Setup ----

library(dplyr)
library(forcats)
library(ggplot2)
library(purrr)
library(readr)
library(scales)
library(stringr)
library(tidyr)

history_file <- "data/intermediate/siniestros_historia_provincial_2016_2025.csv"
national_file <- "data/intermediate/siniestros_historia_nacional_2016_2025.csv"
population_file <- "data/intermediate/poblacion_provincial_2016_2025.csv"
recent_file <- "data/intermediate/siniestros_recientes_2022_2025.csv"
tables_path <- "output/tables"
figures_path <- "output/figures"
rate_multiplier <- 100000
analysis_start_year <- 2016L
analysis_end_year <- 2025L
latest_year <- 2025L

dir.create(tables_path, recursive = TRUE, showWarnings = FALSE)
dir.create(figures_path, recursive = TRUE, showWarnings = FALSE)

theme_article <-
  theme_minimal(base_size = 14, base_family = "serif") +
  theme(
    legend.position = "bottom",
    panel.grid.minor = element_blank(),
    plot.caption = element_text(hjust = 0)
  )

# 1. Read inputs ----

message("Reading prepared INEC traffic-crash data")

siniestros_historia <- read_csv(history_file, show_col_types = FALSE)
siniestros_nacionales <- read_csv(national_file, show_col_types = FALSE)
poblacion_provincial <- read_csv(population_file, show_col_types = FALSE)
siniestros_recientes <- read_csv(recent_file, show_col_types = FALSE)

# 2. Prepare descriptive tables ----

totales_nacionales <-
  siniestros_nacionales |>
  filter(year >= analysis_start_year, year <= analysis_end_year) |>
  select(year, metric, value, data_status, source_series) |>
  pivot_wider(names_from = metric, values_from = value) |>
  select(
    year,
    data_status,
    source_series,
    fallecidos,
    lesionados,
    siniestros
  ) |>
  arrange(year)

tasas_anuales_provinciales <-
  siniestros_historia |>
  filter(
    metric == "fallecidos",
    year >= analysis_start_year,
    year <= analysis_end_year
  ) |>
  transmute(
    province,
    year,
    fallecidos = value,
    data_status,
    source_series
  ) |>
  inner_join(
    poblacion_provincial,
    by = join_by(province, year),
    relationship = "one-to-one",
    multiple = "error",
    unmatched = "error"
  ) |>
  mutate(tasa_fallecidos_100_mil = fallecidos / population * rate_multiplier)

tasas_promedio_provinciales <-
  tasas_anuales_provinciales |>
  summarise(
    tasa_promedio_anual_100_mil = mean(tasa_fallecidos_100_mil, na.rm = TRUE),
    fallecidos_2016_2025 = sum(fallecidos, na.rm = TRUE),
    poblacion_promedio_anual = mean(population, na.rm = TRUE),
    estados_dato = str_flatten(sort(unique(data_status)), collapse = "; "),
    source_series = first(source_series),
    .by = province
  ) |>
  arrange(desc(tasa_promedio_anual_100_mil))

siniestros_2025 <-
  siniestros_recientes |>
  filter(year == latest_year)

estado_dato_2025 <-
  siniestros_2025 |>
  distinct(data_status) |>
  pull(data_status)

serie_fuente_2025 <-
  siniestros_2025 |>
  distinct(source_series) |>
  pull(source_series)

distribucion_causa_2025 <-
  siniestros_2025 |>
  count(cause, name = "siniestros") |>
  mutate(
    participacion = siniestros / sum(siniestros, na.rm = TRUE),
    year = latest_year,
    data_status = estado_dato_2025,
    source_series = serie_fuente_2025
  ) |>
  arrange(desc(siniestros))

orden_dias <- c(
  "Lunes",
  "Martes",
  "Mi\u00e9rcoles",
  "Jueves",
  "Viernes",
  "S\u00e1bado",
  "Domingo"
)

distribucion_dia_2025 <-
  siniestros_2025 |>
  count(day, name = "siniestros") |>
  mutate(
    dia_semana = recode(
      as.character(day),
      "1" = "Lunes",
      "2" = "Martes",
      "3" = "Mi\u00e9rcoles",
      "4" = "Jueves",
      "5" = "Viernes",
      "6" = "S\u00e1bado",
      "7" = "Domingo"
    ),
    dia_semana = factor(dia_semana, levels = orden_dias),
    participacion = siniestros / sum(siniestros, na.rm = TRUE),
    year = latest_year,
    data_status = estado_dato_2025,
    source_series = serie_fuente_2025
  ) |>
  arrange(day)

distribucion_zona_clase_2025 <-
  siniestros_2025 |>
  count(zone, class, name = "siniestros") |>
  mutate(
    participacion_total = siniestros / sum(siniestros, na.rm = TRUE)
  ) |>
  mutate(
    participacion_zona = siniestros / sum(siniestros, na.rm = TRUE),
    .by = zone,
    year = latest_year,
    data_status = estado_dato_2025,
    source_series = serie_fuente_2025
  ) |>
  arrange(zone, desc(siniestros))

# INEC leaves the hour blank for some records; shares use records with hour.
distribucion_hora_2025 <-
  siniestros_2025 |>
  filter(!is.na(hour)) |>
  summarise(
    siniestros = n(),
    siniestros_domingo = sum(day == 7L),
    .by = hour
  ) |>
  complete(
    hour = 0:23,
    fill = list(siniestros = 0L, siniestros_domingo = 0L)
  ) |>
  mutate(
    participacion = siniestros / sum(siniestros),
    participacion_domingo = siniestros_domingo / sum(siniestros_domingo),
    year = latest_year,
    data_status = estado_dato_2025,
    source_series = serie_fuente_2025
  ) |>
  arrange(hour)

indicadores_2025 <-
  siniestros_2025 |>
  summarise(
    siniestros = n(),
    fallecidos = sum(num_fallecido),
    lesionados = sum(num_lesionado),
    siniestros_con_fallecidos = sum(num_fallecido > 0),
    siniestros_zona_urbana = sum(zone == "Urbana"),
    siniestros_sin_hora = sum(is.na(hour)),
    siniestros_domingo_con_hora = sum(day == 7L & !is.na(hour)),
    siniestros_domingo_madrugada = sum(day == 7L & hour <= 6, na.rm = TRUE)
  ) |>
  pivot_longer(everything(), names_to = "indicador", values_to = "valor") |>
  mutate(
    year = latest_year,
    data_status = estado_dato_2025,
    source_series = serie_fuente_2025
  )

# 3. Build figures ----

totales_nacionales_largos <-
  totales_nacionales |>
  pivot_longer(
    cols = c(siniestros, fallecidos, lesionados),
    names_to = "indicador",
    values_to = "total"
  ) |>
  mutate(
    indicador = recode(
      indicador,
      "siniestros" = "Siniestros",
      "fallecidos" = "Fallecidos",
      "lesionados" = "Lesionados"
    ),
    indicador = factor(
      indicador,
      levels = c("Siniestros", "Fallecidos", "Lesionados")
    )
  )

figura_totales_nacionales <-
  ggplot(totales_nacionales_largos, aes(x = year, y = total)) +
  geom_line(linewidth = 0.8, colour = "#006D77") +
  geom_point(aes(colour = data_status), size = 2.2) +
  facet_wrap(~indicador, scales = "free_y") +
  expand_limits(y = 0) +
  scale_x_continuous(
    breaks = seq(analysis_start_year, analysis_end_year, by = 2)
  ) +
  scale_y_continuous(labels = label_comma(big.mark = ".", decimal.mark = ",")) +
  scale_colour_manual(
    breaks = c("definitive", "semi_definitive", "provisional"),
    values = c(
      "definitive" = "#006D77",
      "semi_definitive" = "#CA6702",
      "provisional" = "#BB3E03"
    ),
    name = "Estado del dato",
    labels = c(
      "definitive" = "Definitivo",
      "semi_definitive" = "Semidefinitivo",
      "provisional" = "Provisional"
    )
  ) +
  labs(
    title = "Siniestros de tr\u00e1nsito, fallecidos y lesionados",
    subtitle = "Ecuador, 2016\u20132025",
    x = NULL,
    y = "N\u00famero de casos",
    caption = "Fuente: INEC, tabulado provincial 11."
  ) +
  theme_article +
  theme(
    strip.text = element_text(face = "bold")
  )

figura_tasas_provinciales <-
  ggplot(
    tasas_promedio_provinciales,
    aes(
      x = tasa_promedio_anual_100_mil,
      y = fct_reorder(province, tasa_promedio_anual_100_mil)
    )
  ) +
  geom_col(fill = "#0A9396") +
  scale_x_continuous(
    labels = label_number(
      accuracy = 0.1,
      big.mark = ".",
      decimal.mark = ","
    )
  ) +
  labs(
    title = "Tasa promedio anual de fallecidos por siniestros de tr\u00e1nsito",
    subtitle = "Por provincia, Ecuador, 2016\u20132025",
    x = "Fallecidos por cada 100.000 habitantes",
    y = NULL,
    caption = str_c(
      "Fuente: INEC, tabulado provincial 11 y proyecciones de poblaci\u00f3n, ",
      "revisi\u00f3n 2024."
    )
  ) +
  theme_article +
  theme(panel.grid.major.y = element_blank())

# Figure labels fix two INEC labels; the tables keep the official wording.
figura_causas_2025 <-
  ggplot(
    distribucion_causa_2025 |>
      mutate(
        cause = recode(
          cause,
          "Exceso velocidad" = "Exceso de velocidad",
          "Mal rebasamiento invadir carril" =
            "Mal rebasamiento o invasi\u00f3n de carril"
        )
      ),
    aes(x = siniestros, y = fct_reorder(cause, siniestros))
  ) +
  geom_col(fill = "#EE9B00") +
  scale_x_continuous(labels = label_comma(big.mark = ".", decimal.mark = ",")) +
  labs(
    title = "Siniestros de tr\u00e1nsito seg\u00fan causa registrada",
    subtitle = "Ecuador, 2025",
    x = "N\u00famero de siniestros",
    y = NULL,
    caption = "Fuente: INEC, microdatos abiertos. Dato provisional."
  ) +
  theme_article +
  theme(panel.grid.major.y = element_blank())

figura_dias_2025 <-
  ggplot(distribucion_dia_2025, aes(x = dia_semana, y = siniestros)) +
  geom_col(fill = "#005F73") +
  scale_y_continuous(labels = label_comma(big.mark = ".", decimal.mark = ",")) +
  labs(
    title = "Siniestros de tr\u00e1nsito seg\u00fan d\u00eda de la semana",
    subtitle = "Ecuador, 2025",
    x = NULL,
    y = "N\u00famero de siniestros",
    caption = "Fuente: INEC, microdatos abiertos. Dato provisional."
  ) +
  theme_article

figura_zona_clase_2025 <-
  ggplot(
    distribucion_zona_clase_2025,
    aes(
      x = zone,
      y = fct_reorder(class, siniestros, .fun = sum),
      fill = participacion_zona
    )
  ) +
  geom_tile(colour = "white", linewidth = 0.8) +
  geom_text(
    aes(
      label = str_c(
        label_percent(accuracy = 0.1, decimal.mark = ",", suffix = " %")(
          participacion_zona
        ),
        "\n",
        label_comma(big.mark = ".", decimal.mark = ",")(siniestros)
      ),
      colour = if_else(
        participacion_zona > mean(range(participacion_zona)),
        "white",
        "#001219"
      )
    ),
    size = 3.5,
    lineheight = 0.9
  ) +
  scale_colour_identity() +
  scale_fill_gradient(
    low = "#94D2BD",
    high = "#005F73",
    labels = label_percent(accuracy = 1, suffix = " %")
  ) +
  labs(
    title = "Siniestros de tr\u00e1nsito por zona y clase",
    subtitle = str_c(
      "Participaci\u00f3n de cada clase en los siniestros de su zona, ",
      "Ecuador, 2025"
    ),
    x = "Zona",
    y = "Clase de siniestro",
    fill = "Participaci\u00f3n en la zona",
    caption = "Fuente: INEC, microdatos abiertos. Dato provisional."
  ) +
  theme_article +
  theme(
    panel.grid = element_blank(),
    legend.key.width = unit(1.5, "cm")
  )

# 4. Write outputs ----

message("Writing descriptive tables and figures")

write_csv(
  totales_nacionales,
  file.path(tables_path, "totales_nacionales_2016_2025.csv")
)
write_csv(
  tasas_promedio_provinciales,
  file.path(tables_path, "tasas_fallecidos_provinciales_2016_2025.csv")
)
write_csv(
  distribucion_causa_2025,
  file.path(tables_path, "distribucion_causas_2025.csv")
)
write_csv(
  distribucion_dia_2025,
  file.path(tables_path, "distribucion_dias_2025.csv")
)
write_csv(
  distribucion_zona_clase_2025,
  file.path(tables_path, "distribucion_zona_clase_2025.csv")
)
write_csv(
  distribucion_hora_2025,
  file.path(tables_path, "distribucion_horas_2025.csv")
)
write_csv(
  indicadores_2025,
  file.path(tables_path, "indicadores_2025.csv")
)

saveRDS(
  list(
    totales_nacionales = totales_nacionales,
    tasas_promedio_provinciales = tasas_promedio_provinciales,
    distribucion_causa_2025 = distribucion_causa_2025,
    distribucion_dia_2025 = distribucion_dia_2025,
    distribucion_zona_clase_2025 = distribucion_zona_clase_2025,
    distribucion_hora_2025 = distribucion_hora_2025,
    indicadores_2025 = indicadores_2025
  ),
  file.path(tables_path, "tablas_descriptivas_2016_2025.rds")
)

figuras <- list(
  figura_totales_nacionales,
  figura_tasas_provinciales,
  figura_causas_2025,
  figura_dias_2025,
  figura_zona_clase_2025
)

nombres_figuras <- c(
  "totales_nacionales_2016_2025",
  "tasas_fallecidos_provinciales_2016_2025",
  "distribucion_causas_2025",
  "distribucion_dias_2025",
  "distribucion_zona_clase_2025"
)

walk2(
  figuras,
  nombres_figuras,
  \(figura, nombre_figura) {
    ggsave(
      file.path(figures_path, str_c(nombre_figura, ".png")),
      plot = figura,
      width = 23,
      height = 15,
      units = "cm",
      dpi = 300,
      device = ragg::agg_png
    )
    ggsave(
      file.path(figures_path, str_c(nombre_figura, ".pdf")),
      plot = figura,
      width = 23,
      height = 15,
      units = "cm",
      device = cairo_pdf
    )
  }
)

sessionInfo()
