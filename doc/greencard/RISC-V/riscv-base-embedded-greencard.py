#!/usr/bin/env python3
"""Build a one-page A4 portrait RISC-V GreenCard from repository Markdown tables.

Run `python3 riscv-base-embedded-greencard.py` to generate the LaTeX file in
output/tex/ and its PDF in output/pdf/. Use `--output-dir DIR` to change
the output root. The script uses the Python standard library
and requires pdfLaTeX on PATH with the LaTeX packages declared in the preamble.
The generated TeX file is self-contained and can be recompiled independently.
"""

import argparse
from dataclasses import dataclass, replace
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
STEM = "riscv-base-embedded-greencard"
INSTRUCTION_SOURCE = Path("formats/base/rv-e/type.md")
CSR_SOURCES = {
    level: Path(f"registers/rv-{level}/rv-x/csr-description.md")
    for level in ("user", "supervisor", "hypervisor", "machine")
}
INSTRUCTION_COLUMNS = ("Extension", "Name", "Variable-Fields", "Encoding",
                       "Match", "Mask", "Type")
CSR_COLUMNS = ("Number", "Privilege", "Name", "Description")
PIPE = re.compile(r"(?<!\\)\|")

LATEX_ESCAPES = str.maketrans({
    "\\": r"\textbackslash{}", "&": r"\&", "%": r"\%", "$": r"\$",
    "#": r"\#", "_": r"\_", "{": r"\{", "}": r"\}", "~": r"\textasciitilde{}",
    "^": r"\textasciicircum{}", "<": r"\textless{}", ">": r"\textgreater{}",
})


@dataclass(frozen=True)
class Table:
    """A Markdown table and its following subtitle."""

    subtitle: str
    rows: tuple[tuple[str, ...], ...]


def markdown_cells(line: str) -> tuple[str, ...]:
    """Read a pipe-table row, preserving pipes escaped inside a cell."""
    return tuple(cell.strip().replace(r"\|", "|")
                 for cell in PIPE.split(line.strip())[1:-1])


def unwrap(value: str, marker: str) -> str:
    """Remove paired Markdown wrappers while preserving literal cell content."""
    if value.startswith(marker) and value.endswith(marker):
        return value[len(marker):-len(marker)]
    return value


def read_tables(path: Path, expected_columns: tuple[str, ...]) -> list[Table]:
    """Load all tables in source order and validate headers and row widths."""
    lines = path.read_text(encoding="utf-8").splitlines()
    tables = []
    index = 0
    while index < len(lines):
        if not lines[index].lstrip().startswith("|"):
            index += 1
            continue

        start = index + 1
        header = tuple(unwrap(cell, "**") for cell in markdown_cells(lines[index]))
        if header != expected_columns:
            raise ValueError(f"{path}:{start}: unexpected table header {header!r}")
        index += 1
        separator = markdown_cells(lines[index]) if index < len(lines) else ()
        if len(separator) != len(header) or any(
            not re.fullmatch(r":?-+:?", cell) for cell in separator
        ):
            raise ValueError(f"{path}:{start + 1}: invalid Markdown table separator")
        index += 1

        rows = []
        while index < len(lines) and lines[index].lstrip().startswith("|"):
            cells = markdown_cells(lines[index])
            if len(cells) != len(header):
                raise ValueError(f"{path}:{index + 1}: expected {len(header)} cells")
            rows.append(tuple(unwrap(cell, "`") for cell in cells))
            index += 1

        while index < len(lines) and not lines[index].strip():
            index += 1
        if not rows or index == len(lines) or not lines[index].lstrip().startswith(":"):
            raise ValueError(f"{path}:{start}: expected rows and a table subtitle")
        subtitle = lines[index].strip()[1:].strip()
        tables.append(Table(subtitle, tuple(rows)))
        index += 1

    if not tables:
        raise ValueError(f"{path}: no tables found")
    return tables


def split_columns(tables: list[Table]) -> tuple[list[Table], list[Table]]:
    """Balance the two CSR columns by their rows and group headings."""
    total_rows = sum(len(table.rows) for table in tables)
    if total_rows < 2:
        return tables, []
    total_weight = total_rows + len(tables)
    positions = []
    left_weight = 0
    for table_index, table in enumerate(tables):
        left_weight += 1
        for count in range(1, len(table.rows) + 1):
            left_weight += 1
            at_boundary = count == len(table.rows)
            if left_weight < total_weight:
                right = total_weight - left_weight + int(not at_boundary)
                positions.append((max(left_weight, right), not at_boundary, table_index, count))

    _, continued, table_index, count = min(positions)
    table = tables[table_index]
    left = tables[:table_index] + [replace(table, rows=table.rows[:count])]
    right = tables[table_index + 1:]
    if continued:
        right = [Table(f"{table.subtitle} (continued)", table.rows[count:])] + right
    return left, right


