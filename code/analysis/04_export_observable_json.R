# ============================================================
# Exportar los datos de los gráficos interactivos
# Author: Daniel Sánchez Pazmiño
# Purpose: Escribir un JSON por gráfico del artículo para la versión
#   interactiva (Observable Plot) en elquantificador.org. Los valores salen
#   de las tablas que escribe 01_describe_data.R y el mapa repite sus pasos
#   de geometría (provincias del MGN 2026, Galápagos de la DPA 2020 movida
#   junto al continente y la zona no delimitada en gris). El Gráfico 5, la
#   rosa de fallecidos por hora, se dibuja con barras radiales.
# Inputs:  outputs/tables/totales_nacionales_2016_2025.csv
#          outputs/tables/tasas_fallecidos_provinciales_2016_2025.csv
#          outputs/tables/distribucion_causas_2025.csv
#          outputs/tables/distribucion_dias_2025.csv
#          outputs/tables/distribucion_horas_2025.csv
#          outputs/tables/distribucion_zona_clase_2025.csv
#          data/raw/mgn_2026_sectores/*.geojson
#          data/raw/limites_provinciales_dpa_2020.geojson
# Outputs: outputs/observable/grafico1.json, grafico2.json, grafico3.json,
#          grafico4.json, grafico5.json y grafico6.json
# ============================================================

# 0. Setup ----

library(dplyr)
library(geojsonsf)
library(jsonlite)
library(lwgeom)
library(purrr)
library(readr)
library(sf)
library(stringr)
library(tidyr)

source("code/functions/province_codes.R", encoding = "UTF-8")

tables_path <- "outputs/tables"
sectors_path <- "data/raw/mgn_2026_sectores"
dpa_2020_file <- "data/raw/limites_provinciales_dpa_2020.geojson"
output_dir <- "outputs/observable"
script_path <- "code/analysis/04_export_observable_json.R"

# Mismos ajustes del mapa que 01_describe_data.R, en metros (UTM 17S). La
# tolerancia web simplifica más que la del PNG para que el JSON pese poco.
map_crs <- 32717
sliver_buffer <- 30
web_tolerance <- 1500
galapagos_gap <- 90000
galapagos_frame_margin <- 25000

dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Las etiquetas siguen el formato de los gráficos de R: "39,3 %" y "2.450".
pct_label <- function(x) {
  str_c(formatC(100 * x, format = "f", digits = 1, decimal.mark = ","), " %")
}
count_label <- function(x) {
  formatC(x, format = "d", big.mark = ".", decimal.mark = ",")
}

province_codes <-
  province_codes |>
  select(province_code, province)

# 1. Read inputs ----

totales_nacionales <- read_csv(
  file.path(tables_path, "totales_nacionales_2016_2025.csv"),
  show_col_types = FALSE
)
tasas_provinciales <- read_csv(
  file.path(tables_path, "tasas_fallecidos_provinciales_2016_2025.csv"),
  show_col_types = FALSE
)
causas <- read_csv(
  file.path(tables_path, "distribucion_causas_2025.csv"),
  show_col_types = FALSE
)
dias <- read_csv(
  file.path(tables_path, "distribucion_dias_2025.csv"),
  show_col_types = FALSE
)
horas <- read_csv(
  file.path(tables_path, "distribucion_horas_2025.csv"),
  show_col_types = FALSE
)
zona_clase <- read_csv(
  file.path(tables_path, "distribucion_zona_clase_2025.csv"),
  show_col_types = FALSE
)
sectores_mgn <-
  list.files(sectors_path, pattern = "\\.geojson$", full.names = TRUE) |>
  map(\(page_file) st_read(page_file, quiet = TRUE)) |>
  list_rbind() |>
  st_as_sf()
provincias_dpa <- st_read(dpa_2020_file, quiet = TRUE)

# 2. Gráfico 1: índices nacionales con base 2016 ----

grafico1_data <-
  totales_nacionales |>
  pivot_longer(
    c(siniestros, fallecidos, lesionados),
    names_to = "indicador",
    values_to = "total"
  ) |>
  mutate(
    indicador = str_to_title(indicador),
    indicador = factor(
      indicador,
      levels = c("Siniestros", "Fallecidos", "Lesionados")
    )
  ) |>
  arrange(indicador, year) |>
  mutate(indice_2016 = round(total / first(total) * 100, 2), .by = indicador) |>
  mutate(indicador = as.character(indicador)) |>
  select(year, indicador, indice_2016, total)

indice_minimo <- floor(min(grafico1_data$indice_2016) / 10) * 10
indice_maximo <- ceiling(max(grafico1_data$indice_2016) / 10) * 10

