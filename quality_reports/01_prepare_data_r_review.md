# R Code Review: 01_prepare_data.R

**Date:** 2026-09-25
**Reviewer:** r-reviewer agent

## Summary

- **Total issues:** 6
- **Critical:** 0
- **High:** 2 (blocks a fully reproducible and interpretable article pipeline)
- **Medium:** 2 (could produce invalid longitudinal comparisons)
- **Low:** 2 (configuration and maintainability)

The script completes successfully in a single, isolated R session. It wrote
720 provincial-history rows, 84,299 recent crash records, and 240 population
rows. The recent-record totals reconcile to the official national counts:
21,739 / 2,202 / 19,006 for 2022; 20,994 / 2,373 / 18,605 for 2023;
21,220 / 2,302 / 18,312 for 2024; and 20,346 / 2,354 / 17,932 for 2025
(crashes / deaths / injuries).

The `vroom_write_connection_` error observed during review was caused by two
R processes writing the same files under `data/intermediate` at once. It did
not reproduce in an isolated run, so it is not recorded as a script defect.

`lintr::lint_dir("scripts")` returned no findings using its defaults. The
repository has neither `.lintr` nor `scripts/style_project.R`, so the
project-specific formatting check required by the coding standard could not
be run.

## Issues

### Issue 1: The raw INEC inputs cannot be recreated by this pipeline

- **File:** `scripts/01_prepare_data.R:4-8`
- **Category:** Paths
- **Severity:** High
- **Current:**

  ```r
  # Purpose: Prepare the official provincial series, recent records, and
  #   population denominators from INEC source files downloaded to data/raw.
  # Inputs:  INEC traffic-crash tabulations and microdata; INEC population
  #   projections, revision 2024
  ```

- **Proposed fix:**

  ```r
  # In a separate preceding script, e.g. scripts/00_download_inec_inputs.R:
  # - download each documented INEC URL to data/raw
  # - extract the four crash-data archives to their documented folders
  # - preserve the downloaded raw files unchanged
  ```

- **Rationale:** The present script requires a manually populated
  `data/raw/` directory. The source manifest documents the files, but a new
  researcher cannot recreate the selected INEC vintage or refresh the data by
  running the repository. The project standard requires a numbered,
  programmatic acquisition step for Ecuadorian government sources when an API
  is unavailable.

### Issue 2: Category fields mix labels and unexplained codes across years

- **File:** `scripts/01_prepare_data.R:403-415`
- **Category:** Tidyverse
- **Severity:** High
- **Current:**

  ```r
  transmute(
    year,
    province,
    canton,
    month,
    day,
    hour = parse_number(hora),
    zone = zona,
    class = clase,
    cause = causa,
    num_fallecido = parse_number(num_fallecido),
    num_lesionado = parse_number(num_lesionado),
    total_victimas = parse_number(total_victimas)
  )
  ```

- **Proposed fix:**

  ```r
  transmute(
    year,
    province,
    canton,
    month,
    day,
    hour = parse_number(hora),
    zone_source = zona,
    class_source = clase,
    cause_source = causa,
    num_fallecido = parse_number(num_fallecido),
    num_lesionado = parse_number(num_lesionado),
    total_victimas = parse_number(total_victimas)
  ) |>
  left_join(
    category_crosswalk,
    by = join_by(year, zone_source, class_source, cause_source),
    relationship = "many-to-one",
    multiple = "error",
    unmatched = "error"
  )
  ```

- **Rationale:** In the produced CSV, 2022 has values such as `URBANA` and
  `PÉRDIDA DE PISTA`, whereas 2023–2025 contain values such as `1`, `2`, and
  `3`. The script downloads the INEC variable dictionary but never uses it.
  A chart or table by zone, crash class, or cause would otherwise either show
  undecipherable categories or compare codes with labels as if they were
  different categories. Preserve each original value and map it with an
  explicit, versioned crosswalk before article analysis.

### Issue 3: Canton has incompatible meanings before and after 2022

- **File:** `scripts/01_prepare_data.R:397-401`
- **Category:** Tidyverse
- **Severity:** Medium
- **Current:**

  ```r
  canton = if_else(
    str_detect(canton, "^\\d+$"),
    str_pad(canton, width = 4, side = "left", pad = "0"),
    str_to_title(canton)
  )
  ```

