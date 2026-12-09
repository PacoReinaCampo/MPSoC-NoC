#!/usr/bin/env python3
"""Report ISA execution and performance for the RISC-V tensor tests."""
import runpy
from pathlib import Path


if __name__ == '__main__':
    implementation = Path(__file__).with_name('report-riscv-extension-tests.py')
    raise SystemExit(runpy.run_path(str(implementation))['main']('tensor'))