grafico1_json <- list(
  id = "siniestros-transito-grafico1",
  kind = "line",
  config = list(
    x = "year",
    y = "indice_2016",
    series = "indicador",
    x_format = "year",
    x_ticks = c(2016, 2018, 2020, 2022, 2025),
    x_ticks_compact = c(2016, 2020, 2025),
    y_label = "Índice (2016 = 100)",
    y_domain = c(indice_minimo, indice_maximo),
    y_ticks = seq(indice_minimo, indice_maximo, by = 10),
    reference_y = 100,
    reference_dashed = TRUE,
    show_points = TRUE,
    palette = list(
      "Siniestros" = "#2D6A9F",
      "Fallecidos" = "#C83C3C",
      "Lesionados" = "#6FA6D3"
    ),
    line_dashes = list("Fallecidos" = "6,4", "Lesionados" = "1.5,4")
  ),
  source_script = script_path,
  data = grafico1_data
)

# 3. Gráfico 2: mapa de la tasa promedio de fallecidos ----

# Igual que en 01_describe_data.R: provincias del MGN 2026 unidas desde los
# sectores, con un buffer de ida y vuelta que cierra las rendijas.
provincias_mgn <-
  sectores_mgn |>
  st_transform(map_crs) |>
  st_make_valid() |>
  mutate(province_code = str_sub(sec, 1, 2)) |>
  summarise(across(geometry, st_union), .by = province_code) |>
  st_buffer(sliver_buffer) |>
  st_buffer(-sliver_buffer)

galapagos_dpa <-
  provincias_dpa |>
  filter(provincia == "20") |>
  st_transform(map_crs) |>
  select(province_code = provincia)

mapa_tasas <-
  provincias_mgn |>
  filter(!province_code %in% c("20", "90")) |>
  bind_rows(galapagos_dpa) |>
  inner_join(province_codes, by = join_by(province_code)) |>
  inner_join(
    tasas_provinciales |> select(province, tasa_promedio_anual_100_mil),
    by = join_by(province)
  ) |>
  st_simplify(preserveTopology = TRUE, dTolerance = web_tolerance)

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
  st_buffer(galapagos_frame_margin, joinStyle = "MITRE", mitreLimit = 2)

# Cada nombre va en un punto dentro de su provincia; los desplazamientos,
# en kilómetros, separan los nombres de las provincias pequeñas de la sierra
# como lo hace ggrepel en el PNG.
desplazamientos <- tribble(
  ~province, ~dx_km, ~dy_km,
  "Carchi", 40, 12,
  "Imbabura", -10, -10,
  "Pichincha", 20, 15,
  "Santo Domingo de los Tsáchilas", -20, -12,
  "Bolívar", -10, 10,
  "Chimborazo", 15, -22,
  "Tungurahua", 25, 0
)

mapa_provincias <-
  bind_rows(mapa_continente, mapa_galapagos) |>
  mutate(
    etiqueta = case_when(
      province == "Santo Domingo de los Tsáchilas" ~ "Santo Domingo",
      province == "Morona Santiago" ~ "Morona\nSantiago",
      province == "Zamora Chinchipe" ~ "Zamora\nChinchipe",
      .default = province
    )
  )

puntos_utm <-
  mapa_provincias |>
  st_point_on_surface()

coordenadas_etiqueta <-
  st_coordinates(puntos_utm) |>
  as_tibble() |>
  mutate(province = puntos_utm$province) |>
  left_join(desplazamientos, by = join_by(province)) |>
  mutate(
    X = X + 1000 * coalesce(dx_km, 0),
    Y = Y + 1000 * coalesce(dy_km, 0)
  ) |>
  st_as_sf(coords = c("X", "Y"), crs = map_crs) |>
  st_transform(4326)

coordenadas_etiqueta <-
  st_coordinates(coordenadas_etiqueta) |>
  as_tibble() |>
  transmute(
    province = coordenadas_etiqueta$province,
    label_lon = round(X, 4),
    label_lat = round(Y, 4)
  )

zona_no_delimitada <-
  provincias_mgn |>
  filter(province_code == "90") |>
  st_simplify(preserveTopology = TRUE, dTolerance = web_tolerance) |>
  mutate(provincia = "Zona no delimitada", hours = NA_real_)

# El renderer lee la tasa en properties.hours; frame marca el marco.
mapa_web <-
  mapa_provincias |>
  left_join(coordenadas_etiqueta, by = join_by(province)) |>
  transmute(
    provincia = province,
    etiqueta,
    hours = round(tasa_promedio_anual_100_mil, 2),
    label_lon,
    label_lat
  ) |>
  bind_rows(select(zona_no_delimitada, provincia, hours)) |>
  bind_rows(st_sf(frame = TRUE, geometry = marco_galapagos))