- **Proposed fix:**

  ```r
  canton_source <- canton

  # Retain source values, then use an official canton crosswalk to create
  # one canton_code and one canton_name for every year.
  ```

- **Rationale:** The output calls both types of values `canton`, but 2022
  contains names such as `Cuenca` while 2023–2025 contain codes such as
  `0101`. They cannot support a 2022–2025 canton comparison, join, or map as
  written. Keeping the source field and adding a common code/name pair makes
  the later analysis unambiguous.

### Issue 4: Two official outputs give different 2022–2023 provincial totals without a visible provenance field

- **File:** `scripts/01_prepare_data.R:237-285`
- **Category:** Numerical
- **Severity:** Medium
- **Current:**

  ```r
  siniestros_historia_provincial <-
    history_raw |>
    # ...
    transmute(
      province,
      year = as.integer(year),
      metric,
      value = as.integer(value),
      data_status
    )
  ```

- **Proposed fix:**

  ```r
  transmute(
    province,
    year = as.integer(year),
    metric,
    value = as.integer(value),
    data_status,
    source_series = "INEC tabulation 11, provincial"
  )
  ```

- **Rationale:** Summing this provincial-history output gives 2,193 deaths
  and 18,997 injuries in 2022, and 2,361 deaths and 18,600 injuries in 2023.
  The recent microdata output gives 2,202 / 19,006 and 2,373 / 18,605 for
  those same years. The difference is in the INEC sources, not an arithmetic
  error in the script, but the two outputs currently do not expose their
  distinct series and geographic treatment. A downstream merge could create
  an artificial break. Record provenance explicitly and choose one documented
  series for every statistic used in the article.

### Issue 5: Provisionality is lost from the recent-record output

- **File:** `scripts/01_prepare_data.R:403-417`
- **Category:** Reproducibility
- **Severity:** Low
- **Current:**

  ```r
  transmute(
    year,
    province,
    canton,
    month,
    day,
    hour = parse_number(hora),
    zone = zona,
    class = clase,
    cause = causa,
    num_fallecido = parse_number(num_fallecido),
    num_lesionado = parse_number(num_lesionado),
    total_victimas = parse_number(total_victimas)
  )
  ```

- **Proposed fix:**

  ```r
  # Add the same year-level data_status used in the provincial series before
  # writing recent records; 2024 and 2025 remain provisional in this vintage.
  ```

- **Rationale:** The historical output preserves `definitive`,
  `semi_definitive`, and `provisional`, but the record-level output drops that
  information. The article needs to identify provisional results whenever it
  uses recent detailed records.

### Issue 6: Year boundaries are repeated instead of configured once

- **File:** `scripts/01_prepare_data.R:125,149,173,197,312,324,477`
- **Category:** Paths
- **Severity:** Low
- **Current:**

  ```r
  mutate(hora = NA_character_, year = 2022L)
  # ...
  filter(year >= 2023L)
  # ...
  filter(year >= 2016L, year <= 2025L)
  ```

- **Proposed fix:**

  ```r
  history_start_year <- 2016L
  history_end_year <- 2025L
  recent_start_year <- 2022L
  recent_end_year <- 2025L
  ```

- **Rationale:** These boundaries define the analysis period and appear in
  several transformations. Named setup values make the next annual refresh
  less error-prone and satisfy the project rule that years belong in
  configuration.

## Checklist Summary

| Category | Pass | Issues |
|----------|------|--------|
| Structure & Header | Yes | 0 |
| Assignment & Pipes | Yes | 0 |
| Packages | Yes | 0 |
| Reproducibility & Paths | No | 3 |
| Tidyverse Style — General | No | 2 |
| Tidyverse Style — Grouping & Joins | Yes | 0 |
| Tidyverse Style — purrr & Strings | Yes | 0 |
| Overengineering | Yes | 0 |
| Modelling | Yes | 0 |
| Figures | Yes | 0 |
| RDS Pattern | Yes | 0 |
| Console Output | Yes | 0 |
| Comments | Yes | 0 |
| Numerical Discipline | No | 1 |
| Error Handling | Yes | 0 |
