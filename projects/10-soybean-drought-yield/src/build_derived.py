#!/usr/bin/env python3
"""Provenance record: how data/derived/*.csv were cut from the author's long-format files.

The four source files (MAG departmental statistics, SPEI, ERA5-Land and MODIS
aggregates) are long-format CSVs built by the author's climate-data pipeline,
which is not part of this release. This script keeps, byte for byte and in the
original order, the header and the rows the analysis scripts read
(department level and the listed variables), with one exception: in the last
field, archivo_origen, local acquisition paths of the author's tree are
replaced by public identifiers (PUBLIC_ORIGIN; MAG keeps workbook, sheet and
cell). No other byte changes. It is not needed to reproduce the results:
run_all.sh starts from data/derived/.

MAG source: agro_mag_departamental.csv was parsed by that pipeline from the
MAG workbooks '1 - SERIEHISTORICA_16_principales.xlsx' (SHA-256 003f432d...bc17)
and 'SERIE_HISTORICA_CULTIVOSTEMPORALES.xlsx' (SHA-256 f00d185b...c8c5), plus a
sesame workbook not used here; one row per crop, variable, department and
season, publisher marks translated with each sheet's footnotes, conflicting
overlapping cells kept and flagged. Full hashes and details: DATA_SOURCES.md
at the repository root, entry 1. The workbooks are not distributed.

Usage: python3 build_derived.py <dir with the four source CSVs> <output dir>
It refuses to write unless each source file has the SHA-256 recorded for the
reference runs (for ERA5-Land, after dropping the two variables added later).
"""
import csv
import hashlib
import io
import re
import sys
from pathlib import Path

SOURCES = {
    # output name: (source file, variables kept, SHA-256 of the source as used in the reference runs)
    'mag_soy_department.csv': ('agro_mag_departamental.csv', {'soja_rendimiento', 'soja_superficie'},
                               'd17008cddd0fbac6788b04e47d210599721c084a7c8a6b4f0e4f998ccaa890fa'),
    'spei3_department.csv': ('clima_spei.csv', {'spei_3'},
                             '79781ce207ce8010bd84665f0c5f6e8afd004c310acc6e527861b0d084ada75c'),
    'era5land_department.csv': ('clima_era5land.csv', {'dias_tmax_ge_35C', 'humedad_suelo_7_28cm', 'humedad_suelo_28_100cm'},
                                '488f610f4ae7f1722ba79f25b991d6f45f154b7ba4a9b0cd3a6641a456b1888a'),
    'modis_ndvi_department.csv': ('clima_modis_vegetacion.csv', {'modis_ndvi'},
                                  '2bf53d541ef10d2cfff442fb75e57be9fdb142b2f2aa375658ab4d8e2158d60e'),
}
# Variables appended to the ERA5-Land file on 2026-10-05, after the reference runs.
ERA5_ADDED = {'dias_tmax_ge_30C', 'noches_tropicales_tmin_gt_20C'}
# archivo_origen (last field): local acquisition paths of the author's tree,
# all starting with 'input/', become public identifiers. MAG keeps the workbook
# file name, sheet and cell; ERA5-Land and MODIS get the dataset identifiers.
PUBLIC_ORIGIN = [
    (re.compile(rb',"input/[^"]*/([^/"]+\.xlsx#[^"]+)"(\r?\n)$'), rb',"\1"\2'),
    (re.compile(rb',"input/[^"]*/era5land"(\r?\n)$'),
     rb',"Copernicus C3S CDS ERA5-Land (reanalysis-era5-land; reanalysis-era5-land-monthly-means), '
     rb'department aggregate by the author"\1'),
    (re.compile(rb',"input/[^"]*/modis"(\r?\n)$'),
     rb',"NASA LP DAAC MOD13A3.061 (doi:10.5067/MODIS/MOD13A3.061) via AppEEARS, '
     rb'department aggregate by the author"\1'),
]


def public_origin(line):
    if b',"input/' not in line:
        return line
    for pattern, repl in PUBLIC_ORIGIN:
        out, n = pattern.subn(repl, line)
        if n == 1 and b',"input/' not in out:
            return out
    raise SystemExit(f'unmapped archivo_origen: {line[-160:]!r}')


def field_values(line):
    return next(csv.reader(io.StringIO(line.decode('utf-8'))))


def main(src_dir, out_dir):
    src_dir, out_dir = Path(src_dir), Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    for out_name, (src_name, keep, expected) in SOURCES.items():
        lines = (src_dir / src_name).read_bytes().splitlines(keepends=True)
        header = field_values(lines[0])
        i_var, i_geo = header.index('variable'), header.index('nivel_geo')
        body = [(l, field_values(l)) for l in lines[1:]]
        if src_name == 'clima_era5land.csv':
            body = [(l, f) for l, f in body if f[i_var] not in ERA5_ADDED]
        got = hashlib.sha256(lines[0] + b''.join(l for l, _ in body)).hexdigest()
        if got != expected:
            raise SystemExit(f'{src_name}: SHA-256 {got} differs from the reference {expected}')
        kept = [l for l, f in body if f[i_geo] == 'departamento' and f[i_var] in keep]
        data = lines[0] + b''.join(public_origin(l) for l in kept)
        (out_dir / out_name).write_bytes(data)
        print(out_name, len(kept), hashlib.sha256(data).hexdigest(), sep=',')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    main(sys.argv[1], sys.argv[2])
