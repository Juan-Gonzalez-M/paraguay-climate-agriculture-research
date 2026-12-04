#!/usr/bin/env python3
"""Compare a fresh run with stored results, CSV by CSV.

Usage: python3 check_parity.py [--release] <run dir> <reference dir> [report.json]
Both directories hold v3/ and v4/ (v4/reproduccion_v3/ too). Rule, fixed before
running: the same set of CSV files; the same header and number of rows; exact
equality of every non-numeric cell; numeric cells with |a - b| <= 1e-10, or
relative difference <= 1e-10 where the reference is not zero. Non-finite values
must match exactly. PNG and log files are not compared (they are regenerated).
Before any comparison, both directories must exist and differ, and each must hold
exactly the 18 expected CSV files, each with a header and at least one data row.
Supplementary outputs (2026-11-29): the five CSV files of sensibilidad/
(code/sensibilidad_campania.R) are compared with the same rule when both
directories hold all five; when only one side holds them (the original runs
predate them) they are listed as unpaired and do not count; a side holding only
some of the five fails. A second supplementary group (2026-11-29, MAG common-factor
transitions): sensibilidad/mag_asignacion.csv (code/diagnostico_asignacion_mag.R)
and sensibilidad/asignacion_mag_reestimacion.csv (code/sensibilidad_asignacion_mag.R),
under the same all-or-none rule, applied group by group; after the re-audit the
group also holds sensibilidad/asignacion_mag_variantes.csv and
sensibilidad/mag_diferencias.csv (same script). A third group (session 10, 2026-11-29,
same script): sensibilidad/asignacion_mag_origen.csv (origin-season filter) and
sensibilidad/mag_diferencias_exclusion.csv (differences without the marked pairs),
kept separate so that runs holding the earlier four MAG files still pair. Any other CSV is extra.
The all-or-none tolerance exists only for comparisons with the historical runs.
With --release (a fresh run against the release reference results/), every
supplementary group, the MAG group included, must be present on both sides; a
group missing on either side fails.
"""
import csv
import hashlib
import json
import math
import sys
from pathlib import Path

TOL = 1e-10
EXPECTED = sorted(
    [f'v3/{n}.csv' for n in ('coeficientes', 'contabilidad', 'decision', 'muestra', 'panel_estimacion',
                             'perdida_implicita_por_campania', 'validacion_dejar_campania_fuera')]
    + [f'v4/reproduccion_v3/{n}.csv' for n in ('coeficientes', 'contabilidad', 'decision', 'muestra', 'panel_estimacion',
                                              'perdida_implicita_por_campania', 'validacion_dejar_campania_fuera')]
    + [f'v4/{n}.csv' for n in ('comparacion_base', 'predicciones_expansivas', 'reproduccion', 'validacion_expansiva')])
SUPPLEMENTARY_GROUPS = [
    sorted(f'sensibilidad/{n}.csv' for n in ('efectos_fijos_campania', 'eliminacion_campania', 'robustez_v1',
                                             'v4_contribucion_por_campania', 'v4_resumen_objetivos')),
    sorted(f'sensibilidad/{n}.csv' for n in ('mag_asignacion', 'asignacion_mag_reestimacion', 'asignacion_mag_variantes',
                                             'mag_diferencias')),
    sorted(f'sensibilidad/{n}.csv' for n in ('asignacion_mag_origen', 'mag_diferencias_exclusion'))]
SUPPLEMENTARY = sorted(f for g in SUPPLEMENTARY_GROUPS for f in g)


def num(s):
    try:
        return float(s)
    except ValueError:
        return None