# La simplificación puede dejar anillos inválidos o colecciones con líneas
# sueltas; el mapa web solo dibuja polígonos válidos. El renderer espera
# los anillos exteriores en sentido antihorario, como
# pide el estándar GeoJSON: st_force_polygon_cw() pone todos en sentido
# horario y st_reverse() los invierte.
mapa_web <-
  mapa_web |>
  st_make_valid() |>
  st_collection_extract("POLYGON") |>
  st_cast("MULTIPOLYGON") |>
  st_transform(4326) |>
  st_force_polygon_cw() |>
  st_reverse()

# Cada provincia pasa a un objeto GeoJSON con 4 decimales (unos 10 m),
# suficiente para un mapa de página web. geojsonsf conserva el sentido de
# los anillos; el driver GeoJSON de GDAL lo cambiaba en Galápagos.
grafico2_features <-
  sf_geojson(mapa_web, atomise = TRUE, digits = 4) |>
  map(\(feature) fromJSON(feature, simplifyVector = FALSE))

grafico2_json <- list(
  id = "siniestros-transito-grafico2",
  kind = "province-map",
  config = list(
    bins = c(6, 9, 12, 15),
    colors = c("#FEE5D9", "#FCAE91", "#FB6A4A", "#DE2D26", "#A50F15"),
    legend_title = "Fallecidos por cada 100.000 habitantes",
    value_unit = "fallecidos por cada 100.000 habitantes",
    value_decimals = 1,
    unknown_label = "Zona no delimitada",
    label_field = "etiqueta",
    map_max_width = 720,
    map_aspect = 0.8,
    labels_compact = FALSE
  ),
  source_script = script_path,
  data = grafico2_features
)

# 4. Gráfico 3: siniestros por causa ----

# Mismas dos correcciones de nombre que la figura de R; la tabla conserva
# la redacción del INEC.
grafico3_data <-
  causas |>
  mutate(
    causa = case_when(
      cause == "Exceso velocidad" ~ "Exceso de velocidad",
      cause == "Mal rebasamiento invadir carril" ~
        "Mal rebasamiento o invasión de carril",
      .default = cause
    ),
    serie = "Siniestros",
    participacion_pct = round(100 * participacion, 2),
    etiqueta = pct_label(participacion)
  ) |>
  arrange(desc(siniestros)) |>
  select(causa, serie, siniestros, participacion_pct, etiqueta)

grafico3_json <- list(
  id = "siniestros-transito-grafico3",
  kind = "horizontal-bar",
  config = list(
    category = "causa",
    series = "serie",
    category_order = grafico3_data$causa,
    value = "siniestros",
    label = "etiqueta",
    label_offset = 120,
    x_label = "Número de siniestros",
    x_ticks = c(0, 2000, 4000, 6000, 8000),
    x_ticks_compact = c(0, 4000, 8000),
    x_domain = c(0, 9300),
    margin_left = 260,
    category_mobile_labels = list(
      "Impericia e imprudencia del conductor" = "Impericia e imprudencia",
      "Mal rebasamiento o invasión de carril" = "Mal rebasamiento"
    ),
    height = 520,
    hide_legend = TRUE,
    palette = list("Siniestros" = "#6FA6D3"),
    tip_pointer = "y",
    tip_fields = list(
      list(field = "causa", label = "Causa"),
      list(field = "siniestros", label = "Siniestros", format = "number"),
      list(field = "etiqueta", label = "Participación")
    )
  ),
  source_script = script_path,
  data = grafico3_data
)

# 5. Gráfico 4: siniestros por día de la semana ----

grafico4_data <-
  dias |>
  arrange(day) |>
  mutate(
    participacion_pct = round(100 * participacion, 2),
    etiqueta = str_c(pct_label(participacion), "\n", count_label(siniestros)),
    participacion_texto = pct_label(participacion),
    siniestros_texto = count_label(siniestros)
  ) |>
  select(
    dia_semana,
    participacion_pct,
    siniestros,
    etiqueta,
    participacion_texto,
    siniestros_texto
  )

