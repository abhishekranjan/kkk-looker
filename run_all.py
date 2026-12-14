#!/usr/bin/env python3
"""Run the derived-table logic tests: the shipped BigQuery SQL is transpiled to DuckDB
and run on mock data (tests/mock_data.py). Usage:  python3 tests/run_all.py
Needs: pip install lkml sqlglot duckdb python-liquid
"""
import pathlib, subprocess, sys
here = pathlib.Path(__file__).resolve().parent
for t in ['test_roster_and_access.py', 'test_batches_trend_targets.py', 'test_enhancements.py', 'test_tiles.py']:
    print(f"\n=== tests/{t}")
    r = subprocess.run([sys.executable, t], cwd=here, capture_output=True, text=True)
    print('\n'.join(r.stdout.strip().splitlines()[-3:]))
    if r.returncode:
        print(r.stderr[-2000:]); sys.exit(f"FAILED: {t}")
print("\nAll logic tests passed.")