def latex_table(tables: list[Table], *, csr: bool) -> str:
    """Render a table grid with a heading for each source table."""
    column_labels = ("Number", "Priv.", "Name", "Description") if csr else INSTRUCTION_COLUMNS
    widths = "@{}lllY@{}" if csr else "@{}llYllll@{}"
    flex_column = 3 if csr else 2
    lines = [
        rf"\begin{{tabularx}}{{\linewidth}}{{{widths}}}",
        r"\rowcolor{Frame}" + " & ".join(
            rf"\textcolor{{white}}{{\textbf{{{label}}}}}" for label in column_labels
        ) + r" \\",
    ]
    for table in tables:
        caption = table.subtitle.translate(LATEX_ESCAPES)
        lines.append(
            rf"\rowcolor{{GroupTint}}\multicolumn{{{len(column_labels)}}}"
            rf"{{@{{}}l@{{}}}}{{\strut\textbf{{{caption}}}}} \\"
        )
        for row in table.rows:
            cells = [value.translate(LATEX_ESCAPES) for value in row]
            if not csr:
                # Keep each wildcard as one copyable bit position in the PDF.
                cells[3] = cells[3].replace("-", "-{}")
            code_columns = len(cells) - 1 if csr else len(cells)
            formatted = [rf"\texttt{{{value}}}" if i < code_columns else value
                         for i, value in enumerate(cells)]
            formatted[flex_column] = rf"\fitcell{{{formatted[flex_column]}}}"
            lines.append(" & ".join(formatted) + r" \\")
    lines.append(r"\end{tabularx}")
    return "\n".join(lines)


def framed_source(title: str, tables: list[Table], *, csr: bool = True) -> str:
    """Place all tables of one input file within a single rectangular frame."""
    if csr:
        left, right = split_columns(tables)
        if right:
            contents = rf"""\begin{{minipage}}[t]{{0.492\linewidth}}
\vspace{{0pt}}
{latex_table(left, csr=True)}
\end{{minipage}}\hfill
\begin{{minipage}}[t]{{0.492\linewidth}}
\vspace{{0pt}}
{latex_table(right, csr=True)}
\end{{minipage}}"""
        else:
            contents = latex_table(left, csr=True)
    else:
        contents = latex_table(tables, csr=False)
    font = r"\csrfont" if csr else r"\instructionfont"
    return rf"""\begin{{sourceframe}}{{{title}}}
{font}
{contents}
\end{{sourceframe}}"""


def source_columns(
    left: str, right: str, *, widths: tuple[str, str] = ("0.490", "0.502")
) -> str:
    """Place frames side by side within the page."""
    left_width, right_width = widths
    return rf"""\begin{{minipage}}[t]{{{left_width}\linewidth}}
\vspace{{0pt}}
{left}
\end{{minipage}}\hfill
\begin{{minipage}}[t]{{{right_width}\linewidth}}
\vspace{{0pt}}
{right}
\end{{minipage}}"""


def card_page(title: str, contents: str) -> str:
    """Fit one page of frames under the card title."""
    return rf"""\sbox{{\pagetitle}}{{%
  \begin{{minipage}}{{\textwidth}}
  {{\fontsize{{15pt}}{{16pt}}\selectfont\bfseries {title}}}
  \par\vspace{{3pt}}
  \end{{minipage}}}}
\setlength{{\availableheight}}{{\dimexpr\textheight-\ht\pagetitle-\dp\pagetitle-2pt\relax}}
\noindent\usebox{{\pagetitle}}\par\nointerlineskip
\noindent\adjustbox{{max totalsize={{\textwidth}}{{\availableheight}},center}}{{%
  \begin{{minipage}}[t]{{\textwidth}}
  \vspace{{0pt}}
{contents}
  \end{{minipage}}%
}}
"""


