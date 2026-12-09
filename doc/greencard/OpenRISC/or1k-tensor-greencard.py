#!/usr/bin/env python3
"""Build a two-page A4 portrait OpenRISC Tensor GreenCard.

Run `python3 or1k-tensor-greencard.py` to generate a self-contained LaTeX
file in output/tex/ and a PDF in output/pdf/. Use `--profile` to select the
Markdown card and `--output-dir DIR` to change the output root. Python 3.10+ and
pdfLaTeX with the packages listed in the preamble are required.
"""

import argparse
from dataclasses import dataclass, replace
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
STEM = "or1k-tensor-greencard"
LABEL = "Tensor"
SOURCE_DIR = Path("card/specific")
PROFILES = ('ORYDX32', 'ORYDX64')
DEFAULT_PROFILE = "ORYDX32"
PAGE_COUNT = 2
MNEMONIC_PREFIX = "ly."
PIPE = re.compile(r"(?<!\\)\|")
RULE = re.compile(r":?-{3,}:?")
ENCODING_COLUMNS = ("Opcode", "Instruction", "Mnemonic", "Function", "Class")
GAP = "\n\\par\\vspace{4pt}\n"
LATEX_ESCAPES = str.maketrans({
    "\\": r"\textbackslash{}", "{": r"\{", "}": r"\}", "$": r"\$",
    "&": r"\&", "#": r"\#", "%": r"\%", "_": r"\_",
    "~": r"\textasciitilde{}", "^": r"\textasciicircum{}",
    "<": r"\textless{}", ">": r"\textgreater{}", "|": r"\textbar{}",
})


@dataclass(frozen=True)
class Table:
    title: str
    columns: tuple[str, ...]
    rows: tuple[tuple[str, ...], ...]


def cells(line: str) -> tuple[str, ...]:
    """Read Markdown cells, preserving literal escaped pipes."""
    return tuple(
        value.strip().removeprefix("**").removesuffix("**").strip("`").replace(r"\|", "|")
        for value in PIPE.split(line[1:-1])
    )


def read_tables(path: Path) -> dict[str, list[Table]]:
    """Read the profile's captioned Markdown tables in source order."""
    sections: dict[str, list[Table]] = {}
    section = ""
    lines = [line.strip() for line in path.read_text(encoding="utf-8").splitlines()]
    index = 0
    while index < len(lines):
        line = lines[index]
        index += 1
        if line.startswith("## "):
            section = line[3:]
            sections.setdefault(section, [])
        if not line.startswith("|"):
            continue
        columns = cells(line)
        if index == len(lines) or not lines[index].startswith("|"):
            raise ValueError(f"{path}:{index}: missing table delimiter")
        delimiter = cells(lines[index])
        if len(delimiter) != len(columns) or not all(RULE.fullmatch(cell) for cell in delimiter):
            raise ValueError(f"{path}:{index + 1}: invalid table delimiter")
        index += 1
        rows = []
        while index < len(lines) and lines[index].startswith("|"):
            row = cells(lines[index])
            if len(row) != len(columns):
                raise ValueError(f"{path}:{index + 1}: expected {len(columns)} columns, got {len(row)}")
            rows.append(row)
            index += 1
        while index < len(lines) and not lines[index]:
            index += 1
        caption = lines[index].removeprefix(": ").partition(" - ")[2] if index < len(lines) else ""
        if not section or not rows or not caption or not lines[index].startswith(": "):
            raise ValueError(f"{path}:{index + 1}: expected a captioned table in a section")
        sections[section].append(Table(caption, columns, tuple(rows)))
        index += 1
    return sections


def columns(left: str, right: str) -> str:
    """Place two top-aligned reading columns inside a page or frame."""
    return "\\hfill\n".join(
        rf"""\begin{{minipage}}[t]{{0.495\linewidth}}
\vspace{{0pt}}
{content}
\end{{minipage}}"""
        for content in (left, right)
    )


