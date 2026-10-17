# ============================================================
# Describe current traffic-crash data for the Ecuador article
# Author: Daniel Sanchez
# Purpose: Produce article-ready descriptive tables and figures from the
#   prepared INEC provincial series and recent traffic-crash records.
# Inputs:  Prepared provincial history, population, and recent-record CSVs;
#   INEC MGN 2026 sectors and DPA 2020 provinces from
#   00_download_province_boundaries.R
# Outputs: Descriptive CSV and RDS tables; PNG and PDF figures
# ============================================================

# 0. Setup ----

library(dplyr)
library(forcats)
library(ggplot2)
library(ggrepel)
library(purrr)
library(readr)
library(scales)
library(sf)
library(stringr)
library(tidyr)

# Province codes and name variants shared with 01_prepare_data.R.
source("scripts/functions/province_codes.R", encoding = "UTF-8")

history_file <- "data/intermediate/siniestros_historia_provincial_2016_2025.csv"
national_file <- "data/intermediate/siniestros_historia_nacional_2016_2025.csv"
population_file <- "data/intermediate/poblacion_provincial_2016_2025.csv"
recent_file <- "data/intermediate/siniestros_recientes_2022_2025.csv"
sectors_path <- "data/raw/mgn_2026_sectores"
dpa_2020_file <- "data/raw/limites_provinciales_dpa_2020.geojson"
tables_path <- "output/tables"
figures_path <- "output/figures"
rate_multiplier <- 100000
analysis_start_year <- 2016L
analysis_end_year <- 2025L
latest_year <- 2025L

# Map settings in metres; the map is drawn in UTM zone 17S (EPSG:32717).
map_crs <- 32717
sliver_buffer <- 30
simplify_tolerance <- 800
galapagos_gap <- 90000
galapagos_frame_margin <- 25000
map_rate_breaks <- c(6, 9, 12, 15)

# The map joins on the DPA code and labels with the tabulation spelling.
province_codes <-
  province_codes |>
  select(province_code, province)

dir.create(tables_path, recursive = TRUE, showWarnings = FALSE)
dir.create(figures_path, recursive = TRUE, showWarnings = FALSE)

# base_size is 9 rather than the usual 14 because the figures are read at
# 84% of a web article's column width, where larger text crowds the panel.
theme_article <- function(base_size = 9) {
  theme_classic(base_size = base_size, base_family = "sans") +
    theme(
      axis.text = element_text(colour = "grey20", size = 7.5),
      axis.title.x = element_text(
        size = 7,
        margin = margin(t = 8),
        hjust = 0
      ),
      axis.title.y = element_text(
        size = 7,
        margin = margin(r = 6),
        hjust = 0.5
      ),
      axis.line = element_line(colour = "grey60"),
      legend.position = "none",
      panel.grid = element_blank(),
      plot.margin = margin(6, 36, 6, 16),
      strip.background = element_blank(),
      strip.text = element_text(colour = "grey20", size = 8, face = "bold")
    )
}

# 1. Read inputs ----

message("Reading prepared INEC traffic-crash data")

siniestros_historia <- read_csv(history_file, show_col_types = FALSE)
siniestros_nacionales <- read_csv(national_file, show_col_types = FALSE)
poblacion_provincial <- read_csv(population_file, show_col_types = FALSE)
siniestros_recientes <- read_csv(recent_file, show_col_types = FALSE)
sectores_mgn <-
  list.files(sectors_path, pattern = "\\.geojson$", full.names = TRUE) |>
  map(\(page_file) st_read(page_file, quiet = TRUE)) |>
  list_rbind() |>
  st_as_sf()
provincias_dpa <- st_read(dpa_2020_file, quiet = TRUE)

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

# Every province-year is present and complete (01_prepare_data.R checks
# this), so a missing value here would be an error, not something to skip.
tasas_promedio_provinciales <-
  tasas_anuales_provinciales |>
  summarise(
    tasa_promedio_anual_100_mil = mean(tasa_fallecidos_100_mil, na.rm = FALSE),
    fallecidos_2016_2025 = sum(fallecidos, na.rm = FALSE),
    poblacion_promedio_anual = mean(population, na.rm = FALSE),
    estados_dato = str_flatten(sort(unique(data_status)), collapse = "; "),
    source_series = first(source_series),
    .by = province
  ) |>
  arrange(desc(tasa_promedio_anual_100_mil))

# MGN 2026 sector codes start with the two-digit DPA province code. The
# small outward-inward buffer closes sliver gaps left between sectors.
provincias_mgn <-
  sectores_mgn |>
  st_transform(map_crs) |>
  st_make_valid() |>
  mutate(province_code = str_sub(sec, 1, 2)) |>
  summarise(across(geometry, st_union), .by = province_code) |>
  st_buffer(sliver_buffer) |>
  st_buffer(-sliver_buffer)

