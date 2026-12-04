#!/usr/bin/env python3
"""Check data/derived/ against data/MANIFEST.csv. Usage: python3 check_manifest.py <project dir>

For each of the four expected input files: one manifest row, the SHA-256 and the
number of CSV records match, and every record satisfies the local filter of the
manifest (nivel_geo and variable). The source hashes (source_sha256) refer to the
author's long-format files, which are not distributed, so they are not checked here.
"""
import csv
import hashlib
import sys
from pathlib import Path

FILTERS = {
    'mag_soy_department.csv': {'soja_rendimiento', 'soja_superficie'},
    'spei3_department.csv': {'spei_3'},
    'era5land_department.csv': {'dias_tmax_ge_35C', 'humedad_suelo_7_28cm', 'humedad_suelo_28_100cm'},
    'modis_ndvi_department.csv': {'modis_ndvi'},
}

root = Path(sys.argv[1])
manifest = list(csv.DictReader((root / 'data/MANIFEST.csv').open()))
names = [r['file'] for r in manifest]
bad = 0
if sorted(names) != sorted(FILTERS) or len(set(names)) != len(names):
    print('BAD manifest: expected one row for each of', sorted(FILTERS), 'got', names)
    bad += 1
for r in manifest:
    p = root / 'data/derived' / r['file']
    if r['file'] not in FILTERS or not p.is_file():
        print('BAD', r['file'], 'unexpected or missing')
        bad += 1
        continue
    data = p.read_bytes()
    recs = list(csv.DictReader(data.decode('utf-8').splitlines()))
    off = [x for x in recs if x['nivel_geo'] != 'departamento' or x['variable'] not in FILTERS[r['file']]]
    ok = (hashlib.sha256(data).hexdigest() == r['sha256'] and len(recs) == int(r['rows']) > 0 and not off)
    bad += not ok
    print('OK ' if ok else 'BAD', r['file'], len(recs), f'outside filter: {len(off)}')
if bad:
    raise SystemExit(f'{bad} problem(s) with data/derived/ and data/MANIFEST.csv')