grafico4_json <- list(
  id = "siniestros-transito-grafico4",
  kind = "bar",
  config = list(
    x = "dia_semana",
    y = "participacion_pct",
    y_label = "Participación de los siniestros",
    y_format = "percent_points",
    y_ticks = c(0, 5, 10, 15, 20),
    label = "etiqueta",
    label_line_anchor = "bottom",
    label_compact = "participacion_texto",
    reference_y = round(100 / 7, 4),
    palette = list(
      "Lunes" = "#146C94",
      "Martes" = "#146C94",
      "Miércoles" = "#146C94",
      "Jueves" = "#146C94",
      "Viernes" = "#146C94",
      "Sábado" = "#D96C2C",
      "Domingo" = "#D96C2C"
    ),
    tip_fields = list(
      list(field = "dia_semana", label = "Día"),
      list(field = "participacion_texto", label = "Participación"),
      list(field = "siniestros_texto", label = "Siniestros")
    )
  ),
  source_script = script_path,
  data = grafico4_data
)

# 6. Gráfico 5: fallecidos por hora ----

# Una cuña por hora, desde las 00:00 arriba y en sentido horario, como el
# coord_polar() de 01_describe_data.R. La hora con más fallecidos va en
# naranja y su hora se escribe al centro. Los anillos repiten los cortes
# de pretty() del gráfico de R.

hora_pico <- slice_max(horas, fallecidos, n = 1, with_ties = FALSE)

radial_breaks <- pretty(c(0, max(horas$fallecidos)), n = 4)
radial_breaks <- radial_breaks[
  radial_breaks > 0 & radial_breaks <= max(horas$fallecidos)
]

grafico5_data <-
  horas |>
  arrange(hour) |>
  transmute(
    hora = hour,
    franja = str_c(
      str_pad(hour, 2, pad = "0"), ":00 a ",
      str_pad(hour, 2, pad = "0"), ":59"
    ),
    fallecidos,
    fallecidos_texto = count_label(fallecidos),
    participacion_texto = pct_label(participacion_fallecidos),
    color = if_else(hour == hora_pico$hour, "#D96C2C", "#146C94")
  )

grafico5_json <- list(
  id = "siniestros-transito-grafico5",
  kind = "polar-bar",
  config = list(
    angle = "hora",
    value = "fallecidos",
    color = "color",
    steps = 24,
    labels = seq(0, 21, by = 3),
    label_format = "hour",
    rings = radial_breaks,
    ring_unit = "fallecidos",
    center_label = str_c(
      "Pico\n", str_pad(hora_pico$hour, 2, pad = "0"), ":00"
    ),
    center_color = "#D96C2C",
    tip_lines = c(
      "{franja}",
      "Fallecidos: {fallecidos_texto}",
      "Del total con hora registrada: {participacion_texto}"
    )
  ),
  source_script = script_path,
  data = grafico5_data
)

# 7. Gráfico 6: siniestros por zona y clase ----

orden_clases <-
  zona_clase |>
  summarise(siniestros = sum(siniestros, na.rm = FALSE), .by = class) |>
  arrange(desc(siniestros)) |>
  pull(class)

grafico6_data <-
  zona_clase |>
  transmute(
    clase = class,
    zona = zone,
    participacion_pct = round(100 * participacion_zona, 2),
    etiqueta = pct_label(participacion_zona),
    siniestros
  )

grafico6_json <- list(
  id = "siniestros-transito-grafico6",
  kind = "horizontal-bar",
  config = list(
    category = "clase",
    series = "zona",
    category_order = orden_clases,
    series_order = c("Urbana", "Rural"),
    dodge = TRUE,
    value = "participacion_pct",
    value_format = "percent_points",
    label = "etiqueta",
    label_offset = 0.6,
    x_label = "Participación de la zona",
    x_domain = c(0, 55),
    x_ticks = c(0, 10, 20, 30, 40, 50),
    x_ticks_compact = c(0, 25, 50),
    margin_left = 150,
    palette = list("Rural" = "#9FC4DC", "Urbana" = "#2D6A9F"),
    tip_fields = list(
      list(field = "clase", label = "Clase"),
      list(field = "zona", label = "Zona"),
      list(field = "etiqueta", label = "Participación en su zona"),
      list(field = "siniestros", label = "Siniestros", format = "number")
    )
  ),
  source_script = script_path,
  data = grafico6_data
)

# 8. Write outputs ----

charts <- list(
  grafico1 = grafico1_json,
  grafico2 = grafico2_json,
  grafico3 = grafico3_json,
  grafico4 = grafico4_json,
  grafico5 = grafico5_json,
  grafico6 = grafico6_json
)

iwalk(
  charts,
  \(chart, name) write_json(
    chart,
    file.path(output_dir, str_c(name, ".json")),
    auto_unbox = TRUE,
    digits = NA,
    pretty = TRUE,
    dataframe = "rows",
    null = "null",
    na = "null"
  )
)

message("JSON de los gráficos interactivos escritos en ", output_dir)
