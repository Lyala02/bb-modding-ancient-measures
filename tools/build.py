"""Build the current mod ZIP below artifacts/. Never installs or launches the game."""
from pathlib import Path
import argparse
import hashlib
import json
import re
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def source_snapshot():
    """Bind file membership and bytes, including assets, for this one build."""
    return {p.relative_to(ROOT).as_posix(): sha(p)
            for p in sorted((ROOT/'mod').rglob('*')) if p.is_file()}


def require_unchanged(snapshot):
    if source_snapshot()!=snapshot:
        raise RuntimeError('Production inputs changed during the build; use a fresh output directory')


def run(argv):
    result = subprocess.run(list(map(str,argv)),cwd=ROOT,capture_output=True,text=True)
    if result.returncode or result.stderr.strip():
        raise RuntimeError(result.stdout+result.stderr)
    return result.stdout


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tools',type=Path,required=True)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args()
    out=args.output.resolve()
    if not out.is_relative_to((ROOT/'artifacts').resolve()) or out.exists():
        parser.error('Choose a fresh directory below repository artifacts/')
    out.mkdir(parents=True)
    snapshot=source_snapshot()
    files=[ROOT/name for name in snapshot]
    if any(p.suffix not in ('.nut','.js','.css','.png','.brush') for p in files):
        raise ValueError('Unexpected production payload')
    # Validate every literal native/owned image and native item dependency.
    index=json.loads((ROOT/'artifacts/reference/manifest.json').read_text())['resource_index']
    dependencies=set()
    # Both native shield constructors randomize appearance; verify every saved variant's icon.
    for style,variants in [('heater',range(1,12)),('kite',range(10))]:
        dependencies.update(f'ui/items/shields/icon_{style}_shield_{v:02d}.png' for v in variants)
    # Refitting displays existing native armor appearances, including every constructor variant.
    catalogue=(ROOT/'mod/old_exchange/catalogue.nut').read_text(encoding='utf-8')
    for script in re.findall(r'\["armor\.body\.[^"]+","(scripts/items/armor/[^"]+)"\]',catalogue):
        native=(ROOT/'artifacts/reference/vanilla'/script).with_suffix('.nut').read_text(encoding='utf-8')
        variants={int(v) for v in re.findall(r'this\.m\.Variant = (\d+);',native)}
        if 'this.m.Variant = variants[' in native:
            values=re.search(r'local variants = \[(.*?)\];',native,re.S)
            if not values:
                raise ValueError('Unverified native armor variants: '+script)
            variants.update(map(int,re.findall(r'\d+',values[1])))
        if not variants or 'this.m.VariantString =' in native or 'function updateVariant' in native:
            raise ValueError('Unverified native armor icon layout: '+script)
        dependencies.update(f'ui/items/armor/icon_body_armor_{v:02d}.png' for v in variants)
    for script in re.findall(r'"armor_upgrade\.[^"]+","(scripts/items/armor_upgrades/[^"]+)"',catalogue):
        native=(ROOT/'artifacts/reference/vanilla'/script).with_suffix('.nut').read_text(encoding='utf-8')
        icons=re.findall(r'this\.m\.(?:Icon|OverlayIcon) = "([^"]+)";',native)
        if len(icons)!=2:
            raise ValueError('Unverified native attachment icons: '+script)
        dependencies.update('ui/items/'+icon for icon in icons)
    for source in files:
        if source.suffix not in ('.nut','.js','.css'):
            continue
        text=source.read_text(encoding='utf-8')
        dependencies.update(re.findall(r'(?:coui://)?((?:gfx/)?ui/[^\s\"\'<>\[\]]+\.png)',text))
        dependencies.update(s+'.cnut' for s in re.findall(r'\"(scripts/items/[^\"]+)\"',text))
    for name in sorted(dependencies):
        key=name if name.startswith(('gfx/','scripts/')) else 'gfx/'+name
        if key not in index and not (ROOT/'mod'/key).is_file() and not (key.endswith('.cnut') and (ROOT/'mod'/key).with_suffix('.nut').is_file()):
            raise ValueError('Missing referenced asset: '+key)
    # Characterize the native unit fields and sprite used by the owned escort.
    native=(ROOT/'artifacts/reference/vanilla/scripts/config/spawnlist_master.nut').read_text(encoding='utf-8')
    for unit in ('BanditThug','BanditRaider'):
        block=re.search(r'\b'+unit+r' = \{(.*?)\n\t\}',native,re.S)[1]
        for field in ('ID','Variant','Strength','Row','Script'):
            if not re.search(r'\b'+field+r' = ',block):
                raise ValueError('Native troop layout changed: '+unit+'.'+field)
    rows=[]
    for source in files:
        relative_name=source.relative_to(ROOT).as_posix()
        if not source.is_file() or sha(source)!=snapshot[relative_name]:
            raise RuntimeError('Production input changed before packaging: '+relative_name)
        relative=source.relative_to(ROOT/'mod')
        target=out/'payload'/relative
        target.parent.mkdir(parents=True,exist_ok=True)
        if source.suffix=='.nut':
            target=target.with_suffix('.cnut')
            run([args.tools/'sq.exe','-c','-o',target,source.relative_to(ROOT)])
            run([args.tools/'bbsq.exe','-e',target])
        else:
            target.write_bytes(source.read_bytes())
        if not source.is_file() or sha(source)!=snapshot[relative_name]:
            raise RuntimeError('Production input changed while packaging: '+relative_name)
        rows.append({'source':relative_name,'source_sha256':snapshot[relative_name],'path':target.relative_to(out/'payload').as_posix(),'sha256':sha(target)})
    require_unchanged(snapshot)
    # Private engine extracts, tests, masters, and documentation cannot enter ZIP.
    preload=(ROOT/'mod/scripts/!mods_preload/mod_old_exchange.nut').read_text(encoding='utf-8')
    version=re.search(r'Version="(\d+\.\d+\.\d+)"',preload)[1]
    package=out/('mod_old_exchange_'+version.replace('.','_')+'.zip')
    with zipfile.ZipFile(package,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as archive:
        for row in rows:
            info=zipfile.ZipInfo(row['path'],date_time=(1980,1,1,0,0,0))
            info.compress_type=zipfile.ZIP_DEFLATED
            info.external_attr=0o644<<16
            archive.writestr(info,(out/'payload'/row['path']).read_bytes(),compresslevel=9)
    with zipfile.ZipFile(package) as archive:
        if archive.testzip() is not None or sorted(archive.namelist())!=sorted(r['path'] for r in rows):
            raise ValueError('Package integrity failure')
    require_unchanged(snapshot)
    manifest={'version':version,'status':'current_mod_tree',
              'package':package.name,'sha256':sha(package),'files':rows,'verified_dependencies':sorted(dependencies),
              'runtime_input_sha256':snapshot,'runtime_inputs_unchanged':True,
              'game_launched':False,'installed':False}
    (out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')
    print(package)
    print('Payload:',len(rows),'files; SHA256:',manifest['sha256'])


if __name__=='__main__':
    main()
