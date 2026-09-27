"""Apply the article house style to the generated Word document."""

from __future__ import annotations

import argparse
from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Inches, Pt, RGBColor
from docx.oxml.ns import qn


FONT = "Arial"
BLACK = RGBColor(0, 0, 0)
GRAY = RGBColor(89, 89, 89)


def set_font(font, *, size: float, bold: bool | None = None,
             italic: bool | None = None, color=BLACK) -> None:
    font.name = FONT
    font.size = Pt(size)
    if bold is not None:
        font.bold = bold
    if italic is not None:
        font.italic = italic
    font.color.rgb = color


def set_style_font(style, *, size: float, bold: bool = False,
                   italic: bool = False, color=BLACK) -> None:
    set_font(
        style.font,
        size=size,
        bold=bold,
        italic=italic,
        color=color,
    )
    style._element.get_or_add_rPr().get_or_add_rFonts().set(qn("w:ascii"), FONT)
    style._element.get_or_add_rPr().get_or_add_rFonts().set(qn("w:hAnsi"), FONT)


def set_paragraph_spacing(paragraph, *, before=0, after=6, line=1.15) -> None:
    fmt = paragraph.paragraph_format
    fmt.space_before = Pt(before)
    fmt.space_after = Pt(after)
    fmt.line_spacing = line


def format_document(input_path: Path, output_path: Path) -> None:
    document = Document(input_path)
    section = document.sections[0]
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(0.8)
    section.bottom_margin = Inches(0.75)
    section.left_margin = Inches(0.85)
    section.right_margin = Inches(0.85)

    styles = document.styles
    set_style_font(styles["Normal"], size=10.5)
    set_style_font(styles["Body Text"], size=10.5)
    set_style_font(styles["First Paragraph"], size=10.5)
    set_style_font(styles["Title"], size=21, bold=True)
    set_style_font(styles["Heading 1"], size=16, bold=True)
    set_style_font(styles["Heading 2"], size=14, bold=True)
    set_style_font(styles["Heading 3"], size=11.5, bold=True)

    for name, before, after in (
        ("Title", 0, 12),
        ("Heading 1", 18, 7),
        ("Heading 2", 16, 6),
        ("Heading 3", 12, 4),
    ):
        style = styles[name]
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.keep_with_next = True

    title_paragraph = next(
        (paragraph for paragraph in document.paragraphs if paragraph.text.strip()),
        None,
    )
    if title_paragraph is not None:
        title_paragraph.style = styles["Title"]
        title_paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT

    document.core_properties.title = title_paragraph.text if title_paragraph else ""
    document.core_properties.author = "Carolina Espinosa Espinoza; El Quantificador"

    for paragraph in document.paragraphs:
        text = paragraph.text.strip()
        has_image = bool(paragraph._p.xpath(".//w:drawing"))

        if has_image:
            paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
            set_paragraph_spacing(paragraph, before=4, after=6, line=1.0)
            paragraph.paragraph_format.keep_together = True
            continue

        if not text:
            continue

        if text.startswith("Gráfico "):
            paragraph.style = styles["Body Text"]
            paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
            set_paragraph_spacing(paragraph, before=4, after=3, line=1.05)
            paragraph.paragraph_format.keep_with_next = True
            for run in paragraph.runs:
                set_font(run.font, size=9.5, italic=True, color=BLACK)
        elif text.startswith("Fuente:"):
            paragraph.style = styles["Body Text"]
            set_paragraph_spacing(paragraph, before=2, after=9, line=1.05)
            for run in paragraph.runs:
                set_font(run.font, size=9, italic=True, color=GRAY)
        else:
            for run in paragraph.runs:
                set_font(
                    run.font,
                    size=10.5,
                    bold=run.bold,
                    italic=run.italic,
                    color=BLACK,
                )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    document.save(output_path)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    format_document(args.input, args.output)


if __name__ == "__main__":
    main()
