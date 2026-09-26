# R Code Review: 02_describe_data.R

**Date:** 2026-09-26
**Reviewer:** r-reviewer agent

## Summary

- **Total issues:** 0
- **Critical:** 0
- **High:** 0
- **Medium:** 0
- **Low:** 0
- **Ready:** Yes.

The script is human-followable from read through descriptive tables, figures,
and write. It uses the prepared fields, keeps source and data-status metadata,
and writes the tables and figures used by the updated article.

## Verification

- `Rscript scripts/02_describe_data.R` completed successfully.
- The national 2025 totals remain 20,346 crashes, 2,354 deaths, and 17,932
  injuries.
- The provincial-rate table contains 24 readable province names, including
  `Cañar`, `Bolívar`, `Los Ríos`, and `Galápagos`.
- The figure-only cause-label corrections remain limited to the figure; the
  tables preserve the official INEC wording.
- All five PNG figures and five PDF figures were regenerated.
- `lintr::lint_dir("scripts")` returned zero findings.

## Findings

No current findings. The previous medium issue about corrupted province names
is resolved upstream in `01_prepare_data.R`; the current output table contains
the corrected names and the plotting script no longer needs a province-name
workaround.