def grid(table: Table) -> str:
    """Fit instruction and register data within one line per row."""
    headings = table.columns
    fitted_columns = {headings[-1]}
    if headings == ENCODING_COLUMNS:
        spec = "lllYl"
        fitted_columns = {"Function"}
    elif headings[:2] == ("Group", "Register"):
        spec = r"llp{0.23\linewidth}p{0.17\linewidth}p{0.16\linewidth}Y"
        fitted_columns = set(headings[2:])
    elif headings[0] == "Exception" and len(headings) == 5:
        spec = "llYYY"
        fitted_columns = set(headings[2:])
    else:
        spec = "l" * (len(headings) - 1) + "Y"
        if headings[-1] == "Causal Conditions":
            fitted_columns.clear()

    labels = []
    for name in headings:
        label = rf"\textcolor{{white}}{{\textbf{{{name.translate(LATEX_ESCAPES)}}}}}"
        if name in fitted_columns:
            label = rf"\fitcell{{{label}}}"
        labels.append(label)
    lines = [
        rf"\begin{{tabularx}}{{\linewidth}}{{@{{}}{spec}@{{}}}}",
        r"\rowcolor{Frame}" + " & ".join(labels) + r" \\",
    ]
    for row in table.rows:
        values = []
        for heading, value in zip(headings, row):
            value = value.translate(LATEX_ESCAPES)
            if heading == "Instruction":
                value = value.replace("-", "-{}")
            if heading in {"Opcode", "Instruction", "Mnemonic", "Register Name", "Vector Offset"}:
                value = rf"\texttt{{{value}}}"
            if heading in fitted_columns:
                value = rf"\fitcell{{{value}}}"
            values.append(value)
        lines.append(" & ".join(values) + r" \\")
    lines.append(r"\end{tabularx}")
    return "\n".join(lines)


def frame(table: Table, *, split: bool = False, size: str = "tablefont") -> str:
    """Frame one Markdown table, optionally balancing it across two columns."""
    if split:
        midpoint = (len(table.rows) + 1) // 2
        left = replace(table, rows=table.rows[:midpoint])
        right = replace(table, rows=table.rows[midpoint:])
        content = columns(grid(left), grid(right))
    else:
        content = grid(table)
    return rf"""\begin{{sourceframe}}{{{table.title.translate(LATEX_ESCAPES)}}}
\{size}
{content}
\end{{sourceframe}}"""


def frames(tables: list[Table], *, size: str = "tablefont") -> str:
    return GAP.join(frame(table, size=size) for table in tables)


PREAMBLE = r"""
\usepackage[portrait,margin=7mm]{geometry}
\usepackage[T1]{fontenc}
\usepackage{lmodern}
\usepackage[table]{xcolor}
\usepackage{tabularx}
\usepackage{adjustbox}
\input{glyphtounicode}
\pdfgentounicode=1
\pdfcatalog{/ViewerPreferences << /Duplex /DuplexFlipLongEdge >>}
\definecolor{Ink}{HTML}{182923}
\definecolor{Frame}{HTML}{427A68}
\definecolor{GroupTint}{HTML}{F2F6F3}
\pagestyle{empty}
\renewcommand{\familydefault}{\sfdefault}
\setlength{\parindent}{0pt}
\setlength{\parskip}{0pt}
\setlength{\fboxsep}{2.5pt}
\setlength{\fboxrule}{0.45pt}
\setlength{\tabcolsep}{1pt}
\setlength{\emergencystretch}{1em}
\newcolumntype{Y}{>{\raggedright\arraybackslash}X}
% Keep the row baseline and reduce only the width of long cells.
\newsavebox{\cellbox}
\newcommand{\fitcell}[1]{%
  \sbox{\cellbox}{#1}%
  \ifdim\wd\cellbox>\linewidth
    \resizebox{\linewidth}{\height}{\usebox{\cellbox}}%
  \else
    \usebox{\cellbox}%
  \fi
}
\newcommand{\tablefont}{\fontsize{7.2pt}{7.4pt}\selectfont}
\newcommand{\instructionfont}{\fontsize{6.4pt}{7.0pt}\selectfont}
\newcommand{\extensionfont}{\fontsize{6.4pt}{7.8pt}\selectfont}
\newsavebox{\sourcebox}
\newenvironment{sourceframe}[1]{%
  \par\noindent\begin{lrbox}{\sourcebox}%
  \begin{minipage}{\dimexpr\linewidth-2\fboxsep-2\fboxrule\relax}%
  {\color{Frame}\fontsize{7.5pt}{8.5pt}\selectfont\bfseries #1\par}%
  \vspace{1pt}\noindent\ignorespaces
}{%
  \end{minipage}\end{lrbox}%
  \fcolorbox{Frame}{GroupTint}{\usebox{\sourcebox}}\par
}
\newsavebox{\pagetitle}
\newlength{\availableheight}
\begin{document}
\color{Ink}
"""