def compare(a, b):
    ra, rb = list(csv.reader(a.open())), list(csv.reader(b.open()))
    res = dict(rows=len(rb) - 1, identical_sha=hashlib.sha256(a.read_bytes()).hexdigest() == hashlib.sha256(b.read_bytes()).hexdigest(),
               max_abs_diff=0.0, mismatches=[])
    if ra[:1] != rb[:1] or len(ra) != len(rb):
        res['mismatches'].append('header or row count differs')
        return res
    for i, (x, y) in enumerate(zip(ra[1:], rb[1:]), start=2):
        if len(x) != len(y):
            res['mismatches'].append(f'line {i}: field count')
            continue
        for j, (u, v) in enumerate(zip(x, y)):
            if u == v:
                continue
            fu, fv = num(u), num(v)
            if fu is None or fv is None or not (math.isfinite(fu) and math.isfinite(fv)):
                res['mismatches'].append(f'line {i}, column {rb[0][j]}: {u!r} vs {v!r}')
                continue
            d = abs(fu - fv)
            res['max_abs_diff'] = max(res['max_abs_diff'], d)
            if d > TOL and (fv == 0 or d / abs(fv) > TOL):
                res['mismatches'].append(f'line {i}, column {rb[0][j]}: {u} vs {v}')
    res['mismatches'] = res['mismatches'][:20]
    return res


def main(run, ref, report=None, release=False):
    run, ref = Path(run), Path(ref)
    for d in (run, ref):
        if not d.is_dir():
            raise SystemExit(f'PARITY FAIL: {d} is not a directory')
    if run.resolve() == ref.resolve():
        raise SystemExit('PARITY FAIL: run and reference are the same directory')
    files = lambda d: {p.relative_to(d).as_posix() for p in d.rglob('*.csv') if '_runs' not in p.relative_to(d).parts}
    fa, fb = files(run), files(ref)
    exp, sup = set(EXPECTED), set(SUPPLEMENTARY)
    groups = [set(g) for g in SUPPLEMENTARY_GROUPS]
    paired = set().union(*(g for g in groups if g <= fa and g <= fb))
    partial = sorted({f'{d.name}: {sorted(g)[0]} group' for d, f in ((run, fa), (ref, fb)) for g in groups if 0 < len(f & g) < len(g)})
    out = dict(tolerance=TOL, expected=len(exp), missing=sorted(exp - fa), missing_in_reference=sorted(exp - fb),
               extra=sorted((fa | fb) - exp - sup), supplementary_compared=sorted(paired),
               supplementary_unpaired=sorted(((fa | fb) & sup) - paired),
               supplementary_partial=partial, release=release,
               supplementary_missing_release=sorted(f'{d.name}: {sorted(g)[0]} group' for d, f in ((run, fa), (ref, fb))
                                                    for g in groups if release and not g <= f), empty=[], files={})
    for f in sorted((exp & fa & fb) | paired):
        for d in (run, ref):
            rows = list(csv.reader((d / f).open()))
            if len(rows) < 2 or not rows[0]:
                out['empty'].append(f'{d.name}/{f}')
        out['files'][f] = compare(run / f, ref / f)
    out['pass'] = (len(out['files']) == len(exp) + len(paired) and not out['missing'] and not out['missing_in_reference']
                   and not out['extra'] and not out['supplementary_partial'] and not out['supplementary_missing_release'] and not out['empty'] and all(not r['mismatches'] for r in out['files'].values()))
    for f, r in out['files'].items():
        print(f"{'OK ' if not r['mismatches'] else 'BAD'} {f}: rows={r['rows']} identical_sha={r['identical_sha']} max_abs_diff={r['max_abs_diff']:.3g}")
    print('missing:', out['missing'], 'missing in reference:', out['missing_in_reference'], 'extra:', out['extra'], 'empty:', out['empty'])
    print('supplementary compared:', len(out['supplementary_compared']), 'unpaired:', out['supplementary_unpaired'], 'partial:', out['supplementary_partial'])
    if release:
        print('release mode: supplementary groups missing:', out['supplementary_missing_release'])
    print('PARITY', 'PASS' if out['pass'] else 'FAIL')
    if report:
        Path(report).write_text(json.dumps(out, indent=2) + '\n')
    sys.exit(0 if out['pass'] else 1)


if __name__ == '__main__':
    argv = sys.argv[1:]
    release = '--release' in argv
    argv = [a for a in argv if a != '--release']
    if len(argv) not in (2, 3):
        raise SystemExit(__doc__)
    main(*argv, release=release)
