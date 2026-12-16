"""Record read-only native exports; never change or certify the game economy."""
from pathlib import Path
import argparse
import hashlib
import json
import re
import uuid
import zipfile

ROOT = Path(__file__).resolve().parents[1]
MAXIMUM = 2147483647
ROW_LIMIT = 512
VERSION = re.search(r'Version="([0-9]+\.[0-9]+\.[0-9]+)"',
    (ROOT / 'mod/scripts/!mods_preload/mod_old_exchange.nut').read_text(encoding='utf-8')).group(1)
SAVE_SCHEMA = int(re.search(r'\bSchema=(\d+)', (ROOT / 'mod/old_exchange/core.nut').read_text(encoding='utf-8')).group(1))
MANIFEST = None  # Every CLI operation supplies its exact current normal-build manifest.
OBSERVER = ROOT / 'tests/agent_bridge/economy_observer.nut'


def require(value, message):
    if not value:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(',', ':'), ensure_ascii=True).encode()


def manifest_bytes(raw):
    # The historical working copy used CRLF, while its immutable Git blob is
    # LF. Normalize only line endings; retain every JSON field and payload hash.
    return raw.replace(b'\r\n', b'\n')


def shape(value, keys):
    require(type(value) is dict and set(value) == set(keys), 'Unknown or missing fields')


def number(value, minimum=0, maximum=MAXIMUM):
    require(type(value) is int and minimum <= value <= maximum, 'Invalid bounded integer')


def boolean(value):
    require(type(value) is bool, 'Invalid boolean')


def choice(value, values):
    require(type(value) is str and value in values, 'Unknown observation choice')


def label(value):
    require(type(value) is str and re.fullmatch(r'[a-z][a-z0-9_-]{0,47}', value), 'Use a short anonymous label')


def sha(value):
    require(type(value) is str and re.fullmatch(r'[0-9a-f]{64}', value), 'Expected a SHA256, not a path or payload')


def unique_pairs(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, 'Duplicate JSON key')
        result[key] = value
    return result


def read_json(path, limit=1048576):
    require(path.stat().st_size <= limit, 'Observation file exceeds its bound')
    return json.loads(path.read_text(encoding='utf-8-sig'), object_pairs_hook=unique_pairs,
                      parse_constant=lambda value: require(False, 'Nonfinite JSON number'))


def binding():
    require(SAVE_SCHEMA == 8, 'This observer contract supports schema 8 only')
    require(MANIFEST is not None, 'Supply the current normal-build --manifest explicitly')
    manifest = read_json(MANIFEST)
    normalized = manifest_bytes(MANIFEST.read_bytes())
    require(manifest['version'] == VERSION, 'Manifest does not match the current runtime version')
    sources = {p.relative_to(ROOT).as_posix(): digest(p.read_bytes())
               for p in (ROOT / 'mod').rglob('*') if p.is_file()}
    expected = {row['source']: row['source_sha256'] for row in manifest['files']}
    require(sources == expected, 'Runtime differs from the frozen current package')
    return {'version': VERSION, 'save_schema': SAVE_SCHEMA, 'api': 1,
            'package_sha256': manifest['sha256'], 'runtime_file_count': len(sources),
            'runtime_sources_sha256': digest(canonical(sources)),
            'manifest_sha256': digest(normalized),
            'manifest_byte_encoding': 'UTF-8 JSON; CRLF normalized to LF, otherwise exact',
            'observer_sha256': digest(OBSERVER.read_bytes()),
            'recorder_sha256': digest(Path(__file__).read_bytes())}


def new_journal(campaign, package):
    label(campaign)
    current = binding()
    require(digest(package.read_bytes()) == current['package_sha256'], 'Wrong normal package')
    manifest = read_json(MANIFEST)
    with zipfile.ZipFile(package) as archive:
        require(archive.testzip() is None, 'Damaged normal package')
        require(len(archive.namelist()) == len(manifest['files']), 'Duplicate or extra ZIP entries')
        require(set(archive.namelist()) == {r['path'] for r in manifest['files']}, 'Wrong package payload')
        require(all(digest(archive.read(r['path'])) == r['sha256'] for r in manifest['files']), 'Changed package payload')
    return {'schema': 1, 'kind': 'read_only_economy_observations', 'campaign': campaign,
            'binding': current, 'rows': []}


