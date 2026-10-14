# Build a standalone companion chart for the traffic-crashes article.
# Run from the repository root after scripts/02_describe_data.R:
#   Rscript scripts/04_companion_chart.R

library(ggplot2)
library(readr)
library(dplyr)
library(scales)
library(ragg)

input_file <- "output/tables/totales_nacionales_2016_2025.csv"
output_dir <- "output/figures"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

totals <- read_csv(input_file, show_col_types = FALSE)

baseline <- totals |> filter(year == 2016)
latest <- totals |> filter(year == 2025)

if (nrow(baseline) != 1L || nrow(latest) != 1L) {
  stop("The national totals table must contain one row for 2016 and one for 2025.", call. = FALSE)
}

indicadores <- tibble::tibble(
  indicador = c("Siniestros registrados", "Fallecidos", "Lesionados"),
  total_2016 = c(baseline$siniestros, baseline$fallecidos, baseline$lesionados),
  total_2025 = c(latest$siniestros, latest$fallecidos, latest$lesionados)
) |>
  dplyr::mutate(
    cambio_pct = (total_2025 / total_2016 - 1) * 100,
    indicador = factor(indicador, levels = rev(indicador)),
    etiqueta = scales::label_percent(accuracy = 0.1, scale = 1, suffix = "%", big.mark = ".", decimal.mark = ",")(cambio_pct),
    color = dplyr::if_else(indicador == "Fallecidos", "Fallecidos", "Otros indicadores")
  )

figura <- ggplot(indicadores, aes(x = cambio_pct, y = indicador, fill = color)) +
  geom_vline(xintercept = 0, colour = "grey55", linewidth = 0.45) +
  geom_col(width = 0.48, show.legend = FALSE) +
  geom_text(
    aes(
      x = if_else(cambio_pct < 0, cambio_pct - 1, cambio_pct + 1),
      label = etiqueta,
      hjust = if_else(cambio_pct < 0, 1, 0)
    ),
    colour = "grey15",
    size = 4.2,
    fontface = "bold",
    show.legend = FALSE
  ) +
  scale_fill_manual(
    values = c("Otros indicadores" = "#2D6A9F", "Fallecidos" = "#C83C3C")
  ) +
  scale_x_continuous(
    breaks = seq(-40, 30, by = 10),
    labels = scales::label_percent(accuracy = 1, scale = 1, suffix = "%", big.mark = ".", decimal.mark = ","),
    limits = c(-45, 35),
    expand = expansion(mult = c(0, 0))
  ) +
  labs(
    title = "Menos siniestros registrados, m\u00e1s fallecidos",
    subtitle = "Cambio en los totales nacionales entre 2016 y 2025",
    x = "Variaci\u00f3n frente a 2016",
    y = NULL,
    caption = paste(
      "Fuente: INEC, estad\u00edstica de siniestros de tr\u00e1nsito, tabulado provincial 11.",
      "Nota: los datos de 2025 son provisionales. Cada indicador se compara con su propio total de 2016.",
      sep = "\n"
    )
  ) +
  theme_classic(base_size = 13, base_family = "sans") +
  theme(
    axis.text = element_text(colour = "grey20", size = 11),
    axis.title.x = element_text(colour = "grey25", size = 10, margin = margin(t = 8)),
    axis.line.y = element_blank(),
    axis.ticks.y = element_blank(),
    panel.grid.major.x = element_line(colour = "grey90", linewidth = 0.35),
    plot.title = element_text(face = "bold", size = 16, colour = "grey10"),
    plot.subtitle = element_text(size = 11, colour = "grey30", margin = margin(b = 12)),
    plot.caption = element_text(size = 8.5, colour = "grey40", hjust = 0, lineheight = 1.2),
    plot.caption.position = "plot",
    plot.margin = margin(14, 26, 10, 12)
  )

ggsave(
  file.path(output_dir, "siniestros_cambio_2016_2025.png"),
  plot = figura,
  width = 23,
  height = 15,
  units = "cm",
  dpi = 300,
  device = ragg::agg_png
)

ggsave(
  file.path(output_dir, "siniestros_cambio_2016_2025.pdf"),
  plot = figura,
  width = 23,
  height = 15,
  units = "cm",
  device = cairo_pdf
)

ggsave(
  file.path(output_dir, "siniestros_cambio_2016_2025.svg"),
  plot = figura,
  width = 23,
  height = 15,
  units = "cm",
  device = "svg"
)

print(indicadores |> dplyr::select(indicador, total_2016, total_2025, cambio_pct))






