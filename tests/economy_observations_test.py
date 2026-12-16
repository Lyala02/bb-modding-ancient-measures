"""Offline journal refusal/lineage/privacy proofs; all observations are synthetic."""
from pathlib import Path
import copy
import importlib.util
import json
import os
import subprocess
import unittest
import uuid
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('economy_observations', ROOT / 'tools/economy_observations.py')
E = importlib.util.module_from_spec(spec)
spec.loader.exec_module(E)


def empty_collection():
    return {'plan': '', 'stage': '', 'pickup': 0, 'return_town': 0, 'intent': '', 'reason': ''}


def row(index, parent=None):
    day = 10 if index == 0 else 13 + (index - 1) * 18
    s = {'schema': 1, 'version': E.VERSION, 'save_schema': E.SAVE_SCHEMA, 'day': day, 'revision': index,
         'intro_paid': True, 'visit': index, 'opened': day if index else 0,
         'expires': day + 5 if index else 0, 'next_visit': day + 18 if index else 0,
         'broker_due': 13, 'balance': 3, 'earned': 3, 'spent': 0,
         'broker': 'none' if not index else 'factor' if index % 2 else 'wayfinder',
         'job': {'id': 0, 'kind': 'recovery', 'status': 'none', 'taken_visit': 0, 'deadline': 0,
                 'target': 0, 'proof_day': 0, 'proof_result': '', 'cleanup_pending': False,
                 'collection': empty_collection()},
         'offers': [], 'receipts': [{'amount': 3, 'incoming': True, 'day': 10}]}
    return {'schema': 1, 'id': 'row' + str(index), 'parent': parent, 'campaign': 'anonymous-run',
            'checkpoint_sha256': E.digest(('checkpoint' + str(index)).encode()),
            'evidence_sha256': E.digest(('evidence' + str(index)).encode()),
            'event': 'visit_opened' if index else 'snapshot',
            'provenance': {'origin': 'native_export', 'calendar': 'native',
                           'visit_selection': 'native_scheduler' if index else 'none', 'setup': []},
            'snapshot': s, 'decisions': [], 'activities': [], 'travel_days': 0}


class JournalTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Journal unit fixtures bind current real source files, not a historical
        # release folder. Actual normal-ZIP integration is a separately supplied
        # manifest/package test; this unit manifest never claims compiled payload.
        cls.fixture_dir = ROOT / 'artifacts' / ('observer-unit-' + uuid.uuid4().hex)
        cls.fixture_dir.mkdir(parents=True)
        cls.manifest = cls.fixture_dir / 'manifest.json'
        cls.manifest.write_text(json.dumps({'version': E.VERSION, 'sha256': E.digest(b'unit-package-fixture'),
            'files': [{'source': p.relative_to(ROOT).as_posix(), 'source_sha256': E.digest(p.read_bytes())}
                      for p in sorted((ROOT / 'mod').rglob('*')) if p.is_file()]}), encoding='utf-8')
        E.MANIFEST = cls.manifest
        cls.actual_binding = staticmethod(E.binding)
        cls.real_binding = E.binding()

    def setUp(self):
        # Keep unit tests focused on the journal; the actual binding is checked
        # above and the CLI separately verifies all normal ZIP payload hashes.
        self.patcher = patch.object(E, 'binding', return_value=copy.deepcopy(self.real_binding))
        self.patcher.start()
        self.addCleanup(self.patcher.stop)
        self.journal = {'schema': 1, 'kind': 'read_only_economy_observations',
                        'campaign': 'anonymous-run', 'binding': copy.deepcopy(E.binding()), 'rows': []}

    def visits(self, count):
        for index in range(count + 1):
            E.append(self.journal, row(index, 'row' + str(index - 1) if index else None))

    def test_no_observations_never_accept(self):
        with self.assertRaises(ValueError):
            E.analyze(self.journal)

    def test_two_visits_do_not_close_floor(self):
        self.visits(2)
        self.assertFalse(E.analyze(self.journal)['three_visit_observation_floor_met'])

    def test_three_visits_only_close_observation_floor(self):
        self.visits(3)
        result = E.analyze(self.journal)
        self.assertTrue(result['three_visit_observation_floor_met'])
        self.assertFalse(result['natural_balance_accepted'])
        self.assertTrue(result['provenance_requires_operator_review'])

    def test_identical_duplicate_is_idempotent(self):
        self.visits(1)
        self.assertFalse(E.append(self.journal, copy.deepcopy(self.journal['rows'][-1])))
        self.assertEqual(len(self.journal['rows']), 2)

    def test_conflicting_duplicate_refused_without_mutation(self):
        self.visits(1)
        before = E.canonical(self.journal)
        changed = copy.deepcopy(self.journal['rows'][-1])
        changed['travel_days'] = 1
        with self.assertRaises(ValueError):
            E.append(self.journal, changed)
        self.assertEqual(before, E.canonical(self.journal))

    def test_another_id_cannot_recount_same_opening(self):
        self.visits(1)
        duplicate = row(1, 'row1')
        duplicate['id'] = 'duplicate'
        with self.assertRaises(ValueError):
            E.append(self.journal, duplicate)

    def test_rollback_fork_never_pools_visits(self):
        self.visits(3)
        earlier = row(2, 'row1')
        earlier['id'] = 'rollback-two'
        E.append(self.journal, earlier)
        result = E.analyze(self.journal)
        self.assertEqual(result['observed_visit_numbers'], [1, 2])
        self.assertEqual(result['discarded_branch_rows'], 2)
        self.assertFalse(result['three_visit_observation_floor_met'])
        self.assertTrue(E.analyze(self.journal, 'row3')['three_visit_observation_floor_met'])

    def test_rollback_must_select_retained_parent(self):
        self.visits(3)
        with self.assertRaises(ValueError):
            E.append(self.journal, row(2, 'row3'))

    def test_unobserved_intermediate_visit_is_not_invented(self):
        self.visits(1)
        with self.assertRaises(ValueError):
            E.append(self.journal, row(3, 'row1'))

    def test_no_previsit_baseline_is_not_natural_evidence(self):
        start = row(1)
        E.append(self.journal, start)
        E.append(self.journal, row(2, 'row1'))
        E.append(self.journal, row(3, 'row2'))
        self.assertFalse(E.analyze(self.journal)['three_visit_observation_floor_met'])

    def test_fixture_and_unknown_provenance_taint_later_native_rows(self):
        for key, value in [('origin', 'fixture'), ('origin', 'unknown'), ('calendar', 'accelerated'),
                           ('calendar', 'unknown'), ('visit_selection', 'supplied'),
                           ('visit_selection', 'unknown'), ('setup', ['resources'])]:
            with self.subTest(key=key, value=value):
                self.journal['rows'] = []
                self.visits(3)
                self.journal['rows'][1]['provenance'][key] = value
                self.assertFalse(E.analyze(self.journal)['three_visit_observation_floor_met'])

    def test_discarded_fixture_branch_does_not_contaminate_restored_lineage(self):
        self.visits(3)
        abandoned = row(2, 'row1')
        abandoned['id'] = 'supplied-branch'
        abandoned['provenance']['setup'] = ['appointment']
        E.append(self.journal, abandoned)
        self.assertFalse(E.analyze(self.journal)['three_visit_observation_floor_met'])
        self.assertTrue(E.analyze(self.journal, 'row3')['three_visit_observation_floor_met'])

    def test_unknown_fields_cannot_store_private_payload(self):
        self.visits(0)
        for field in ('token', 'profile_path', 'full_save', 'notes'):
            bad = row(1, 'row0')
            bad[field] = 'private data must not enter the journal'
            with self.subTest(field=field), self.assertRaises(ValueError):
                E.append(self.journal, bad)

    def test_path_instead_of_hash_refused(self):
        self.visits(0)
        bad = row(1, 'row0')
        bad['checkpoint_sha256'] = 'C:/private/company.sav'
        with self.assertRaises(ValueError):
            E.append(self.journal, bad)

    def test_bool_is_not_a_native_integer(self):
        self.visits(0)
        bad = row(1, 'row0')
        bad['snapshot']['earned'] = True
        with self.assertRaises(ValueError):
            E.append(self.journal, bad)

    def test_changed_wallet_rejected(self):
        self.visits(0)
        bad = row(1, 'row0')
        bad['snapshot']['balance'] = 4
        with self.assertRaises(ValueError):
            E.append(self.journal, bad)

    def test_early_forced_meeting_rejected_even_if_labelled_native(self):
        self.visits(1)
        bad = row(2, 'row1')
        for key in ('day', 'opened', 'expires', 'next_visit'):
            bad['snapshot'][key] -= 1
        with self.assertRaises(ValueError):
            E.append(self.journal, bad)

    def test_reused_proof_cannot_establish_another_visit(self):
        self.visits(1)
        for field in ('checkpoint_sha256', 'evidence_sha256'):
            bad = row(2, 'row1')
            bad[field] = self.journal['rows'][1][field]
            with self.subTest(field=field), self.assertRaises(ValueError):
                E.append(self.journal, bad)

    def test_source_binding_change_refuses_analysis(self):
        # The public source archive carries the frozen LF fixture. Verify both
        # copies and the historical CRLF working-copy encoding independently of Git.
        fixture_dir = ROOT / 'tests/fixtures/economy-observations'
        raw = (fixture_dir / '0.6.2-build-manifest.json').read_bytes()
        alias = (fixture_dir / '0.6.2-preview3-build-manifest.json').read_bytes()
        expected = 'bce46a90cbdb7ab8063e04897159d29d662c4884215176d1dd2a6ff98f3118dc'
        self.assertEqual(E.digest(raw), expected)
        self.assertEqual(alias, raw)
        self.assertEqual(E.manifest_bytes(raw.replace(b'\n', b'\r\n')), raw)
        self.assertEqual(E.binding()['manifest_sha256'], E.digest(E.manifest_bytes(E.MANIFEST.read_bytes())))
        self.visits(3)
        self.journal['binding']['observer_sha256'] = '0' * 64
        with self.assertRaises(ValueError):
            E.analyze(self.journal)

    def test_decision_requires_exact_offer_and_saved_purchase(self):
        self.visits(0)
        item = row(1, 'row0')
        item['snapshot']['offers'] = [{'channel': 'goods', 'key': 'mod_old_exchange:sample',
                                       'kind': 'weapon', 'price': 5, 'status': 'open'}]
        item['decisions'] = [{'channel': 'goods', 'key': 'mod_old_exchange:sample',
                              'decision': 'bought', 'reason': 'useful'}]
        with self.assertRaises(ValueError):
            E.append(self.journal, item)
        item['decisions'][0]['decision'] = 'saving'
        item['decisions'][0]['reason'] = 'save_for_design'
        self.assertTrue(E.append(self.journal, item))
        self.assertEqual(E.analyze(self.journal)['decision_counts']['saving'], 1)

    def test_summary_has_no_aliases_paths_or_payloads(self):
        self.visits(3)
        report = json.dumps(E.analyze(self.journal))
        self.assertNotIn('anonymous-run', report)
        self.assertNotIn('row0', report)
        self.assertNotIn(str(ROOT), report)
        self.assertNotIn('"receipts"', report)
        self.assertNotIn('"snapshot"', report)

    def test_duplicate_json_keys_refused(self):
        with self.assertRaises(ValueError):
            json.loads('{"schema":1,"schema":2}', object_pairs_hook=E.unique_pairs)

    def test_unknown_nested_fields_refused(self):
        self.visits(0)
        bad = row(1, 'row0')
        bad['snapshot']['job']['company_name'] = 'private'
        with self.assertRaises(ValueError):
            E.append(self.journal, bad)

    def test_oversized_import_refused_before_json_parse(self):
        path = ROOT / 'artifacts' / ('oversized-' + uuid.uuid4().hex + '.json')
        try:
            path.write_text(' ' * 65537)
            with self.assertRaises(ValueError):
                E.read_json(path, 65536)
        finally:
            path.unlink(missing_ok=True)

    def test_outputs_cannot_overwrite_public_file(self):
        with self.assertRaises(ValueError):
            E.private_output(ROOT / 'README.md')

    def test_repeated_saved_offer_annotation_is_counted_once(self):
        self.visits(0)
        bought = row(1, 'row0')
        bought['snapshot']['offers'] = [{'channel': 'goods', 'key': 'mod_old_exchange:sample',
                                         'kind': 'weapon', 'price': 3, 'status': 'sold'}]
        bought['snapshot'].update({'balance': 0, 'spent': 3})
        bought['decisions'] = [{'channel': 'goods', 'key': 'mod_old_exchange:sample',
                                'decision': 'bought', 'reason': 'useful'}]
        E.append(self.journal, bought)
        again = copy.deepcopy(bought)
        again.update({'id': 'second-look', 'parent': 'row1', 'event': 'snapshot'})
        again['provenance']['visit_selection'] = 'none'
        E.append(self.journal, again)
        result = E.analyze(self.journal)
        self.assertEqual(result['decision_counts']['bought'], 1)
        self.assertTrue(result['observed_zero_wallet'])

    def test_unexpired_meeting_cannot_be_reported_as_missed(self):
        self.visits(1)
        missed = row(1, 'row1')
        missed.update({'id': 'missed', 'event': 'missed_meeting'})
        missed['provenance']['visit_selection'] = 'none'
        with self.assertRaises(ValueError):
            E.append(self.journal, missed)
        missed['snapshot']['day'] = missed['snapshot']['expires']
        E.append(self.journal, missed)
        self.assertEqual(E.analyze(self.journal)['missed_meeting_observations'], 1)

    def test_job_outcome_annotation_must_match_saved_status(self):
        self.visits(0)
        bad = row(1, 'row0')
        bad['activities'] = ['job_won']
        with self.assertRaises(ValueError):
            E.append(self.journal, bad)

    def test_verification_snapshot_requires_complete_actual_proof(self):
        saved = row(1)['snapshot']
        saved['job'] = {'id': 1, 'kind': 'verification', 'status': 'active', 'taken_visit': 1,
                        'deadline': 20, 'target': 100, 'proof_day': 13, 'proof_result': 'occupied',
                        'cleanup_pending': True, 'collection': empty_collection()}
        E.snapshot(copy.deepcopy(saved))
        for patch_value in ({'target': 0}, {'proof_day': 0}, {'proof_day': 20},
                            {'proof_day': 12}, {'cleanup_pending': False},
                            {'status': 'won', 'proof_day': 0, 'proof_result': ''}):
            bad = copy.deepcopy(saved)
            bad['job'].update(patch_value)
            with self.subTest(patch=patch_value), self.assertRaises(ValueError):
                E.snapshot(bad)
        saved['job'].update({'status': 'won', 'cleanup_pending': False})
        E.snapshot(saved)

    def test_current_schema_and_version_are_source_bound(self):
        saved = row(1)['snapshot']
        E.snapshot(saved)
        for field, value in [('save_schema', 7), ('save_schema', True), ('version', '0.0.0')]:
            bad = copy.deepcopy(saved)
            bad[field] = value
            with self.subTest(field=field, value=value), self.assertRaises(ValueError):
                E.snapshot(bad)

    def test_production_observer_exports_decode_under_current_contract(self):
        sq = Path(os.environ.get('BB_SQ', ''))
        self.assertTrue(sq.is_file(), 'Set BB_SQ to the existing compatible sq executable')
        child = subprocess.run([str(sq), str(ROOT / 'tests/economy_observer_schema8.nut'),
            str(ROOT), str(ROOT / 'artifacts/reference'), E.VERSION], capture_output=True,
            text=True, encoding='utf-8', errors='strict', timeout=60)
        self.assertEqual(child.returncode, 0, child.stdout + child.stderr)
        self.assertFalse(child.stderr.strip(), child.stderr)
        self.assertIn('OBSERVER_SCHEMA8_PASS ', child.stdout)
        samples = [json.loads(line.split(' ', 2)[2]) for line in child.stdout.splitlines()
                   if line.startswith('OE_OBSERVER_SAMPLE ')]
        self.assertEqual(len(samples), 11)
        for sample in samples:
            E.snapshot(sample)
            self.assertEqual(sample['version'], E.VERSION)
            self.assertEqual(sample['save_schema'], E.SAVE_SCHEMA)
        refusals = {line.split(' ', 1)[1] for line in child.stdout.splitlines()
                    if line.startswith('OE_OBSERVER_REFUSAL ')}
        self.assertEqual(refusals, {'wrong_runtime_version', 'busy', 'not_ready', 'unknown_argument',
                                   'stale_owner_during_clock_read', 'replaced_world_during_clock_read',
                                   'replaced_state_during_clock_read', 'wrong_save_schema',
                                   'replaced_runtime_same_epoch_during_clock_read'})

    def test_current_manifest_is_explicit_and_source_bound(self):
        with patch.object(E, 'MANIFEST', None), self.assertRaises(ValueError):
            self.actual_binding()
        bad = self.fixture_dir / ('wrong-' + uuid.uuid4().hex + '.json')
        payload = json.loads(self.manifest.read_text(encoding='utf-8'))
        payload['version'] = '0.0.0'
        bad.write_text(json.dumps(payload), encoding='utf-8')
        with patch.object(E, 'MANIFEST', bad), self.assertRaises(ValueError):
            self.actual_binding()
        payload['version'] = E.VERSION
        payload['files'][0]['source_sha256'] = '0' * 64
        bad.write_text(json.dumps(payload), encoding='utf-8')
        with patch.object(E, 'MANIFEST', bad), self.assertRaises(ValueError):
            self.actual_binding()

    def test_schema8_collection_shapes_and_refusals(self):
        for plan, stages in [('onward', ['awaiting_pickup']), ('carry', ['awaiting_pickup', 'collecting', 'carried', 'returning'])]:
            for stage in stages:
                saved = row(1)['snapshot']
                intent = stage if stage in ('collecting', 'returning') else ''
                saved['job'].update(id=1, kind='collection', status='active', taken_visit=1, deadline=23,
                    collection={'plan': plan, 'stage': stage, 'pickup': 8, 'return_town': 7, 'intent': intent, 'reason': ''})
                E.snapshot(saved)
                for patch_value in ({'pickup': 0}, {'pickup': 7}, {'return_town': 0}, {'plan': ''}, {'stage': ''}):
                    bad = copy.deepcopy(saved)
                    bad['job']['collection'].update(patch_value)
                    with self.subTest(plan=plan, stage=stage, patch=patch_value), self.assertRaises(ValueError):
                        E.snapshot(bad)
                closed = copy.deepcopy(saved)
                closed['job'].update(status='won', collection={**saved['job']['collection'], 'stage': '', 'intent': ''})
                E.snapshot(closed)
        with self.assertRaises(ValueError):
            bad = row(1)['snapshot']
            bad['job']['collection']['plan'] = 'carry'
            E.snapshot(bad)

    def test_byte_cap_cannot_strand_or_overwrite_existing_journal(self):
        path = ROOT / 'artifacts' / ('journal-cap-' + uuid.uuid4().hex + '.json')
        try:
            E.write(path, {'preserved': True}, fresh=True)
            original = path.read_bytes()
            with self.assertRaises(ValueError):
                E.write(path, {'oversized': 'x' * 1048576})
            self.assertEqual(original, path.read_bytes())
        finally:
            path.unlink(missing_ok=True)


if __name__ == '__main__':
    unittest.main()