# Code 90 is INEC's undelimited zone; it belongs to no province, so it is
# drawn as a neutral area rather than joined to a rate.
zona_no_delimitada <-
  provincias_mgn |>
  filter(province_code == "90") |>
  st_simplify(preserveTopology = TRUE, dTolerance = simplify_tolerance)

# MGN 2026 sectors omit uninhabited Galapagos islands, so Galapagos comes
# from the INEC DPA 2020 provincial polygon.
galapagos_dpa <-
  provincias_dpa |>
  filter(provincia == "20") |>
  st_transform(map_crs) |>
  select(province_code = provincia)

mapa_tasas <-
  provincias_mgn |>
  filter(!province_code %in% c("20", "90")) |>
  bind_rows(galapagos_dpa) |>
  inner_join(
    province_codes,
    by = join_by(province_code),
    relationship = "one-to-one",
    unmatched = "error"
  ) |>
  inner_join(
    tasas_promedio_provinciales |>
      select(province, tasa_promedio_anual_100_mil),
    by = join_by(province),
    relationship = "one-to-one",
    unmatched = "error"
  ) |>
  st_simplify(preserveTopology = TRUE, dTolerance = simplify_tolerance)

# Galapagos sits about 1.000 km offshore; it is moved next to the coast so
# the mainland keeps a readable size, and framed to mark the relocation.
mapa_continente <- filter(mapa_tasas, province != "Galápagos")
mapa_galapagos <- filter(mapa_tasas, province == "Galápagos")

desplazamiento_galapagos <- c(
  st_bbox(mapa_continente)[["xmin"]] - galapagos_gap -
    st_bbox(mapa_galapagos)[["xmax"]],
  0
)

mapa_galapagos <-
  mapa_galapagos |>
  mutate(
    geometry = (geometry + desplazamiento_galapagos) |>
      st_set_crs(st_crs(mapa_tasas))
  )

marco_galapagos <-
  mapa_galapagos |>
  st_bbox() |>
  st_as_sfc() |>
  st_buffer(
    galapagos_frame_margin,
    joinStyle = "MITRE",
    mitreLimit = 2
  )

# Short names keep labels inside the map; the table keeps INEC names.
mapa_tasas <-
  bind_rows(mapa_continente, mapa_galapagos) |>
  mutate(
    etiqueta_provincia = recode_values(
      province,
      from = list(
        "Santo Domingo de los Tsáchilas",
        "Morona Santiago",
        "Zamora Chinchipe"
      ),
      to = list("Santo Domingo", "Morona\nSantiago", "Zamora\nChinchipe"),
      default = province
    )
  )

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
    dia_semana = factor(orden_dias[day], levels = orden_dias),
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
    fallecidos = sum(num_fallecido, na.rm = TRUE),
    .by = hour
  ) |>
  complete(
    hour = 0:23,
    fill = list(siniestros = 0L, siniestros_domingo = 0L, fallecidos = 0L)
  ) |>
  mutate(
    participacion = siniestros / sum(siniestros),
    participacion_domingo = siniestros_domingo / sum(siniestros_domingo),
    participacion_fallecidos = fallecidos / sum(fallecidos, na.rm = TRUE),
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
    indicador = recode_values(
      indicador,
      from = list("siniestros", "fallecidos", "lesionados"),
      to = list("Siniestros", "Fallecidos", "Lesionados"),
      unmatched = "error"
    ),
    indicador = factor(
      indicador,
      levels = c("Siniestros", "Fallecidos", "Lesionados")
    )
  ) |>
  arrange(indicador, year) |>
  mutate(
    indice_2016 = total / first(total) * 100,
    .by = indicador
  )

indice_minimo <- floor(min(totales_nacionales_largos$indice_2016) / 10) * 10
indice_maximo <- ceiling(max(totales_nacionales_largos$indice_2016) / 10) * 10

figura_totales_nacionales <-
  ggplot(
    totales_nacionales_largos,
    aes(x = year, y = indice_2016, colour = indicador, linetype = indicador)
  ) +
  geom_hline(yintercept = 100, colour = "grey75", linetype = "dashed") +
  geom_line(linewidth = 0.65) +
  geom_point(size = 1.8) +
  geom_text(
    data = filter(totales_nacionales_largos, year == analysis_end_year),
    aes(label = indicador),
    hjust = -0.1,
    nudge_x = 0.12,
    size = 2.4,
    show.legend = FALSE
  ) +
  scale_x_continuous(
    breaks = c(
      seq(analysis_start_year, analysis_end_year - 3, by = 2),
      analysis_end_year
    ),
    expand = expansion(mult = c(0.02, 0.02))
  ) +
  scale_y_continuous(
    labels = label_number(accuracy = 1, suffix = ""),
    breaks = seq(indice_minimo, indice_maximo, by = 10),
    limits = c(indice_minimo, indice_maximo),
    expand = expansion(mult = c(0, 0))
  ) +
  scale_colour_manual(
    values = c(
      "Siniestros" = "#2D6A9F",
      "Fallecidos" = "#C83C3C",
      "Lesionados" = "#6FA6D3"
    ),
    guide = "none"
  ) +
  scale_linetype_manual(
    values = c(
      "Siniestros" = "solid",
      "Fallecidos" = "dashed",
      "Lesionados" = "dotted"
    ),
    guide = "none"
  ) +
  labs(
    x = NULL,
    y = "\u00cdndice (2016 = 100)"
  ) +
  coord_cartesian(clip = "off") +
  theme_article() +
  theme(plot.margin = margin(6, 82, 6, 16))

