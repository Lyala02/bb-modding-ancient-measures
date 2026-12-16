"""Fault-injected host runner controls; no Squirrel or native game process."""
from contextlib import redirect_stdout, redirect_stderr
import importlib.util
import io
import json
from pathlib import Path
import subprocess
import unittest
import uuid
from unittest.mock import patch

REPO = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('oe_validate', REPO / 'tools/validate.py')
validator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(validator)


class ValidatorRunnerTests(unittest.TestCase):
    def setUp(self):
        # Ordinary inherited ACLs work in the Windows workspace sandbox. Retain
        # every control's report/logs as evidence instead of deleting on teardown.
        self.root = REPO / 'artifacts' / ('vld-' + uuid.uuid4().hex[:8])
        self.root.mkdir()
        (self.root / 'mod').mkdir()
        (self.root / 'mod/sample.nut').write_text('// compile fixture\n', encoding='utf-8')
        self.output = self.root / 'artifacts/run'
        self.calls = []

    def run_validator(self, fault=None, target='release_03.nut'):
        def child(command, **kwargs):
            self.calls.append((command, kwargs))
            name = 'compile' if '-c' in command else Path(command[1]).name
            if name == target:
                if fault == 'timeout':
                    raise subprocess.TimeoutExpired(command, kwargs['timeout'], output=b'partial stdout\n', stderr=b'partial stderr\n')
                if fault == 'launch':
                    raise FileNotFoundError('synthetic missing executable')
                if fault == 'interrupt':
                    raise KeyboardInterrupt()
                if fault == 'unexpected':
                    raise RuntimeError('synthetic unexpected runner failure')
            if name == 'compile':
                if fault != 'missing_artifact':
                    Path(command[command.index('-o') + 1]).write_bytes(b'' if fault == 'empty_artifact' else b'compiled fixture')
                text = ''
            else:
                suite = next(s for s in validator.SUITES if Path(s[0]).name == name)
                text = suite[2].replace(r'(\d+)', '7') + '\n'
            if name == target and fault in ('runtime_error', 'compile_error'):
                text += 'AN ERROR HAS OCCURED [fixture fatal]\n' if fault == 'runtime_error' else 'COMPILE ERROR [fixture fatal]\n'
            return subprocess.CompletedProcess(command, 9 if name == target and fault == 'nonzero' else 0,
                                               'no success marker\n' if name == target and fault == 'marker' else text,
                                               'synthetic stderr\n' if name == target and fault == 'stderr' else '')

        code = 0
        with patch.object(validator, 'ROOT', self.root), patch.object(validator.subprocess, 'run', child), \
                patch('sys.argv', ['validate.py', '--tools', str(self.root / 'tools'), '--output', str(self.output)]), \
                redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()):
            try:
                validator.main()
            except SystemExit as error:
                code = error.code
        self.assertTrue((self.output / 'report.json').is_file())
        return code, json.loads((self.output / 'report.json').read_text(encoding='utf-8'))

    def test_success_preserves_every_suite_count_and_marker(self):
        code, report = self.run_validator()
        self.assertEqual(code, 0)
        self.assertTrue(report['passed'] and report['complete'])
        self.assertEqual(report['compiled_files_completed'], 1)
        self.assertEqual(len(report['suite_results']), len(validator.SUITES))
        for file, log, marker, count_key, label in validator.SUITES:
            self.assertEqual(report[count_key] if count_key else report['catalogue_and_stock_checks'][file], 7)
            self.assertTrue((self.output / log).is_file())
        self.assertEqual(report['failures'], [])
        self.assertFalse(report['game_launched'] or report['native_gameplay_tested'])
        self.assertTrue(all(kwargs.get('timeout') == 30 for command, kwargs in self.calls))

    def test_timeout_keeps_partial_and_prior_logs_with_not_run_results(self):
        code, report = self.run_validator('timeout')
        self.assertEqual(code, 1)
        self.assertFalse(report['complete'] or report['passed'])
        self.assertEqual(report['stage'], 'release_03.nut')
        self.assertEqual(report['release02_checks'], 7)
        result = report['suite_results'][5]
        self.assertEqual((result['status'], result['checks']), ('timeout', 0))
        self.assertEqual(result['error']['type'], 'TimeoutExpired')
        self.assertTrue(all(r['status'] == 'not_run' for r in report['suite_results'][6:]))
        self.assertIn('partial stdout\npartial stderr', (self.output / 'release03.log').read_text(encoding='utf-8'))
        self.assertIn('RELEASE02 PASS 7 checks', (self.output / 'release02.log').read_text(encoding='utf-8'))

    def test_compile_timeout_also_emits_incomplete_report(self):
        code, report = self.run_validator('timeout', 'compile')
        self.assertEqual(code, 1)
        self.assertFalse(report['complete'])
        self.assertEqual(report['compile_results'][0]['status'], 'timeout')
        self.assertTrue(all(r['status'] == 'not_run' for r in report['suite_results']))

    def test_launch_error_emits_failed_incomplete_report(self):
        code, report = self.run_validator('launch')
        self.assertEqual(code, 1)
        self.assertFalse(report['complete'])
        self.assertEqual(report['suite_results'][5]['status'], 'launch_error')
        self.assertIn('missing executable', (self.output / 'release03.log').read_text(encoding='utf-8'))

    def test_nonzero_keeps_count_and_fails_closed(self):
        code, report = self.run_validator('nonzero')
        self.assertEqual(code, 1)
        self.assertTrue(report['complete'])
        self.assertFalse(report['passed'])
        self.assertEqual(report['release03_checks'], 7)
        self.assertEqual(report['suite_results'][5]['error']['type'], 'nonzero_exit')

    def test_missing_marker_fails_closed(self):
        code, report = self.run_validator('marker')
        self.assertEqual(code, 1)
        self.assertEqual(report['release03_checks'], 0)
        self.assertEqual(report['suite_results'][5]['error']['type'], 'missing_marker')

    def test_stdout_runtime_error_after_success_marker_fails_closed(self):
        code, report = self.run_validator('runtime_error')
        self.assertEqual(code, 1)
        self.assertEqual(report['release03_checks'], 7)
        self.assertEqual(report['suite_results'][5]['error']['type'], 'interpreter_error')

    def test_stdout_compile_error_after_success_marker_fails_closed(self):
        code, report = self.run_validator('compile_error')
        self.assertEqual(code, 1)
        self.assertEqual(report['release03_checks'], 7)
        self.assertEqual(report['suite_results'][5]['error']['type'], 'interpreter_error')

    def test_empty_compile_artifact_fails_closed(self):
        code, report = self.run_validator('empty_artifact', 'compile')
        self.assertEqual(code, 1)
        self.assertEqual(report['compile_results'][0]['error']['type'], 'empty_artifact')

    def test_missing_compile_artifact_fails_closed(self):
        code, report = self.run_validator('missing_artifact', 'compile')
        self.assertEqual(code, 1)
        self.assertEqual(report['compile_results'][0]['error']['type'], 'missing_artifact')

    def test_stderr_fails_even_with_success_marker(self):
        code, report = self.run_validator('stderr')
        self.assertEqual(code, 1)
        self.assertEqual(report['release03_checks'], 7)
        self.assertEqual(report['suite_results'][5]['error']['type'], 'stderr')

    def test_interrupt_emits_failed_incomplete_report(self):
        code, report = self.run_validator('interrupt')
        self.assertEqual(code, 1)
        self.assertFalse(report['complete'])
        self.assertEqual(report['suite_results'][5]['status'], 'interrupted')

    def test_unexpected_exception_also_uses_final_report_path(self):
        code, report = self.run_validator('unexpected')
        self.assertEqual(code, 1)
        self.assertFalse(report['complete'])
        self.assertEqual(report['stage'], 'release_03.nut')
        self.assertEqual(report['error']['type'], 'RuntimeError')

    def test_prior_outputs_are_immutable(self):
        self.run_validator()
        before = {p: p.read_bytes() for p in self.output.rglob('*') if p.is_file()}
        with patch.object(validator, 'ROOT', self.root), patch('sys.argv', ['validate.py', '--tools', str(self.root), '--output', str(self.output)]), redirect_stderr(io.StringIO()):
            with self.assertRaises(SystemExit):
                validator.main()
        self.assertEqual(before, {p: p.read_bytes() for p in self.output.rglob('*') if p.is_file()})


if __name__ == '__main__':
    unittest.main()
