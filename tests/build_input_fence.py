"""Exercise the real builder using detached source copies and a fake compiler.

No production file changes, native tool calls, installation or game launch.
Every fixture uses version0.0.0 and is retained below ignored artifacts/.
"""
from pathlib import Path
import argparse
import hashlib
import importlib.util
import json
import re
import shutil
import sys
import zipfile

ROOT=Path(__file__).resolve().parents[1]


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args();out=args.output.resolve()
    if not out.is_relative_to((ROOT/'artifacts').resolve()) or out.exists():
        parser.error('Choose a fresh private directory below artifacts/')
    before={p.relative_to(ROOT).as_posix():sha(p) for p in sorted((ROOT/'mod').rglob('*')) if p.is_file()}
    out.mkdir(parents=True);results=[]
    reference=ROOT/'artifacts/reference'
    catalogue=(ROOT/'mod/old_exchange/catalogue.nut').read_text(encoding='utf-8')
    needed={'manifest.json','vanilla/scripts/config/spawnlist_master.nut'}
    needed.update('vanilla/'+script+'.nut' for script in re.findall(r'"(scripts/items/(?:armor|armor_upgrades)/[^"]+)"',catalogue))
    for mode in ['unchanged','content-during-compile','membership-add','membership-remove','content-after-archive']:
        # Keep the nested native reference paths usable on Windows hosts that
        # still enforce MAX_PATH. The report names each explicit fixture case.
        fixture=out/'f'/str(len(results))
        fixture.mkdir(parents=True);shutil.copytree(ROOT/'mod',fixture/'mod')
        preload=fixture/'mod/scripts/!mods_preload/mod_old_exchange.nut'
        preload.write_bytes(re.sub(rb'Version="\d+\.\d+\.\d+"',b'Version="0.0.0"',preload.read_bytes(),count=1))
        for relative in needed:
            target=fixture/'artifacts/reference'/relative;target.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(reference/relative,target)
        spec=importlib.util.spec_from_file_location('detached_builder_'+mode.replace('-','_'),ROOT/'tools/build.py')
        build=importlib.util.module_from_spec(spec);spec.loader.exec_module(build);build.ROOT=fixture
        mutated=False
        mutation=fixture/'mod/ui/mods/old_exchange/old_exchange.js'

        def fake_compiler(argv):
            nonlocal mutated
            if Path(argv[0]).name=='sq.exe':
                target=Path(argv[argv.index('-o')+1]);target.write_bytes(b'EXPLICIT DETACHED COMPILER OUTPUT; NOT A GAME PACKAGE')
                if not mutated and mode in ['content-during-compile','membership-add','membership-remove']:
                    mutated=True
                    if mode=='content-during-compile':
                        source=fixture/argv[-1];source.write_bytes(source.read_bytes()+b'\n// detached concurrent edit\n')
                    elif mode=='membership-add':
                        (fixture/'mod/ui/mods/old_exchange/added-during-build.css').write_text('/* detached new input */',encoding='utf-8')
                    else:
                        # An unprocessed existing asset disappears. It stays
                        # outside production and is deliberately not restored.
                        mutation.unlink()
            return ''

        build.run=fake_compiler
        original_zip=zipfile.ZipFile

        class LateMutationZip(original_zip):
            def close(self):
                nonlocal mutated
                should_mutate=mode=='content-after-archive' and not mutated and getattr(self,'mode',None)=='r' and getattr(self,'fp',None) is not None
                super().close()
                if should_mutate:
                    mutated=True;mutation.write_bytes(mutation.read_bytes()+b'\n// detached edit after archive verification\n')

        build.zipfile.ZipFile=LateMutationZip
        original_args=sys.argv
        error=None
        try:
            sys.argv=['build.py','--tools','explicit-detached-tools','--output',str(fixture/'artifacts/output')]
            build.main()
        except RuntimeError as exc:
            error=str(exc)
        finally:
            sys.argv=original_args;build.zipfile.ZipFile=original_zip
        manifest=fixture/'artifacts/output/manifest.json'
        if mode=='unchanged':
            assert error is None and manifest.is_file()
            record=json.loads(manifest.read_text(encoding='utf-8'))
            assert record['version']=='0.0.0' and record['runtime_inputs_unchanged'] and len(record['runtime_input_sha256'])==100
            accepted=True
        else:
            assert mutated and error is not None and 'Production input' in error and not manifest.exists(),mode+': '+str(error)
            accepted=False
        results.append({'case':mode,'passed':True,'qualified_manifest_written':accepted,'error':error})
    after={p.relative_to(ROOT).as_posix():sha(p) for p in sorted((ROOT/'mod').rglob('*')) if p.is_file()}
    assert after==before
    report={'status':'build_input_fence_passed','cases':results,'production_runtime_unchanged':True,
            'native_compiler_game_profile_or_Git_operations':False,'fake_outputs_are_only_explicit_detached_version_0_0_0_fixtures':True,
            'source_sha256':{'tools/build.py':sha(ROOT/'tools/build.py'),'tests/build_input_fence.py':sha(Path(__file__))}}
    (out/'report.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({'status':report['status'],'cases':len(results),'production_runtime_unchanged':True}))


if __name__=='__main__':
    main()
