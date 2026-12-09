#!/usr/bin/env python3
"""Measure ISA performance for the OpenRISC tensor tests."""
import runpy
import sys
from pathlib import Path


if __name__ == "__main__":
    try:
        implementation = Path(__file__).with_name("performance-or1k-extension-tests.py")
        sys.exit(runpy.run_path(str(implementation))["main"]("tensor"))
    except OSError as error:
        print(f"performance-or1k-tensor-tests: {error}", file=sys.stderr)
        sys.exit(2)