def sheet(title: str, subtitle: str, content: str) -> str:
    """Fit one side of the GreenCard beneath its title."""
    return rf"""\sbox{{\pagetitle}}{{%
  \begin{{minipage}}{{\textwidth}}
  {{\fontsize{{15pt}}{{16pt}}\selectfont\bfseries {title}}}
  \hfill{{\fontsize{{7pt}}{{8pt}}\selectfont\color{{Frame}}{subtitle}}}
  \par\vspace{{4pt}}
  \end{{minipage}}}}
\setlength{{\availableheight}}{{\dimexpr\textheight-\ht\pagetitle-\dp\pagetitle-2pt\relax}}
\noindent\usebox{{\pagetitle}}\par\nointerlineskip
\noindent\adjustbox{{max totalsize={{\textwidth}}{{\availableheight}},center}}{{%
  \begin{{minipage}}[t]{{\textwidth}}
  \vspace{{0pt}}
{content}
  \end{{minipage}}%
}}
"""


def make_latex(profile: str) -> str:
    """Assemble the source tables in reference-card reading order."""
    source = ROOT / SOURCE_DIR / profile / "greencard.md"
    tables = read_tables(source)
    classes, *_, extension = tables["INSTRUCTIONS"]
    groups, spr, gpr, *extension_registers = tables["REGISTERS"]
    if extension.columns != ENCODING_COLUMNS or any(
        not row[2].startswith(MNEMONIC_PREFIX) for row in extension.rows
    ):
        raise ValueError(f"{source}: unexpected instructions in {profile} extension table")

    exception_classes, conditions, saved_state, signals = tables["EXCEPTIONS"]
    *data_formats, extension_format = tables["FORMATS"]
    reference = frames(tables["ARCHITECTURE"] + data_formats)
    pages = [
        (f"{LABEL} instruction formats and registers", GAP.join((
            frame(extension, split=True, size="extensionfont"),
            frames(extension_registers),
            columns(reference, frames([classes, extension_format, gpr])),
        ))),
        ("Special-purpose registers and exceptions", GAP.join((
            frame(spr, split=True, size="instructionfont"),
            columns(frame(groups), frames([exception_classes, signals])),
            frame(conditions),
            frame(saved_state),
        ))),
    ]

    preamble = (
        f"% Generated by {STEM}.py from {source.relative_to(ROOT).as_posix()}.\n"
        r"\documentclass[a4paper,twoside,10pt]{article}" + PREAMBLE
    )
    title = f"OpenRISC {LABEL} GreenCard"
    sides = []
    for number, (topic, content) in enumerate(pages, 1):
        subtitle = f"{profile} / {topic}"
        subtitle += f" / {number} of {PAGE_COUNT}"
        sides.append(sheet(title, subtitle, content))
    return preamble + "\\newpage\n".join(sides) + "\\end{document}\n"


def compile_card(latex: str, output_dir: Path) -> tuple[Path, Path]:
    """Compile in isolation and publish only the validated TeX and PDF."""
    engine = shutil.which("pdflatex")
    if engine is None:
        raise ValueError("pdfLaTeX was not found on PATH. Install a LaTeX distribution.")
    with TemporaryDirectory(prefix=f"{STEM}-") as workspace:
        build = Path(workspace)
        tex = build / f"{STEM}.tex"
        pdf = build / f"{STEM}.pdf"
        tex.write_text(latex, encoding="utf-8")
        result = subprocess.run(
            [engine, "-interaction=nonstopmode", "-halt-on-error", "-no-shell-escape",
             "-file-line-error", tex.name],
            cwd=build, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, errors="replace", check=False,
        )
        if result.returncode or not pdf.is_file():
            details = "\n".join(result.stdout.splitlines()[-20:])
            raise ValueError(f"pdfLaTeX failed:\n{details}")
        if not re.search(rf"Output written on .+ \({PAGE_COUNT} pages?,", result.stdout):
            raise ValueError(f"The GreenCard must fit on {PAGE_COUNT} page(s).")
        destinations = (output_dir / "tex" / tex.name, output_dir / "pdf" / pdf.name)
        for destination in destinations:
            destination.parent.mkdir(parents=True, exist_ok=True)
        for generated, destination in zip((tex, pdf), destinations):
            shutil.copyfile(generated, destination)
        return destinations


def main() -> None:
    """Parse command-line options and report generation errors."""
    parser = argparse.ArgumentParser(description=f"Build an A4 portrait OpenRISC {LABEL} GreenCard.")
    parser.add_argument("--profile", choices=PROFILES, default=DEFAULT_PROFILE,
                        help="source profile (default: %(default)s)")
    parser.add_argument("--output-dir", type=Path, default=ROOT / "output",
                        help="output root containing the tex and pdf subdirectories (default: output)")
    args = parser.parse_args()
    try:
        destinations = compile_card(make_latex(args.profile), args.output_dir)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"Could not generate the GreenCard: {error}\n")
    for destination in destinations:
        print(destination.resolve())


if __name__ == "__main__":
    main()
