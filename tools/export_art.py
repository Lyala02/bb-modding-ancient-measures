"""Deterministic size exports of the retained generated masters; no new art creation."""
from pathlib import Path
from PIL import Image
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
EXPORTS = {
    'broker-master.png': [('gfx/ui/events/oe_broker.png', 210), ('gfx/ui/old_exchange/oe_broker_420.png', 420)],
    'wayfinder-master.png': [('gfx/ui/events/oe_wayfinder.png', 210), ('gfx/ui/old_exchange/oe_wayfinder_420.png', 420)],
    'tally-master.png': [('gfx/ui/icons/oe_tally.png', 28), ('gfx/ui/old_exchange/oe_tally_64.png', 64)],
}


def main():
    records = []
    for master, exports in EXPORTS.items():
        source = ROOT / 'assets-source' / master
        with Image.open(source) as image:
            for name, size in exports:
                output = ROOT / 'mod' / name
                output.parent.mkdir(parents=True, exist_ok=True)
                image.convert('RGBA').resize((size, size), Image.Resampling.LANCZOS).save(output)
                records.append({'path': 'mod/'+name, 'size': [size,size], 'sha256': hashlib.sha256(output.read_bytes()).hexdigest(), 'master': master})
    (ROOT/'assets-source/exports.json').write_text(json.dumps(records,indent=2)+'\n',encoding='utf-8')
    print('Exported', len(records), 'PNG assets; human acceptance pending')


if __name__ == '__main__':
    main()
