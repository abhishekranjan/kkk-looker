#!/usr/bin/env python3
"""Regenerate the generated LookML (page_ui, cards, dashboards) and the dataset design,
then run the static checks. Usage:  python3 scripts/build_all.py
Needs: pip install lkml sqlglot pyyaml python-liquid
"""
import pathlib, subprocess, sys
here = pathlib.Path(__file__).resolve().parent
steps = [here / 'generator' / 'gen_page_ui.py', here / 'generator' / 'gen_cards.py',
         here / 'generator' / 'gen_dashboards.py', here / 'generator' / 'gen_dataset.py',
         here / 'validate_lookml.py', here / 'check_liquid.py', here / 'check_sql.py']
for s in steps:
    print(f"\n=== {s.relative_to(here.parent)}")
    r = subprocess.run([sys.executable, str(s)], cwd=s.parent)
    if r.returncode:
        sys.exit(f"FAILED: {s.name}")
print("\nAll generation steps and checks passed.")
