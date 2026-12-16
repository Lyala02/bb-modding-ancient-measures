"""Offline compile and behavioral acceptance. Never installs or starts the game."""
from pathlib import Path
import argparse
import hashlib
import json
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TIMEOUT = 30
# File, log, exact success marker, retained report count key, failure label.
SUITES = (
    ('offline.nut', 'offline.log', r'OFFLINE PASS (\d+) checks', 'checks', 'offline behavior'),
    ('integration.nut', 'integration.log', r'INTEGRATION PASS (\d+) checks', 'integration_checks', 'offline native adapters'),
    ('bootstrap.nut', 'bootstrap.log', r'BOOTSTRAP PASS (\d+) checks', 'bootstrap_checks', 'preload and read API'),
    ('audit_regressions.nut', 'audit.log', r'AUDIT PASS (\d+) regression cases', 'audit_regressions', 'audit regressions'),
    ('release_02.nut', 'release02.log', r'RELEASE02 PASS (\d+) checks', 'release02_checks', '0.2 contacts, delivery and accounts'),
    ('release_03.nut', 'release03.log', r'RELEASE03 PASS (\d+) checks', 'release03_checks', '0.3 verified leads, reports and inspection'),
    ('release_04.nut', 'release04.log', r'RELEASE04 PASS (\d+) checks', 'release04_checks', '0.4 specialist refitting'),
    ('agent_bridge/release_visual_offline.nut', 'release_visual_fixture.log', r'RELEASE VISUAL FIXTURE PASS (\d+) cases', 'release_visual_fixture_checks', 'native visual fixture preflight'),
) + tuple((file, file + '.log', marker + r' PASS (\d+) checks', None, file) for file, marker in (
    ('release_05.nut', 'RELEASE05'), ('items_05.nut', 'ITEMS05'), ('stock_native_05.nut', 'STOCK NATIVE05'),
    ('api_examples_05.nut', 'API EXAMPLES05'), ('native_preflight_05.nut', 'NATIVE PREFLIGHT05'),
    ('release_06.nut', 'RELEASE06'), ('ne_claim_pilot_06.nut', 'NE CLAIM PILOT06'), ('release_061.nut', 'RELEASE061'),
    ('release_07.nut', 'RELEASE07'), ('storage_07.nut', 'STORAGE07'), ('release_072.nut', 'RELEASE072'),
    ('bonded080.nut', 'BONDED080 HELPERS'), ('bonded_transactions080.nut', 'BONDED080'),
    ('collection_routes090.nut', 'COLLECTION ROUTES090'), ('release_polish_0109.nut', 'RELEASE POLISH0109'),
    ('blackwood_msu_01013.nut', 'BLACKWOOD MSU01013'),
))


def output_text(value):
    # TimeoutExpired may contain bytes even with text=True.
    return value.decode('utf-8', errors='replace') if isinstance(value, bytes) else value or ''