def snapshot(s):
    shape(s, ('schema', 'version', 'save_schema', 'day', 'revision', 'intro_paid', 'visit',
              'opened', 'expires', 'next_visit', 'broker_due', 'balance', 'earned', 'spent',
              'broker', 'job', 'offers', 'receipts'))
    require(type(s['schema']) is int and s['schema'] == 1 and s['version'] == VERSION
            and type(s['save_schema']) is int and s['save_schema'] == SAVE_SCHEMA, 'Unsupported native export')
    for key in ('day', 'revision', 'visit', 'opened', 'expires', 'next_visit', 'broker_due', 'balance', 'earned', 'spent'):
        number(s[key], 1 if key == 'day' else 0)
    boolean(s['intro_paid'])
    require(s['earned'] - s['spent'] == s['balance'], 'Inconsistent wallet')
    choice(s['broker'], ('none', 'factor', 'wayfinder'))
    if s['visit'] == 0:
        require(s['broker'] == 'none' and s['opened'] == s['expires'] == s['next_visit'] == 0, 'Invalid pre-visit state')
    else:
        require(s['intro_paid'] and s['opened'] <= s['day'] and s['expires'] == s['opened'] + 5
                and s['next_visit'] == s['opened'] + 18, 'Invalid saved visit timing')
        require(s['broker'] == ('factor' if s['visit'] % 2 else 'wayfinder'), 'Invalid broker sequence')
    j = s['job']
    shape(j, ('id', 'kind', 'status', 'taken_visit', 'deadline', 'target', 'proof_day', 'proof_result', 'cleanup_pending', 'collection'))
    for key in ('id', 'taken_visit', 'deadline', 'target', 'proof_day'):
        number(j[key])
    choice(j['kind'], ('recovery', 'dispatch', 'verification', 'collection'))
    choice(j['proof_result'], ('', 'occupied'))
    boolean(j['cleanup_pending'])
    require(j['kind'] in ('verification', 'collection') or (j['target'] == 0 and j['proof_day'] == 0 and not j['proof_result'] and not j['cleanup_pending']), 'Orphaned verification observation')
    choice(j['status'], ('none', 'active', 'won', 'failed', 'expired', 'abandoned', 'spawning', 'blocked'))
    require(j['taken_visit'] <= s['visit'] and (j['id'] != 0 or j['status'] == 'none'), 'Invalid job observation')
    if j['kind'] == 'verification':
        require(j['id'] > 0 and j['target'] > 0 and j['taken_visit'] > 0 and j['deadline'] > 0,
                'Incomplete verification identity')
        require((j['proof_result'] == '' and j['proof_day'] == 0)
                or (j['proof_result'] == 'occupied' and max(1, j['deadline'] - 7) <= j['proof_day']
                    < j['deadline'] and j['proof_day'] <= s['day']), 'Invalid verification proof date')
        require(j['status'] not in ('none',) and (j['status'] != 'won' or j['proof_result'] == 'occupied')
                and (j['status'] not in ('active', 'spawning', 'blocked') or j['cleanup_pending']),
                'Invalid verification lifecycle')
    c = j['collection']
    shape(c, ('plan', 'stage', 'pickup', 'return_town', 'intent', 'reason'))
    choice(c['plan'], ('', 'onward', 'carry'))
    choice(c['stage'], ('', 'awaiting_pickup', 'collecting', 'carried', 'returning'))
    choice(c['intent'], ('', 'collecting', 'returning', 'cleanup'))
    choice(c['reason'], ('', 'failed', 'expired', 'abandoned'))
    number(c['pickup'])
    number(c['return_town'])
    if j['kind'] != 'collection':
        require(c == {'plan': '', 'stage': '', 'pickup': 0, 'return_town': 0, 'intent': '', 'reason': ''}, 'Orphaned collection observation')
    else:
        require(j['id'] > 0 and j['taken_visit'] > 0 and j['deadline'] > 0 and j['status'] != 'none'
                and j['target'] == j['proof_day'] == 0 and not j['proof_result'], 'Invalid collection identity')
        live = j['status'] in ('active', 'spawning', 'blocked')
        if live:
            require(c['plan'] in ('onward', 'carry') and c['pickup'] > 0 and c['return_town'] > 0
                    and c['pickup'] != c['return_town'], 'Incomplete live collection')
        else:
            require(not c['stage'] and not c['intent'] and not j['cleanup_pending'], 'Closed collection retains an effect')
        require(j['status'] != 'active' or bool(c['stage']), 'Active collection needs a stage')
        require(c['plan'] != 'onward' or c['stage'] in ('', 'awaiting_pickup'), 'Invalid onward stage')
        require((c['intent'] == 'cleanup') == j['cleanup_pending'], 'Invalid collection cleanup obligation')
        require(bool(c['reason']) == (c['intent'] == 'cleanup'), 'Invalid collection cleanup reason')
        for intent in ('collecting', 'returning'):
            if c['intent'] == intent:
                require(c['plan'] == 'carry' and c['stage'] == intent, 'Invalid carry intent')
            if c['stage'] == intent:
                require(c['intent'] == intent, 'Missing carry intent')
    require(type(s['offers']) is list and len(s['offers']) <= 9, 'Too many offers')
    seen = set()
    for row in s['offers']:
        shape(row, ('key', 'channel', 'kind', 'price', 'status'))
        require(type(row['key']) is str and re.fullmatch(r'[a-z][a-z0-9_.:-]{0,96}', row['key']), 'Invalid semantic offer ID')
        choice(row['channel'], ('service', 'goods'))
        choice(row['kind'], ('item', 'survey', 'cache', 'refit', 'weapon', 'attachment', 'tool', 'preparation', 'special'))
        number(row['price'], 1, 8)
        choice(row['status'], ('open', 'pending', 'sold', 'blocked', 'unavailable'))
        token = (row['channel'], row['key'])
        require(token not in seen, 'Duplicate offer')
        seen.add(token)
    require(type(s['receipts']) is list and len(s['receipts']) <= 8, 'Too many receipt rows')
    for row in s['receipts']:
        shape(row, ('amount', 'incoming', 'day'))
        number(row['amount'], 1)
        number(row['day'], 1, s['day'])
        boolean(row['incoming'])


