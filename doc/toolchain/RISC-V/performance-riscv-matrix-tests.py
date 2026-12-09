#!/usr/bin/env python3
"""Measure ISA performance for the RISC-V matrix tests."""
import runpy
from pathlib import Path


if __name__ == '__main__':
    implementation = Path(__file__).with_name('performance-riscv-extension-tests.py')
    raise SystemExit(runpy.run_path(str(implementation))['main']('matrix'))
