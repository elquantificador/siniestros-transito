# ============================================================
# INEC province codes and name variants
# Author: Daniel Sanchez
# Purpose: One crosswalk between the INEC DPA province code, the spelling
#   used by the INEC tabulations, the upper-case spelling without accents
#   used by the 2022 open microdata, and the sheet name of each province in
#   the population projection workbook. Sourced by 01_prepare_data.R and
#   02_describe_data.R so both scripts share one definition.
# Inputs:  None
# Outputs: The tibble province_codes in the calling environment
# ============================================================

library(tibble)

province_codes <- tribble(
  ~province_code, ~province, ~province_2022, ~population_sheet,
  "01", "Azuay", "AZUAY", "azuay_n",
  "02", "Bolívar", "BOLIVAR", "bolivar_n",
  "03", "Cañar", "CANAR", "canar_n",
  "04", "Carchi", "CARCHI", "carchi_n",
  "05", "Cotopaxi", "COTOPAXI", "cotopaxi_n",
  "06", "Chimborazo", "CHIMBORAZO", "chimborazo_n",
  "07", "El Oro", "EL ORO", "el_oro_n",
  "08", "Esmeraldas", "ESMERALDAS", "esmeraldas_n",
  "09", "Guayas", "GUAYAS", "guayas_n",
  "10", "Imbabura", "IMBABURA", "imbabura_n",
  "11", "Loja", "LOJA", "loja_n",
  "12", "Los Ríos", "LOS RIOS", "los_rios_n",
  "13", "Manabí", "MANABI", "manabi_n",
  "14", "Morona Santiago", "MORONA SANTIAGO", "morona_n",
  "15", "Napo", "NAPO", "napo_n",
  "16", "Pastaza", "PASTAZA", "pastaza_n",
  "17", "Pichincha", "PICHINCHA", "pichincha_n",
  "18", "Tungurahua", "TUNGURAHUA", "tungurahua_n",
  "19", "Zamora Chinchipe", "ZAMORA CHINCHIPE", "zamora_n",
  "20", "Galápagos", "GALAPAGOS", "galapagos_n",
  "21", "Sucumbíos", "SUCUMBIOS", "sucumbios_n",
  "22", "Orellana", "ORELLANA", "orellana_n",
  "23",
  "Santo Domingo de los Tsáchilas",
  "SANTO DOMINGO DE LOS TSACHILAS",
  "santo_domingo_n",
  "24", "Santa Elena", "SANTA ELENA", "santa_elena_n"
)