def observation(row, campaign):
    shape(row, ('schema', 'id', 'parent', 'campaign', 'checkpoint_sha256', 'evidence_sha256',
                'event', 'provenance', 'snapshot', 'decisions', 'activities', 'travel_days'))
    require(type(row['schema']) is int and row['schema'] == 1, 'Unsupported observation')
    label(row['id'])
    label(row['campaign'])
    require(row['campaign'] == campaign, 'Different campaign')
    if row['parent'] is not None:
        label(row['parent'])
    sha(row['checkpoint_sha256'])
    sha(row['evidence_sha256'])
    choice(row['event'], ('snapshot', 'visit_opened', 'missed_meeting'))
    p = row['provenance']
    shape(p, ('origin', 'calendar', 'visit_selection', 'setup'))
    choice(p['origin'], ('native_export', 'fixture', 'unknown'))
    choice(p['calendar'], ('native', 'accelerated', 'unknown'))
    choice(p['visit_selection'], ('none', 'native_scheduler', 'supplied', 'unknown'))
    require(type(p['setup']) is list and len(p['setup']) <= 8 and all(type(v) is str for v in p['setup'])
            and len(set(p['setup'])) == len(p['setup']), 'Invalid setup labels')
    for kind in p['setup']:
        choice(kind, ('calendar', 'resources', 'route', 'combat', 'appointment', 'introduction', 'discovery', 'other'))
    snapshot(row['snapshot'])
    if row['event'] == 'visit_opened':
        require(row['snapshot']['visit'] > 0 and row['snapshot']['opened'] == row['snapshot']['day'], 'Capture a visit on its opening day')
    else:
        require(p['visit_selection'] == 'none', 'Only a newly observed visit has a selection source')
    if row['event'] == 'missed_meeting':
        require(row['snapshot']['visit'] > 0 and row['snapshot']['day'] >= row['snapshot']['expires'], 'Meeting has not expired')
    require(type(row['decisions']) is list and len(row['decisions']) <= 9, 'Too many decisions')
    offers = {(o['channel'], o['key']): o for o in row['snapshot']['offers']}
    seen = set()
    for item in row['decisions']:
        shape(item, ('channel', 'key', 'decision', 'reason'))
        token = (item['channel'], item['key'])
        require(token in offers and token not in seen, 'Decision lacks an exact saved offer')
        seen.add(token)
        choice(item['decision'], ('bought', 'passed', 'saving'))
        choice(item['reason'], ('useful', 'not_useful', 'save_for_design', 'unaffordable', 'full_stash'))
        require(item['decision'] != 'bought' or offers[token]['status'] == 'sold', 'Purchase not observed in saved stock')
    require(type(row['activities']) is list and len(row['activities']) <= 8 and all(type(v) is str for v in row['activities'])
            and len(set(row['activities'])) == len(row['activities']), 'Invalid activity labels')
    for activity in row['activities']:
        choice(activity, ('job_accepted', 'job_won', 'job_abandoned', 'job_failed', 'purchase', 'passed_stock', 'saved_for_design', 'travel'))
        required = {'job_accepted': ('active',), 'job_won': ('won',),
                    'job_abandoned': ('abandoned',), 'job_failed': ('failed', 'expired', 'blocked')}
        if activity in required:
            require(row['snapshot']['job']['status'] in required[activity], 'Activity contradicts the saved job outcome')
    number(row['travel_days'], 0, 10000)