# The map uses larger text than the other figures because it is read at
# 84% of the page width and the reviewer found the earlier labels too small.
figura_tasas_provinciales <-
  ggplot(mapa_tasas) +
  geom_sf(
    data = zona_no_delimitada,
    fill = "grey88",
    colour = "white",
    linewidth = 0.3
  ) +
  geom_sf(
    aes(fill = tasa_promedio_anual_100_mil),
    colour = "white",
    linewidth = 0.3
  ) +
  geom_sf(
    data = marco_galapagos,
    fill = NA,
    colour = "grey55",
    linewidth = 0.4
  ) +
  geom_text_repel(
    aes(label = etiqueta_provincia, geometry = geometry),
    stat = "sf_coordinates",
    size = 3.8,
    family = "sans",
    colour = "grey10",
    lineheight = 0.85,
    bg.colour = "white",
    bg.r = 0.12,
    min.segment.length = 0.3,
    segment.colour = "grey35",
    segment.size = 0.3,
    box.padding = 0.2,
    point.padding = 0,
    max.overlaps = Inf,
    seed = 42
  ) +
  scale_fill_fermenter(
    palette = "Reds",
    direction = 1,
    breaks = map_rate_breaks,
    labels = label_number(accuracy = 1, big.mark = ".", decimal.mark = ",")
  ) +
  guides(
    fill = guide_coloursteps(
      title.position = "top",
      title.hjust = 0.5,
      even.steps = TRUE
    )
  ) +
  labs(
    fill = "Fallecidos por cada 100.000 habitantes",
    x = NULL,
    y = NULL
  ) +
  theme_void(base_size = 13, base_family = "sans") +
  theme(
    legend.position = "bottom",
    legend.title = element_text(size = 12.5, colour = "grey15"),
    legend.text = element_text(size = 12, colour = "grey20"),
    legend.key.width = unit(2.6, "cm"),
    legend.key.height = unit(0.45, "cm"),
    plot.margin = margin(4, 4, 4, 4),
    plot.background = element_rect(fill = "white", colour = NA)
  )

# Figure labels fix two INEC labels; the tables keep the official wording.
figura_causas_2025 <-
  ggplot(
    distribucion_causa_2025 |>
      mutate(
        cause = recode_values(
          cause,
          from = list("Exceso velocidad", "Mal rebasamiento invadir carril"),
          to = list(
            "Exceso de velocidad",
            "Mal rebasamiento o invasi\u00f3n de carril"
          ),
          default = cause
        )
      ),
    aes(x = siniestros, y = fct_reorder(cause, siniestros))
  ) +
  geom_col(fill = "#6FA6D3") +
  geom_text(
    aes(
      label = label_percent(
        accuracy = 0.1,
        decimal.mark = ",",
        suffix = " %"
      )(participacion)
    ),
    hjust = -0.1,
    size = 2.4,
    colour = "grey20"
  ) +
  scale_x_continuous(
    labels = label_comma(big.mark = ".", decimal.mark = ","),
    expand = expansion(mult = c(0, 0.16))
  ) +
  coord_cartesian(clip = "off") +
  labs(
    x = "N\u00famero de siniestros",
    y = NULL
  ) +
  theme_article()

figura_dias_2025 <-
  ggplot(
    distribucion_dia_2025 |>
      mutate(
        color_barra = if_else(day %in% c(6, 7), "#D96C2C", "#146C94"),
        etiqueta = str_c(
          label_percent(accuracy = 0.1, decimal.mark = ",", suffix = " %")(
            participacion
          ),
          "\n",
          label_comma(big.mark = ".", decimal.mark = ",")(siniestros)
        )
      ),
    aes(x = dia_semana, y = participacion)
  ) +
  geom_hline(
    yintercept = 1 / 7,
    colour = "grey60",
    linetype = "dashed",
    linewidth = 0.5
  ) +
  geom_col(aes(fill = color_barra), width = 0.72) +
  scale_fill_identity() +
  geom_text(
    aes(label = etiqueta),
    vjust = -0.2,
    lineheight = 0.9,
    size = 2.3,
    colour = "grey20"
  ) +
  scale_y_continuous(
    labels = label_percent(accuracy = 5, decimal.mark = ",", suffix = " %"),
    breaks = seq(0, 0.2, by = 0.05),
    expand = expansion(mult = c(0, 0.18))
  ) +
  coord_cartesian(clip = "off") +
  labs(
    x = NULL,
    y = "Participaci\u00f3n de los siniestros"
  ) +
  theme_article() +
  theme(
    axis.text.x = element_text(size = 7.5),
    panel.grid.major.y = element_line(
      colour = "grey85",
      linewidth = 0.3
    )
  )