def make_latex(instruction_source: Path, extension: str, stem: str, *, extended: bool) -> str:
    """Assemble the instruction and CSR frames for the selected card."""
    instructions = framed_source(f"{extension} instruction formats", read_tables(
        ROOT / instruction_source, INSTRUCTION_COLUMNS
    ), csr=False)
    csrs = {
        level: framed_source(f"{level.title()} CSRs", read_tables(ROOT / path, CSR_COLUMNS))
        for level, path in CSR_SOURCES.items()
    }
    gap = "\n\\par\\vspace{3pt}\n"
    if extended:
        title = "RISC-V Base Embedded GreenCard"
        other_csrs = source_columns(
            csrs["user"],
            gap.join((csrs["supervisor"], csrs["hypervisor"])),
            widths=("0.453", "0.539"),
        )
        pages = [
            card_page(title, gap.join((instructions, other_csrs))),
            card_page(title, csrs["machine"]),
        ]
        fonts = r"""\renewcommand{\instructionfont}{\fontsize{7pt}{7.2pt}\selectfont}
\renewcommand{\csrfont}{\fontsize{5.5pt}{5.65pt}\selectfont}
"""
    else:
        left = gap.join((instructions, csrs["user"], csrs["supervisor"]))
        right = gap.join((csrs["machine"], csrs["hypervisor"]))
        pages = [card_page("RISC-V Base Embedded GreenCard", source_columns(left, right))]
        fonts = ""
    return f"% Generated by {stem}.py from the repository Markdown tables.\n" + r"""
\documentclass[a4paper,10pt]{article}
\usepackage[portrait,margin=5mm]{geometry}
\usepackage[T1]{fontenc}
\usepackage{lmodern}
\usepackage[table]{xcolor}
\usepackage{tabularx}
\usepackage{adjustbox}

\definecolor{Ink}{HTML}{182923}
\definecolor{Frame}{HTML}{427A68}
\definecolor{GroupTint}{HTML}{F2F6F3}

\pagestyle{empty}
\renewcommand{\familydefault}{\sfdefault}
\setlength{\parindent}{0pt}
\setlength{\parskip}{0pt}
\setlength{\fboxsep}{2.5pt}
\setlength{\fboxrule}{0.45pt}
\setlength{\tabcolsep}{0.9pt}
\setlength{\emergencystretch}{1em}
\renewcommand{\arraystretch}{1}
\newcolumntype{Y}{>{\raggedright\arraybackslash}X}
\newcommand{\fitcell}[1]{\adjustbox{max width=\linewidth}{#1}}
\newcommand{\instructionfont}{\fontsize{4.5pt}{4.75pt}\selectfont}
\newcommand{\csrfont}{\fontsize{3.85pt}{4.15pt}\selectfont}
\newsavebox{\sourcebox}
\newenvironment{sourceframe}[1]{%
  \par\noindent\begin{lrbox}{\sourcebox}%
  \begin{minipage}{\dimexpr\linewidth-2\fboxsep-2\fboxrule\relax}%
  {\color{Frame}\fontsize{6.8pt}{7.5pt}\selectfont\bfseries #1\par}%
  \vspace{1pt}\noindent\ignorespaces
}{%
  \end{minipage}\end{lrbox}%
  \fcolorbox{Frame}{GroupTint}{\usebox{\sourcebox}}\par
}

\newsavebox{\pagetitle}
\newlength{\availableheight}
\begin{document}
\color{Ink}
""" + fonts + "\\newpage\n".join(pages) + "\\end{document}\n"


def compile_greencard(latex: str, output_dir: Path, stem: str, *, expected_pages: int) -> tuple[Path, Path]:
    """Compile in a temporary directory and publish only the TeX and PDF."""
    engine = shutil.which("pdflatex")
    if not engine:
        raise ValueError("pdfLaTeX was not found on PATH. Install a LaTeX distribution.")
    with TemporaryDirectory(prefix="riscv-base-embedded-greencard-") as workspace:
        build_dir = Path(workspace)
        tex = build_dir / f"{stem}.tex"
        pdf = build_dir / f"{stem}.pdf"
        tex.write_text(latex, encoding="utf-8")
        result = subprocess.run(
            [engine, "-interaction=nonstopmode", "-halt-on-error", "-no-shell-escape",
             "-file-line-error", tex.name],
            cwd=build_dir, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, errors="replace", check=False,
        )
        if result.returncode or not pdf.is_file():
            details = "\n".join(result.stdout.splitlines()[-20:])
            raise ValueError(f"pdfLaTeX failed:\n{details}")
        if not re.search(rf"Output written on .+ \({expected_pages} pages?,", result.stdout):
            raise ValueError(f"pdfLaTeX did not produce the expected page count ({expected_pages}).")

        destinations = (output_dir / "tex" / tex.name, output_dir / "pdf" / pdf.name)
        for destination in destinations:
            destination.parent.mkdir(parents=True, exist_ok=True)
        for generated, destination in zip((tex, pdf), destinations):
            shutil.copyfile(generated, destination)
        return destinations


def main(*, stem: str = STEM, instruction_source: Path = INSTRUCTION_SOURCE,
         extension: str = "RV-E", extended: bool = False) -> None:
    """Parse command-line options and report generation errors."""
    parser = argparse.ArgumentParser(description=f"Build an A4 portrait RISC-V GreenCard for {extension}.")
    parser.add_argument("--output-dir", type=Path, default=ROOT / "output",
                        help="output root containing the tex and pdf subdirectories (default: output)")
    options = parser.parse_args()
    try:
        latex = make_latex(instruction_source, extension, stem, extended=extended)
        destinations = compile_greencard(latex, options.output_dir, stem, expected_pages=2 if extended else 1)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Could not generate the GreenCard: {error}\n")
    for destination in destinations:
        print(destination.resolve())


if __name__ == "__main__":
    main()