def validate(journal):
    shape(journal, ('schema', 'kind', 'campaign', 'binding', 'rows'))
    require(type(journal['schema']) is int and journal['schema'] == 1
            and journal['kind'] == 'read_only_economy_observations', 'Unsupported journal')
    label(journal['campaign'])
    require(journal['binding'] == binding(), 'Source/package/observer binding changed')
    require(type(journal['rows']) is list and len(journal['rows']) <= ROW_LIMIT, 'Journal row bound exceeded')
    seen = {}
    for row in journal['rows']:
        observation(row, journal['campaign'])
        require(row['id'] not in seen, 'Duplicate stored row ID')
        if row['parent'] is None:
            require(not seen, 'Only the initial observation may omit a parent')
        else:
            require(row['parent'] in seen, 'Parent must be an earlier retained observation')
            before, now = seen[row['parent']]['snapshot'], row['snapshot']
            require(all(now[k] >= before[k] for k in ('day', 'revision', 'visit', 'earned', 'spent')), 'Rollback requires the earlier parent; do not splice histories')
            require(now['visit'] <= before['visit'] + 1, 'Missed visit exports cannot be reconstructed retrospectively')
            if now['visit'] != before['visit']:
                require(row['event'] == 'visit_opened' and now['opened'] >= (before['next_visit'] or before['broker_due']), 'Visit lacks an observed native transition')
                ancestor = row['parent']
                while ancestor is not None:
                    prior = seen[ancestor]
                    require(row['checkpoint_sha256'] != prior['checkpoint_sha256']
                            and row['evidence_sha256'] != prior['evidence_sha256'], 'A new visit needs distinct checkpoint/export evidence')
                    ancestor = prior['parent']
            else:
                require(row['event'] != 'visit_opened', 'Duplicate visit opening')
                require(all(now[k] == before[k] for k in ('opened', 'expires', 'next_visit', 'broker')), 'Saved visit identity changed')
        seen[row['id']] = row
    return seen


def append(journal, row):
    seen = validate(journal)
    observation(row, journal['campaign'])
    if row['id'] in seen:
        require(canonical(row) == canonical(seen[row['id']]), 'Conflicting repeated observation ID')
        return False
    trial = json.loads(canonical(journal))
    trial['rows'].append(row)
    validate(trial)
    journal['rows'] = trial['rows']
    return True


