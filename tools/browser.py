"""Local HTTP/Coherent protocol adapter and headless browser acceptance. No game process."""
from pathlib import Path
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
import argparse
import hashlib
import json
import mimetypes
import subprocess
import threading
import zipfile
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tools', required=True, type=Path)
    parser.add_argument('--game-data', required=True, type=Path)
    parser.add_argument('--node', required=True, type=Path)
    parser.add_argument('--playwright-module', required=True, type=Path)
    parser.add_argument('--browser', required=True, type=Path)
    parser.add_argument('--output', required=True, type=Path)
    parser.add_argument('--suite', choices=('browser.js','visual_audit.js','catalogue_05.js','job_copy_06.js','job_failure_061.js','field_report_07.js','audit_072.js','bonded_09.js','minimal_ui_010.js','release_polish_0109.js','button_alignment.js','native_polish_0110.js'), default='browser.js')
    args = parser.parse_args()
    def source_hashes():
        paths = [p for p in (ROOT/'mod').rglob('*') if p.is_file()]
        paths += [ROOT/'tools/browser.py'] + [ROOT/'tests'/name for name in
            ('browser.html','browser_bridge.nut','fixture.nut','refit_fixture.nut',args.suite)]
        if args.suite == 'minimal_ui_010.js':
            paths += [ROOT/'tests'/name for name in ('tooltip_bug_audit.js','final_ui_critic.js','independent_critic_fixes.js')]
        return {p.relative_to(ROOT).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}
    source_before = source_hashes()
    out = args.output.resolve()
    if not out.is_relative_to((ROOT / 'artifacts').resolve()) or out.exists():
        parser.error('Choose a fresh output below this repository artifacts/')
    out.mkdir(parents=True)
    index = {}
    for archive in sorted(args.game_data.glob('data_*.dat')):
        with zipfile.ZipFile(archive) as data:
            for name in data.namelist():
                index[name] = archive
    jquery = next(n for n in index if 'jquery' in n.lower() and n.endswith('.js') and ('min' in n or 'jquery-' in n))
    # The browser uses the actual installed MSU base classes and native assets.
    lock, calls, missing = threading.Lock(), [], []

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *values):
            pass

        def do_GET(self):
            name = unquote(urlsplit(self.path).path).lstrip('/')
            if name == 'favicon.ico':
                self.send_response(204); self.end_headers(); return
            if '..' in Path(name).parts:
                self.send_error(400); return
            if not name:
                path = ROOT / 'tests/browser.html'
            elif name.startswith('mod/'):
                path = ROOT / name
            elif name.startswith('framework/'):
                path = ROOT / 'artifacts/reference' / name
            else:
                path = None
            if name.startswith('gfx/') and (ROOT/'mod'/name).is_file():
                path = ROOT/'mod'/name
            if path and path.is_file():
                data = path.read_bytes()
            else:
                key = jquery if name == 'jquery.js' else name
                # Native fonts.css also uses coui://data/gfx aliases for Cinzel.
                if key.startswith('data/gfx/') and key not in index:
                    key = key[len('data/'):]
                if key not in index:
                    missing.append(name); self.send_error(404); return
                with zipfile.ZipFile(index[key]) as archive:
                    data = archive.read(key)
            mime = mimetypes.guess_type(name or 'index.html')[0] or 'application/octet-stream'
            if name.endswith(('.js','.css')) or not name:
                # Coherent's private resource scheme maps to native game data.
                data = data.replace(b'coui://', (self.server.base + '/').encode())
            self.send_response(200); self.send_header('Content-Type', mime);self.end_headers()
            try:
                self.wfile.write(data)
            except ConnectionError:
                # Rebuilt selectors can cancel obsolete image requests. Missing assets remain recorded.
                pass

        def do_POST(self):
            if self.path != '/rpc':
                self.send_error(404);return
            with lock:
                request = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
                command, data = request['command'], request.get('data', {})
                if command not in ('reset','view','purchase','job','abandon','win','reload','next','expire','away','home','full','targetgone','restore','deliver','wrongtown','longdetails','cache','reports','longreports','destinationgone','bounds','refit','refitdamage','refitnames','refitclear','refitcrowded','refitcrowdednames','refitempty','drain','spawnfail','verification','verifysee','verifyreturn','verifyexpire','collectionquote','collectioncarried','acknowledge'):
                    self.send_error(400);return
                argv = [str(args.tools / 'sq.exe'),str(ROOT/'tests/browser_bridge.nut'),str(ROOT),str(ROOT/'artifacts/reference'),str(out/'state.txt'),command]
                if command in ('purchase','job','abandon','acknowledge'):
                    argv += [str(int(data[k])) for k in ('Epoch','Visit','Revision')]+[str(int(data.get('Index',0)))]
                    argv += [str(data.get('Kind','recovery'))]
                    argv += [str(int(data.get('Donor',0))),str(int(data.get('Recipient',0)))]
                    argv += [str(data.get('Plan','')),str(data.get('Choice',''))]
                result = subprocess.run(argv,capture_output=True,text=True,timeout=20)
                marker = next((line[len('OE_BROWSER:'):] for line in result.stdout.splitlines() if line.startswith('OE_BROWSER:')),None)
                calls.append({'command':command,'request':data,'stdout':result.stdout,'stderr':result.stderr})
                if marker is None:
                    self.send_error(500,result.stderr[:160]);return
                self.send_response(200);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(marker.encode())

    server = ThreadingHTTPServer(('127.0.0.1',0),Handler)
    server.base = 'http://127.0.0.1:'+str(server.server_port)
    thread = threading.Thread(target=server.serve_forever,daemon=True);thread.start()
    config = {'url':server.base,'output':str(out),'browser':str(args.browser),'playwright':str(args.playwright_module)}
    (out/'config.json').write_text(json.dumps(config),encoding='utf-8')
    try:
        result = subprocess.run([str(args.node),str(ROOT/'tests'/args.suite),str(out/'config.json')],capture_output=True,text=True)
        (out/'browser.log').write_text(result.stdout+result.stderr,encoding='utf-8')
    finally:
        server.shutdown();server.server_close()
        (out/'rpc.json').write_text(json.dumps(calls,indent=2),encoding='utf-8')
        (out/'missing-resources.json').write_text(json.dumps(missing,indent=2),encoding='utf-8')
        report_path=out/'report.json'
        if report_path.exists():
            report=json.loads(report_path.read_text(encoding='utf-8'))
            source_after = source_hashes()
            report['source'] = {k:v for k,v in source_after.items() if k.startswith('mod/')}
            report['harness_source'] = {k:v for k,v in source_after.items() if not k.startswith('mod/')}
            report['source_before'] = source_before
            report['source_unchanged'] = source_after == source_before
            report['missing_resources']=missing
            report['suite']=args.suite
            report['passed']=result.returncode==0 and not missing and report['source_unchanged']
            report_path.write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
    print(result.stdout+result.stderr)
    if result.returncode or missing or source_hashes() != source_before:
        print('Missing resources:',missing);raise SystemExit(1)


if __name__ == '__main__':
    main()