hora_pico_figura <-
  slice_max(distribucion_hora_2025, fallecidos, n = 1, with_ties = FALSE)

hora_radar <-
  distribucion_hora_2025 |>
  mutate(
    hora_factor = factor(hour, levels = 0:23),
    color_barra = if_else(
      hour == hora_pico_figura$hour,
      "#D96C2C",
      "#146C94"
    )
  )

radial_breaks <- pretty(c(0, max(hora_radar$fallecidos)), n = 4)
radial_breaks <- radial_breaks[
  radial_breaks >= 0 & radial_breaks <= max(hora_radar$fallecidos)
]

hora_pico_centro <- data.frame(
  hora_factor = factor(0, levels = 0:23),
  y = 0,
  etiqueta = str_c(
    "Pico\n",
    str_pad(hora_pico_figura$hour, 2, pad = "0"),
    ":00"
  )
)

figura_horas_2025 <-
  ggplot(hora_radar, aes(x = hora_factor, y = fallecidos)) +
  geom_col(
    aes(fill = color_barra),
    width = 1,
    colour = "white",
    linewidth = 0.2
  ) +
  scale_fill_identity() +
  geom_label(
    data = hora_pico_centro,
    aes(x = hora_factor, y = y, label = etiqueta),
    inherit.aes = FALSE,
    colour = "#D96C2C",
    fill = "white",
    linewidth = 0,
    fontface = "bold",
    size = 3.4,
    lineheight = 0.9
  ) +
  coord_polar(start = -pi / 24, clip = "off") +
  scale_x_discrete(
    breaks = as.character(seq(0, 23, by = 3)),
    labels = str_c(str_pad(seq(0, 23, by = 3), 2, pad = "0"), ":00")
  ) +
  scale_y_continuous(
    breaks = radial_breaks,
    labels = label_comma(big.mark = ".", decimal.mark = ","),
    expand = expansion(mult = c(0, 0.12))
  ) +
  labs(
    x = NULL,
    y = "Fallecidos"
  ) +
  theme_article() +
  theme(
    axis.text.x = element_text(size = 7, colour = "grey20"),
    axis.text.y = element_text(size = 6.5, colour = "grey30"),
    axis.title.y = element_text(size = 7, colour = "grey30"),
    axis.ticks = element_blank(),
    panel.grid.major = element_line(
      colour = "grey85",
      linewidth = 0.35,
      linetype = "dashed"
    ),
    panel.grid.minor = element_blank(),
    plot.margin = margin(-12, 36, -12, 16)
  )

figura_zona_clase_2025 <-
  ggplot(
    distribucion_zona_clase_2025,
    aes(
      x = participacion_zona,
      y = fct_reorder(class, siniestros, .fun = sum),
      fill = zone
    )
  ) +
  geom_col(
    position = position_dodge(width = 0.75),
    width = 0.65
  ) +
  geom_text(
    aes(
      label = label_percent(
        accuracy = 0.1,
        decimal.mark = ",",
        suffix = " %"
      )(participacion_zona)
    ),
    position = position_dodge(width = 0.75),
    hjust = -0.1,
    size = 2.2,
    colour = "grey20"
  ) +
  scale_x_continuous(
    labels = label_percent(accuracy = 1, decimal.mark = ",", suffix = " %"),
    expand = expansion(mult = c(0, 0.16))
  ) +
  scale_fill_manual(
    values = c("Rural" = "#9FC4DC", "Urbana" = "#2D6A9F")
  ) +
  coord_cartesian(clip = "off") +
  labs(
    x = "Participaci\u00f3n de la zona",
    y = NULL,
    fill = NULL
  ) +
  theme_article() +
  theme(
    legend.position = "top",
    legend.justification = "left",
    legend.text = element_text(size = 7)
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
  figura_horas_2025,
  figura_zona_clase_2025
)

nombres_figuras <- c(
  "totales_nacionales_2016_2025",
  "tasas_fallecidos_provinciales_2016_2025",
  "distribucion_causas_2025",
  "distribucion_dias_2025",
  "distribucion_horas_2025",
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
