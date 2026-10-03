# ============================================================
# Download official INEC provincial boundaries
# Author: Daniel Sanchez
# Purpose: Download the most recent INEC geometry that covers every province.
#   INEC publishes the Marco Geoestadistico Nacional (MGN) 2026 only as
#   census-sector polygons and provincial boundary lines, so the sector
#   polygons are downloaded here and dissolved to provinces downstream.
#   MGN 2026 sectors omit uninhabited Galapagos islands, so the INEC DPA 2020
#   provincial polygons are also downloaded to draw Galapagos in full.
#   Both layers come from INEC's public ArcGIS REST server; no shapefile
#   download exists for either edition.
# Inputs:  INEC ArcGIS REST layers mgn_26/service_mgn26 (layer 11, sec_simp)
#   and Hosted/DPA_2020 (layer 0, INEC_PRO_A)
# Outputs: GeoJSON pages of MGN 2026 sectors in the mgn_2026_sectores folder
#   and DPA 2020 provinces as limites_provinciales_dpa_2020.geojson, both
#   under data/raw
# ============================================================

# 0. Setup ----

library(jsonlite)
library(purrr)
library(sf)
library(stringr)

download_timeout <- 180
inec_rest_url <- str_c(
  "https://idgn.ecuadorencifras.gob.ec/server/rest/services"
)
sectors_url <- str_c(
  inec_rest_url,
  "/mgn_26/service_mgn26/FeatureServer/11/query"
)
dpa_2020_url <- str_c(
  inec_rest_url,
  "/Hosted/DPA_2020/FeatureServer/0/query",
  "?where=1%3D1&outFields=provincia,nom_pro&f=geojson"
)
sectors_path <- "data/raw/mgn_2026_sectores"
dpa_2020_file <- "data/raw/limites_provinciales_dpa_2020.geojson"
page_size <- 1000L
expected_dpa_features <- 25L

dir.create(sectors_path, recursive = TRUE, showWarnings = FALSE)

# The INEC server drops connections under repeated queries, so each request
# pauses first and retries with an increasing wait. A timeout or truncated
# file only raises a warning in download.file(), so it is promoted to an
# error and the partial file is removed before the retry.
download_patiently <- insistently(
  \(url, destination) {
    Sys.sleep(1)
    tryCatch(
      download.file(url, destination, mode = "wb", quiet = TRUE),
      warning = \(warning_condition) {
        unlink(destination)
        stop(conditionMessage(warning_condition), call. = FALSE)
      }
    )
  },
  rate = rate_backoff(pause_base = 5, pause_cap = 120, max_times = 8),
  quiet = FALSE
)

# 1. Download MGN 2026 sectors ----

message("Downloading INEC MGN 2026 census sectors")

options(timeout = download_timeout)

sector_count <- fromJSON(
  str_c(sectors_url, "?where=1%3D1&returnCountOnly=true&f=json")
)$count

page_offsets <- seq(0L, sector_count - 1L, by = page_size)
page_files <- file.path(
  sectors_path,
  str_c("sectores_", str_pad(page_offsets, 5, pad = "0"), ".geojson")
)
page_urls <- str_c(
  sectors_url,
  "?where=1%3D1&outFields=sec&orderByFields=objectid",
  "&resultOffset=", page_offsets,
  "&resultRecordCount=", page_size,
  "&f=geojson"
)

# Pages already cached are kept, so an interrupted run resumes.
pending_pages <- !file.exists(page_files)

walk2(page_urls[pending_pages], page_files[pending_pages], download_patiently)

# 2. Download DPA 2020 provinces ----

message("Downloading INEC DPA 2020 provincial polygons")

invisible(download_patiently(dpa_2020_url, dpa_2020_file))

# 3. Check downloads ----

sectores_mgn <-
  page_files |>
  map(\(page_file) st_read(page_file, quiet = TRUE)) |>
  list_rbind() |>
  st_as_sf()

if (nrow(sectores_mgn) != sector_count) {
  stop(
    "Expected ", sector_count, " MGN 2026 sectors in ", sectors_path,
    "; found ", nrow(sectores_mgn), ". Delete incomplete pages and rerun."
  )
}

provincias_dpa <- st_read(dpa_2020_file, quiet = TRUE)

# DPA 2020 lists 24 provinces plus one feature of unassigned islets ("I*").
if (nrow(provincias_dpa) != expected_dpa_features) {
  stop(
    "Expected ", expected_dpa_features, " features in ", dpa_2020_file,
    "; found ", nrow(provincias_dpa)
  )
}
