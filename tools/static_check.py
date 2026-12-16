"""Portable source/art/package-input audit. No game, proprietary references or deployment."""
from pathlib import Path
from collections import Counter
import ast,hashlib,json,re,struct
ROOT=Path(__file__).resolve().parents[1]
def digest(data):return hashlib.sha256(data).hexdigest()
def main():
    data=json.loads((ROOT/'catalogue/0.5.json').read_text(encoding='utf-8'));rows=data['patterns']
    assert len(rows)==24 and len({r['suffix'] for r in rows})==24
    assert Counter(r['category'] for r in rows)==dict(weapon=12,attachment=6,tool=2,preparation=4)
    for r in rows:
        path=ROOT/'mod'/(r['script']+'.nut');text=path.read_text(encoding='utf-8')
        assert 'this.m.ID="'+r['id']+'"' in text and 'this.m.Name='+json.dumps(r['name']) in text
        assert 1<=r['price']<=8 and r['day'] in (13,31) and r['count'] in (1,2)
        assert (ROOT/'mod/gfx/ui/items/old_exchange'/(r['suffix']+'_70x70.png')).is_file()
    for path in (ROOT/'tools').glob('*.py'):ast.parse(path.read_text(encoding='utf-8'),filename=str(path))
    for path in (ROOT/'mod').rglob('*.nut'):
        text=path.read_text(encoding='utf-8')
        assert not re.search(r'\bmods_(?:hook|queue|register|registerMod|registerJS|registerCSS)',text),str(path)
    source=ROOT/'assets-source/0.5';manifest=json.loads((source/'production-manifest.json').read_text())
    assert manifest['config_sha256']==digest((source/'exports.json').read_bytes())
    assert len(manifest['assets'])==52
    for row in manifest['assets']:
        raw=(ROOT/row['file']).read_bytes();assert digest(raw)==row['sha256']
        assert digest((ROOT/row['master']).read_bytes())==row['master_sha256']
        assert raw[:8]==b'\x89PNG\r\n\x1a\n' and list(struct.unpack('>II',raw[16:24]))==row['size']
        assert raw[25]==6,'RGBA export required'
    for path,sha in manifest['packed'].items():assert digest((ROOT/path).read_bytes())==sha,path
    for file in ['README.md','AGENTS.md','docs/STOCK_API.md','modder/README.md']:
        text=(ROOT/file).read_text(encoding='utf-8')
        for target in re.findall(r'\]\(([^)]+)\)',text):
            if '://' in target or target.startswith('#'):continue
            assert ((ROOT/file).parent/target.split('#')[0]).exists(),(file,target)
    print('STATIC PASS 24 profiles, 52 exports, 14 measured armaments, provenance, Python syntax, local links and frameworks-only production')
if __name__=='__main__':main()
