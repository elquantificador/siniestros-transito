# ============================================================
# Style the project's R scripts
# Author: Daniel Sanchez
# Purpose: Apply the pinned styler configuration to every R script in the
#   repository, then report lintr findings against .lintr. Run from the
#   repository root before treating a script as complete.
# Inputs:  MASTER.R and the scripts in scripts/
# Outputs: The same files, reformatted in place; lintr results on screen
# ============================================================

# 0. Setup ----

library(lintr)
library(styler)

style_scope <- "tokens"
style_indent <- 2L

# 1. Style scripts ----

# scope = "tokens" leaves intentional line breaks and comments alone.
style_file("MASTER.R", scope = style_scope, indent_by = style_indent)
style_dir("scripts", scope = style_scope, indent_by = style_indent)

# 2. Lint scripts ----

lint("MASTER.R")
lint_dir("scripts")
