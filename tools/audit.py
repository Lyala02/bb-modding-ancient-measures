"""Match test evidence to current sources and inspect an uninstalled preview ZIP."""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
import zipfile

ROOT=Path(__file__).resolve().parents[1]


def digest(data):
    return hashlib.sha256(data).hexdigest()


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for name in ('offline','browser','build','tools','output'):
        parser.add_argument('--'+name,type=Path,required=True)
    parser.add_argument('--visual',type=Path,help='Optional additional visual/UI audit evidence')
    parser.add_argument('--field-report',type=Path,help='Required new-family browser proof for 0.7 candidates')
    parser.add_argument('--bonded',type=Path,help='Required sealed-case and broker-thread browser proof')
    parser.add_argument('--redesign',action='store_true',help='Use the complete 0.10 visual/controller redesign suite in place of historical prose-layout browser suites')
    args=parser.parse_args()
    out=args.output.resolve()
    if not out.is_relative_to((ROOT/'artifacts').resolve()) or out.exists():
        parser.error('Choose a fresh directory below repository artifacts/')
    out.mkdir(parents=True)
    offline=json.loads((args.offline/'report.json').read_text(encoding='utf-8'))
    browser=json.loads((args.browser/'report.json').read_text(encoding='utf-8'))
    visual=json.loads((args.visual/'report.json').read_text(encoding='utf-8')) if args.visual else None
    field_report=json.loads((args.field_report/'report.json').read_text(encoding='utf-8')) if args.field_report else None
    bonded=json.loads((args.bonded/'report.json').read_text(encoding='utf-8')) if args.bonded else None
    build=json.loads((args.build/'manifest.json').read_text(encoding='utf-8'))
    assert not offline['failures'] and browser['passed'] and not browser['errors']
    if args.redesign:
        assert browser['suite']=='minimal_ui_010.js' and not browser['missing_resources']
        assert set(browser.get('coverage',[]))>={'goods','permissions','field_report','bonded','threads','refit','ledger','scaled_layout'}, 'Incomplete redesign UI coverage'
    current={p.relative_to(ROOT).as_posix():digest(p.read_bytes()) for p in (ROOT/'mod').rglob('*') if p.is_file()}
    assert current==offline['source'], 'Offline evidence is stale'
    assert all(current[p]==h for p,h in browser['source'].items()), 'Browser evidence is stale'
    for candidate in (browser,visual,field_report,bonded):
        if candidate is not None:
            assert candidate.get('source_unchanged',True), 'Browser inputs changed during the run'
            assert all(digest((ROOT/p).read_bytes())==h for p,h in candidate.get('harness_source',{}).items()), 'Browser harness evidence is stale'
    if visual is not None:
        assert visual['passed'] and not visual['errors'] and not visual['failures'] and not visual['missing_resources']
        assert visual['suite']=='visual_audit.js', 'Expected the visual/UI audit suite'
        assert all(current[p]==h for p,h in visual['source'].items()), 'Visual evidence is stale'
    if 'mod/old_exchange/field_report.nut' in current and not args.redesign:
        assert field_report is not None, 'New field-report browser proof is required'
        assert field_report['passed'] and not field_report['errors'] and not field_report['failures'] and not field_report['missing_resources']
        assert field_report['suite']=='field_report_07.js'
        assert all(current[p]==h for p,h in field_report['source'].items()), 'Field-report evidence is stale'
    if 'mod/old_exchange/bonded.nut' in current and not args.redesign:
        assert bonded is not None and bonded['passed'] and bonded['checks'] and not bonded['errors'] and not bonded['missing_resources'], 'Bonded browser proof is required'
        assert bonded['suite']=='bonded_09.js' and bonded['source_unchanged']
        assert all(current[p]==h for p,h in bonded['source'].items()), 'Bonded browser evidence is stale'
    assert current=={r['source']:r['source_sha256'] for r in build['files']}, 'Build is stale'
    package=args.build/build['package']
    assert digest(package.read_bytes())==build['sha256'], 'ZIP hash changed'
    with zipfile.ZipFile(package) as archive:
        assert archive.testzip() is None
        assert set(archive.namelist())=={r['path'] for r in build['files']}
        for row in build['files']:
            name=row['path'];data=archive.read(name)
            assert digest(data)==row['sha256']
            assert name.startswith(('old_exchange/','scripts/','ui/mods/old_exchange/','gfx/ui/')) or name in ('brushes/oe_050.brush','gfx/oe_050.png')
            assert not any(v in name.lower() for v in ('test','debug','reference','driver','native_batch'))
            assert Path(name).suffix in ('.cnut','.js','.css','.png','.brush')
            if name.endswith('.cnut'):
                target=out/'bytecode'/name;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
                decrypted=subprocess.run([str(args.tools/'bbsq.exe'),'-d',str(target)],capture_output=True,text=True)
                assert decrypted.returncode==0 and not decrypted.stderr.strip()
                # Parse every packaged compiled script after decrypting only this copy.
                parsed=subprocess.run([str(args.tools/'nutcracker.exe'),str(target)],capture_output=True,text=True)
                assert parsed.returncode==0 and not parsed.stderr.strip() and parsed.stdout.strip() and not parsed.stdout.startswith('Error')
    receipt={'status':'offline and browser accepted; native gameplay and human review pending',
        'package':build['package'],'package_sha256':build['sha256'],'payload_files':len(build['files']),
        'compiled_scripts':sum(r['path'].endswith('.cnut') for r in build['files']),
        'checks':{'core_and_controller':offline['checks'],'native_script_adapters':offline['integration_checks'],
                  'preload_and_read_api':offline['bootstrap_checks'],'audit_regressions':offline['audit_regressions'],
                  'contacts_delivery_accounts':offline['release02_checks'],
                  'verified_leads_reports':offline['release03_checks'],'browser':len(browser['checks'])},
        'source':current,'game_launched':False,'installed':False,'native_gameplay_tested':False,
        'human_artwork_approved':False}
    if args.redesign:
        receipt['checks']['redesign_browser']=len(browser['checks'])
        receipt['redesign_ui_coverage']=browser['coverage']
    if visual is not None:
        receipt['checks']['visual_and_ui_audit']=len(visual['checks'])
    if field_report is not None:
        receipt['checks']['field_report_ui']=len(field_report['checks'])
    if bonded is not None:
        receipt['checks']['bonded_returns_and_broker_threads']=len(bonded['checks'])
    if 'release04_checks' in offline:
        receipt['checks']['specialist_refitting']=offline['release04_checks']
    receipt['checks']['catalogue_stock_and_examples']=offline.get('catalogue_and_stock_checks',{})
    (out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({k:v for k,v in receipt.items() if k!='source'},indent=2))


if __name__=='__main__':
    main()