def analyze(journal, head=None):
    seen = validate(journal)
    require(bool(seen), 'No observations; no natural evidence exists')
    head = head or journal['rows'][-1]['id']
    require(head in seen, 'Unknown observation head')
    path, cursor = [], head
    while cursor is not None:
        path.append(seen[cursor])
        cursor = seen[cursor]['parent']
    path.reverse()
    taints = []
    for row in path:
        p = row['provenance']
        if p['origin'] != 'native_export' or p['calendar'] != 'native' or p['setup']:
            taints.append(digest(canonical(row)))
        elif row['event'] == 'visit_opened' and p['visit_selection'] != 'native_scheduler':
            taints.append(digest(canonical(row)))
    visits = [r['snapshot']['visit'] for r in path if r['event'] == 'visit_opened']
    baseline = path[0]['snapshot']['visit'] == 0 and path[0]['event'] == 'snapshot'
    floor = baseline and not taints and len(visits) >= 3
    states = [r['snapshot'] for r in path]
    decisions = {(r['snapshot']['visit'], d['channel'], d['key'], d['decision'])
                 for r in path for d in r['decisions']}
    return {'schema': 1, 'kind': 'economy_observation_summary', 'binding': journal['binding'],
            'campaign_sha256': digest(journal['campaign'].encode()), 'lineage_rows': len(path),
            'discarded_branch_rows': len(seen) - len(path), 'observed_visit_numbers': visits,
            'pre_visit_baseline': baseline, 'tainted_row_sha256': taints,
            'three_visit_observation_floor_met': floor, 'natural_balance_accepted': False,
            'provenance_requires_operator_review': True,
            'checkpoint_sha256': [r['checkpoint_sha256'] for r in path],
            'evidence_sha256': [r['evidence_sha256'] for r in path],
            'trajectory': [{k: s[k] for k in ('day', 'visit', 'balance', 'earned', 'spent')} for s in states],
            'observed_zero_wallet': any(s['intro_paid'] and s['balance'] == 0 for s in states),
            'activities': sorted({a for r in path for a in r['activities']}),
            'decision_counts': {name: sum(d[3] == name for d in decisions) for name in ('bought', 'passed', 'saving')},
            'missed_meeting_observations': sum(r['event'] == 'missed_meeting' for r in path),
            'travel_days_reported': sum(r['travel_days'] for r in path),
            'limits': ['Only the selected checkpoint lineage counts; branches are never pooled.',
                       'Native provenance is supplied by the operator, not independently certified by this offline tool.',
                       'Three visits are an observation floor, not balance, natural scheduling, combat or human acceptance.',
                       'The eight-row receipt ring is not a complete reconstructed financial ledger.']}


def private_output(path):
    path = path.resolve()
    require(path.is_relative_to((ROOT / 'artifacts').resolve()), 'Outputs must stay in owning artifacts/')
    path.parent.mkdir(parents=True, exist_ok=True)
    return path


def write(path, value, fresh=False):
    path = private_output(path)
    require(not fresh or not path.exists(), 'Preserve the existing output; choose a fresh path')
    payload = json.dumps(value, indent=2, sort_keys=True) + '\n'
    require(len(payload.encode('utf-8')) <= 1048576, 'Journal/output byte bound exceeded; preserve and start a separately reviewed run')
    temporary = path.with_name(path.name + '.' + uuid.uuid4().hex + '.tmp')
    with temporary.open('x', encoding='utf-8', newline='\n') as stream:
        stream.write(payload)
    temporary.replace(path)


def main():
    global MANIFEST
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--manifest', required=True, type=Path, help='Exact current normal build manifest; no historical release fallback')
    commands = parser.add_subparsers(dest='command', required=True)
    init = commands.add_parser('init')
    init.add_argument('--campaign', required=True)
    init.add_argument('--package', required=True, type=Path)
    init.add_argument('--journal', required=True, type=Path)
    record = commands.add_parser('record')
    record.add_argument('--journal', required=True, type=Path)
    record.add_argument('--input', required=True, type=Path)
    report = commands.add_parser('analyze')
    report.add_argument('--journal', required=True, type=Path)
    report.add_argument('--head')
    report.add_argument('--output', required=True, type=Path)
    args = parser.parse_args()
    MANIFEST = args.manifest.resolve()
    try:
        if args.command == 'init':
            write(args.journal, new_journal(args.campaign, args.package), fresh=True)
            print('Created source-bound private journal; no observations or natural acceptance.')
        elif args.command == 'record':
            journal = read_json(private_output(args.journal))
            changed = append(journal, read_json(args.input, 65536))
            if changed:
                write(args.journal, journal)
            print('Recorded one read-only export.' if changed else 'Identical duplicate ignored.')
        else:
            result = analyze(read_json(args.journal), args.head)
            write(args.output, result, fresh=True)
            print(json.dumps({k: result[k] for k in ('lineage_rows', 'observed_visit_numbers',
                  'three_visit_observation_floor_met', 'natural_balance_accepted')}))
    except (ValueError, OSError, KeyError, TypeError, RecursionError, zipfile.BadZipFile) as error:
        parser.exit(2, 'Observation refused: ' + str(error) + '\n')


if __name__ == '__main__':
    main()
