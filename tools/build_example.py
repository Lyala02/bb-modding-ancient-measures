"""Build one optional example/review companion below artifacts; never installs or launches."""
from pathlib import Path
import argparse,hashlib,json,subprocess,zipfile
ROOT=Path(__file__).resolve().parents[1]
def main():
    p=argparse.ArgumentParser();p.add_argument('--example',choices=['handaxe','armory','orders','review'],required=True);p.add_argument('--tools',type=Path,required=True);p.add_argument('--output',type=Path,required=True);args=p.parse_args()
    out=args.output.resolve();source=ROOT/'modder/examples'/args.example
    if not out.is_relative_to(ROOT/'artifacts') or out.exists():p.error('Choose a fresh directory below repository artifacts/')
    out.mkdir(parents=True);rows=[]
    for file in sorted(source.rglob('*.nut')):
        target=(out/'payload'/file.relative_to(source)).with_suffix('.cnut');target.parent.mkdir(parents=True,exist_ok=True)
        for command in [[args.tools/'sq.exe','-c','-o',target,file.relative_to(ROOT)],[args.tools/'bbsq.exe','-e',target]]:
            run=subprocess.run(list(map(str,command)),cwd=ROOT,capture_output=True,text=True)
            if run.returncode or run.stderr.strip():raise ValueError(run.stdout+run.stderr)
        rows.append(dict(source=file.relative_to(ROOT).as_posix(),source_sha256=hashlib.sha256(file.read_bytes()).hexdigest(),path=target.relative_to(out/'payload').as_posix(),sha256=hashlib.sha256(target.read_bytes()).hexdigest()))
    if not rows:raise ValueError('No optional mod sources')
    package=out/('mod_exchange_'+args.example+'_example.zip')
    with zipfile.ZipFile(package,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for row in rows:
            info=zipfile.ZipInfo(row['path'],date_time=(1980,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=0o644<<16
            z.writestr(info,(out/'payload'/row['path']).read_bytes(),compresslevel=9)
    result=dict(example=args.example,package=package.name,sha256=hashlib.sha256(package.read_bytes()).hexdigest(),files=rows,installed=False,native_gameplay_tested=False)
    (out/'manifest.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8');print(package);print(result['sha256'])
if __name__=='__main__':main()
