"""Read native archives into private local research inputs. Never deploy or launch."""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--game-data', required=True, type=Path)
    parser.add_argument('--tools', required=True, type=Path)
    args = parser.parse_args()
    output = ROOT / 'artifacts/reference'
    output.mkdir(parents=True, exist_ok=True)
    wanted = {
        'scripts/states/world_state', 'scripts/states/tactical_state',
        'scripts/entity/world/world_entity', 'scripts/entity/world/location',
        'scripts/entity/world/party', 'scripts/entity/world/entity_manager',
        'scripts/events/event', 'scripts/events/event_manager',
        'scripts/events/events/travelling_monk_event', 'scripts/items/stash_container',
        'scripts/items/item', 'scripts/factions/faction_manager', 'scripts/factions/faction',
        'scripts/ai/world/world_controller', 'scripts/ai/world/orders/roam_order',
        'scripts/ai/world/orders/wait_order', 'scripts/tools/tag_collection',
        'scripts/ui/screens/world/world_screen', 'scripts/ui/screens/world/world_event_screen',
        'scripts/root_state', 'scripts/config/spawnlist_master',
        'scripts/entity/world/locations/bandit_camp_location',
        'scripts/events/events/shady_character_offers_map_event',
        'scripts/items/weapons/arming_sword', 'scripts/items/weapons/fighting_spear',
        'scripts/items/shields/heater_shield', 'scripts/items/tools/throwing_net',
        'scripts/items/accessory/bandage_item', 'scripts/items/accessory/antidote_item',
        'scripts/ui/global/menu_stack',
        'scripts/config/world', 'scripts/config/world_entity_common',
        'scripts/contracts/contracts/return_item_contract',
        'scripts/contracts/contracts/drive_away_bandits_contract',
        'scripts/entity/tactical/actor', 'scripts/entity/world/player_party',
        'scripts/ui/screens/world/world_town_screen', 'scripts/entity/world/settlement',
        'scripts/items/weapons/pike', 'scripts/items/weapons/light_crossbow',
        'scripts/items/weapons/weapon', 'scripts/items/shields/kite_shield', 'scripts/items/shields/shield',
        'scripts/tools/weak_table_ref', 'scripts/config/items',
        'scripts/items/armor/armor', 'scripts/items/armor/basic_mail_shirt',
        'scripts/items/armor/mail_shirt', 'scripts/items/armor/mail_hauberk',
        'scripts/items/armor/reinforced_mail_hauberk', 'scripts/items/armor/coat_of_scales', 'scripts/items/armor/coat_of_plates',
        'scripts/items/armor_upgrades/armor_upgrade', 'scripts/items/armor_upgrades/leather_neckguard_upgrade',
        'scripts/items/armor_upgrades/mail_patch_upgrade', 'scripts/items/armor_upgrades/metal_plating_upgrade',
        'scripts/items/armor_upgrades/joint_cover_upgrade', 'scripts/items/armor_upgrades/additional_padding_upgrade',
        'scripts/items/armor_upgrades/bone_platings_upgrade', 'scripts/retinue/followers/blacksmith_follower',
        'scripts/entity/world/settlements/buildings/taxidermist_building',
        'scripts/ui/screens/world/modules/world_town_screen/town_taxidermist_dialog_module',
    }
    catalogue=json.loads((ROOT/'catalogue/0.5.json').read_text(encoding='utf-8'))
    wanted.update(row['base'] for row in catalogue['patterns'] if 'base' in row)
    wanted.update({
        'scripts/skills/skill','scripts/skills/skill_container','scripts/skills/actives/thrust',
        'scripts/skills/actives/aimed_shot','scripts/skills/actives/quick_shot','scripts/skills/actives/puncture','scripts/skills/actives/knock_out',
        'scripts/skills/actives/throw_net','scripts/skills/actives/throw_smoke_bomb_skill',
        'scripts/entity/world/settlements/buildings/alchemist_building',
        'scripts/items/accessory/lionheart_potion_item','scripts/items/accessory/cat_potion_item',
        'scripts/items/accessory/iron_will_potion_item','scripts/items/accessory/night_vision_elixir_item',
        'scripts/items/accessory/recovery_potion_item','scripts/items/accessory/accessory','scripts/items/weapons/hand_axe',
        'scripts/skills/actives/slash','scripts/skills/actives/riposte','scripts/skills/actives/chop','scripts/skills/actives/hammer',
        'scripts/skills/actives/crush_armor','scripts/skills/actives/throw_javelin','scripts/skills/actives/split_shield',
        'scripts/skills/effects/riposte_effect','scripts/config/tactical_entity_common','scripts/items/item_container',
        'scripts/entity/tactical/player','scripts/skills/perks/perk_mastery_mace','scripts/skills/perks/perk_mastery_dagger','scripts/skills/perks/perk_mastery_bow',
        'scripts/ui/screens/character/character_screen','scripts/camera/tactical_camera_director'})
    found, index, resources = {}, {}, {}
    archives = sorted(args.game_data.glob('data_*.dat'))
    if not archives:
        raise ValueError('No native archives found')
    for archive in archives:
        with zipfile.ZipFile(archive) as data:
            for name in data.namelist():
                index[name] = archive.name
                # Private constructor evidence for the curated native-ID allowlist; never bundled.
                if name.startswith('scripts/items/') and '/named/' in name and name.endswith('.cnut'):
                    wanted.add(name[:-5])
                if name.endswith('.cnut') and name[:-5] in wanted:
                    found[name] = (archive.name, data.read(name))
                if name.startswith('scripts/items/') and name.endswith('.cnut'):
                    resources[name] = archive.name
    records = []
    for name, (archive, raw) in sorted(found.items()):
        target = output / 'vanilla' / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(raw)
        subprocess.run([str(args.tools / 'bbsq.exe'), '-d', str(target)], check=True, capture_output=True)
        result = subprocess.run([str(args.tools / 'nutcracker.exe'), str(target)], check=True, capture_output=True)
        source = result.stdout.decode('utf-8').replace('\r', '')
        if not source.strip() or source.startswith('Error'):
            raise ValueError('Invalid decompilation: ' + name)
        target.with_suffix('.nut').write_text(source, encoding='utf-8')
        records.append({'script': name, 'archive': archive, 'sha256': hashlib.sha256(raw).hexdigest()})
    for archive in sorted(args.game_data.glob('*.zip')):
        with zipfile.ZipFile(archive) as data:
            for name in data.namelist():
                if name.endswith('/') or '..' in Path(name).parts:
                    continue
                if name.startswith(('msu/', 'modern_hooks/', 'scripts/mods/msu/', 'ui/mods/msu/')) and name.endswith(('.nut', '.js', '.css')):
                    target = output / 'framework' / name
                    target.parent.mkdir(parents=True, exist_ok=True)
                    target.write_bytes(data.read(name))
    (output / 'manifest.json').write_text(json.dumps({'native': records, 'missing': sorted(wanted - {n[:-5] for n in found}), 'resource_index': index}, indent=2), encoding='utf-8')
    print('Private references extracted:', len(records), 'native scripts; no game operations')


if __name__ == '__main__':
    main()
