# R Code Review: 02_describe_data.R
**Date:** 2026-09-26
**Reviewer:** r-reviewer agent

## Summary

- **Total issues:** 1
- **Critical:** 0
- **High:** 0
- **Medium:** 1 (improvement required before final delivery)
- **Low:** 0
- **Ready:** No. The five graphical fixes work, but one declared CSV output
  still contains corrupted provincial names.

The script completed successfully under the current `C` locale. `lintr` found
no automated findings. All five PNGs were inspected after that run: they have
correct Spanish accents, legible time labels, a shared 14-point serif theme,
Spanish decimal marks, and bottom legends. The national 2025 totals remain
20,346 siniestros, 2,354 fallecidos, and 17,932 lesionados. The analysis stays
within the prepared fields; it does not claim sex, age, or vehicle results.

## Issues

### Issue 1: The provincial-rate CSV preserves corrupted province names
- **File:** `scripts/02_describe_data.R:97`
- **Category:** Reproducibility
- **Severity:** Medium
- **Current:**
  ```r
  tasas_figura_provinciales <-
    tasas_promedio_provinciales |>
    mutate(
      province_figure = recode(
        province,
        "BolC-var" = "Bol\u00edvar",
        "CaC1ar" = "Ca\u00f1ar"
      )
    )
  ```
- **Proposed fix:**
  ```r
  # Correct the encoding while `01_prepare_data.R` reads the INEC source,
  # then regenerate its intermediate CSV before this script reads it.
  tasas_figura_provinciales <- tasas_promedio_provinciales
  ```
- **Rationale:** The plot-only recode makes the PNG labels correct, but
  `output/tables/tasas_fallecidos_provinciales_2016_2025.csv` still writes
  `CaC1ar`, `BolC-var`, `Los RC-os`, and other corrupted province names. The
  input must be decoded correctly in the preparation step, so every downstream
  table and figure shares the same valid province field. A downstream list of
  known broken spellings is incomplete and will not cover future values.

## Checklist Summary

| Category | Pass | Issues |
|----------|------|--------|
| Structure & Header | Yes | 0 |
| Assignment & Pipes | Yes | 0 |
| Packages | Yes | 0 |
| Reproducibility & Paths | No | 1 |
| Tidyverse Style — General | Yes | 0 |
| Tidyverse Style — Grouping & Joins | Yes | 0 |
| Tidyverse Style — purrr & Strings | Yes | 0 |
| Overengineering | Yes | 0 |
| Modelling | Yes | 0 |
| Figures | Yes | 0 |
| RDS Pattern | Yes | 0 |
| Console Output | Yes | 0 |
| Comments | Yes | 0 |
| Numerical Discipline | Yes | 0 |
| Error Handling | Yes | 0 |