def run_check(name, command, log, marker=None, artifact=None, append=False):
    """Keep one result and its partial output even when a child never completes."""
    result = {'name': name, 'status': 'failed', 'checks': 0, 'returncode': None,
              'timeout_seconds': TIMEOUT, 'log': log.name, 'error': None}
    stdout, stderr = '', ''
    try:
        child = subprocess.run(command, capture_output=True, text=True, timeout=TIMEOUT)
        stdout, stderr = child.stdout, child.stderr
        result['returncode'] = child.returncode
        proof = re.search(marker, stdout) if marker else None
        result['checks'] = int(proof[1]) if proof else 0
        if child.returncode:
            result['error'] = {'type': 'nonzero_exit', 'message': str(child.returncode)}
        elif stderr.strip():
            result['error'] = {'type': 'stderr', 'message': stderr.strip()}
        elif re.search(r'AN ERROR HAS OCCURR?ED|COMPILE ERROR|^Error \[', stdout, re.MULTILINE):
            result['error'] = {'type': 'interpreter_error', 'message': 'Squirrel reported a fatal error in stdout'}
        elif marker and not proof:
            result['error'] = {'type': 'missing_marker', 'message': marker}
        elif artifact is not None and not artifact.exists():
            result['error'] = {'type': 'missing_artifact', 'message': str(artifact)}
        elif artifact is not None and artifact.stat().st_size == 0:
            result['error'] = {'type': 'empty_artifact', 'message': str(artifact)}
        else:
            result['status'] = 'passed'
    except subprocess.TimeoutExpired as error:
        stdout, stderr = output_text(error.stdout), output_text(error.stderr)
        result['status'] = 'timeout'
        result['error'] = {'type': type(error).__name__, 'message': str(error)}
    except OSError as error:
        result['status'] = 'launch_error'
        result['error'] = {'type': type(error).__name__, 'message': str(error)}
    except KeyboardInterrupt as error:
        result['status'] = 'interrupted'
        result['error'] = {'type': type(error).__name__, 'message': 'Validation interrupted'}
    with log.open('a' if append else 'w', encoding='utf-8') as handle:
        if append:
            handle.write(name + '\n')
        handle.write(stdout + stderr)
        if result['error']:
            handle.write('\nVALIDATION ERROR: ' + json.dumps(result['error']) + '\n')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tools', required=True, type=Path)
    parser.add_argument('--output', type=Path, default=ROOT / 'artifacts/validation/offline-01')
    args = parser.parse_args()
    out = args.output.resolve()
    if not out.is_relative_to((ROOT / 'artifacts').resolve()):
        parser.error('Output must be inside this repository artifacts/')
    if out.exists() and any(out.iterdir()):
        parser.error('Use a fresh evidence directory')
    out.mkdir(parents=True, exist_ok=True)
    files = sorted((ROOT / 'mod').rglob('*.nut')) + sorted((ROOT / 'tests').rglob('*.nut')) + sorted((ROOT / 'modder/examples').rglob('*.nut'))
    report = {'source': {}, 'catalogue_and_stock_checks': {s[0]: 0 for s in SUITES if s[3] is None},
              'compiled_files': len(files), 'compiled_files_completed': 0,
              **{s[3]: 0 for s in SUITES if s[3] is not None},
              'failures': [], 'complete': False, 'passed': False, 'stage': 'initializing',
              'compile_results': [], 'suite_results': [{'name': s[0], 'status': 'not_run', 'checks': 0} for s in SUITES],
              'native_gameplay_tested': False, 'game_launched': False}
    try:
        report['source'] = {p.relative_to(ROOT).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
                            for p in sorted((ROOT / 'mod').rglob('*')) if p.is_file()}
        compiled = out / 'compiled'
        compiled.mkdir()
        sq = args.tools.resolve() / 'sq.exe'
        fatal = False
        for index, file in enumerate(files):
            name = file.relative_to(ROOT).as_posix()
            report['stage'] = name
            artifact = compiled / f'{index}.cnut'
            result = run_check(name, [str(sq), '-c', '-o', str(artifact), str(file)], out / 'compile.log', artifact=artifact, append=True)
            report['compile_results'].append(result)
            report['compiled_files_completed'] += 1
            if result['status'] != 'passed':
                report['failures'].append(name)
            fatal = result['status'] in ('timeout', 'launch_error', 'interrupted')
            if fatal:
                break
        if not fatal:
            for index, (file, log, marker, count_key, label) in enumerate(SUITES):
                report['stage'] = file
                result = run_check(file, [str(sq), str(ROOT / 'tests' / file), str(ROOT), str(ROOT / 'artifacts/reference')], out / log, marker=marker)
                report['suite_results'][index] = result
                if count_key:
                    report[count_key] = result['checks']
                else:
                    report['catalogue_and_stock_checks'][file] = result['checks']
                if result['status'] != 'passed':
                    report['failures'].append(label)
                fatal = result['status'] in ('timeout', 'launch_error', 'interrupted')
                if fatal:
                    break
        report['complete'] = not fatal
        report['passed'] = report['complete'] and not report['failures']
        if report['complete']:
            report['stage'] = 'complete'
    except (Exception, KeyboardInterrupt) as error:
        report['failures'].append(report['stage'])
        report['error'] = {'type': type(error).__name__, 'message': str(error)}
    finally:
        (out / 'report.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({k: v for k, v in report.items() if k not in ('source', 'compile_results', 'suite_results')}, indent=2))
    if not report['passed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
