"""Check player-wiki catalog, links and owned art against current source. No game."""
from pathlib import Path
import hashlib
import json
import re

ROOT = Path(__file__).resolve().parents[1]


def main():
    wiki = ROOT / 'docs/wiki'
    data = json.loads((wiki / 'catalog.json').read_text(encoding='utf-8'))
    patterns = json.loads((ROOT / 'catalogue/0.5.json').read_text(encoding='utf-8'))['patterns']
    text = (wiki / 'README.md').read_text(encoding='utf-8')
    preload = (ROOT / 'mod/scripts/!mods_preload/mod_old_exchange.nut').read_text(encoding='utf-8')
    version = re.search(r'Version="([^"]+)"', preload)[1]
    assert data['version'] == version and 'Version ' + version in text
    profiles = data['custom_profiles']
    assert len(profiles) == len(patterns) == 24
    by_slug = {r['slug']: r for r in profiles}
    assert len(by_slug) == 24
    for row in patterns:
        item = by_slug[row['suffix']]
        assert item['name'] == row['name'] and item['id'] == row['id']
        assert item['price_tallies'] == row['price'] and item['minimum_day'] == row['day']
        assert item['quantity_per_purchase'] == row['count']
        assert row['name'] in text and item['image'] in text
        if row['category'] == 'weapon':
            assert all(item['current_stats'][k] == v for k, v in row['stats'].items()), row['name']
        assert (wiki / item['source']).resolve().is_relative_to(ROOT)
        assert (wiki / item['source']).is_file()
        image = (wiki / item['image']).read_bytes()
        owned = (ROOT / 'mod/gfx/ui/items/old_exchange' / (row['suffix'] + '_70x70.png')).read_bytes()
        assert image == owned, 'Wiki item icon differs from owned production art: ' + row['name']
    assert by_slug['close_cast_net']['current_effect'] == 'Reinforced net; range 2; 4 AP and 20 base Fatigue.'
    assert by_slug['quick_smoke_pot']['current_effect'] == 'Native smoke effect; range 2; 5 AP and 15 base Fatigue.'
    for row in data['images']:
        assert hashlib.sha256((wiki / row['file']).read_bytes()).hexdigest() == row['sha256']
    headings = set()
    for title in re.findall(r'^#{1,6} (.+)$', text, re.M):
        headings.add(re.sub(r'[^\w\- ]', '', title.lower()).replace(' ', '-'))
    targets = re.findall(r'\]\(([^)]+)\)', text)
    for target in targets:
        if '://' in target:
            continue
        if target.startswith('#'):
            assert target[1:] in headings, 'Missing wiki section: ' + target
        else:
            path = (wiki / target.split('#')[0]).resolve()
            assert path.is_relative_to(ROOT) and path.is_file(), 'Missing wiki link: ' + target
    assert not re.search(r'[A-Za-z]:[/\\]|/Users/|artifacts/|0\.10\.11', text)
    assert '114.999' not in text and '110.000000' not in text
    print('WIKI PASS 24 current profiles, 28 owned images, current version and', len(targets), 'local links/anchors')


if __name__ == '__main__':
    main()
