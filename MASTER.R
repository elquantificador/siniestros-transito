# ============================================================
# Reproduce the traffic-crash article data, tables and figures
# Author: Daniel Sanchez
# Purpose: Run the pipeline scripts in order from the repository root.
#   Downloads are cached, so a second run only repeats the preparation and
#   description steps. Rendering the article is a separate step documented
#   in README.md.
# Inputs:  The scripts in scripts/
# Outputs: The downloaded, prepared and described files under data/ and
#   output/
# ============================================================

# 0. Setup ----

pipeline_scripts <- c(
  "scripts/00_download_inec_inputs.R",
  "scripts/00_download_province_boundaries.R",
  "scripts/01_prepare_data.R",
  "scripts/02_describe_data.R",
  "scripts/03_describe_severity.R"
)

# 1. Run the pipeline ----

# Each script runs in its own environment so objects do not leak between
# steps; a failed assertion in any script stops the run.
for (pipeline_script in pipeline_scripts) {
  message("Running ", pipeline_script)
  source(pipeline_script, local = new.env(), encoding = "UTF-8")
}
