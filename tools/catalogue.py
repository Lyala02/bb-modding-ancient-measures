"""Owned catalogue source and deterministic Squirrel constructors. Never installs."""
from pathlib import Path
import argparse,json
ROOT=Path(__file__).resolve().parents[1]
W=[
('narrowblade',"Factor's Narrowblade",'arming_sword',3,13,dict(RegularDamage=35,RegularDamageMax=40,DirectDamageMult=.25,StaminaModifier=-5),'A narrow blade made for finding the gaps in mail. Light in the hand, it gives up some weight in the cut.'),
('cartmans_hanger',"Cartman's Hanger",'falchion',2,13,dict(RegularDamage=35,RegularDamageMax=40,ArmorDamageMult=.9,DirectDamageMult=.15),'A thick-backed hanger carried beneath a wagon seat. Its edge bites into armor rather better than the man behind it.'),
('longpoint_spear','Longpoint Spear','fighting_spear',3,31,dict(RegularDamage=30,RegularDamageMax=35),'A slim spearhead fitted to a carefully straightened shaft. Placing the point is easy enough; keeping it steady takes work.'),
('watch_hook',"Watchman's Hook",'billhook',4,31,dict(RegularDamage=55,RegularDamageMax=75,StaminaModifier=-12),'A shortened bill with a heavy hook and a stout crosspiece. It is easier to keep between oneself and trouble, though it strikes with less force.'),
('narrowbit_axe','Narrowbit Axe','fighting_axe',4,31,dict(RegularDamage=35,RegularDamageMax=50,DirectDamageMult=.35,ArmorDamageMult=1.15),'A narrow axe with a long, keen beard. It finds flesh through broken mail, but lacks the broad bite of a fighting axe.'),
('rivet_hammer','Rivet Hammer','warhammer',4,31,dict(RegularDamage=25,RegularDamageMax=35,ArmorDamageMult=3.0,DirectDamageMult=.4),'An armorer\'s heavy striking face, set opposite a short beak. Good for spoiling plate; less good for reaching what lies beneath it.'),
('counterweight_mace','Counterweight Mace','winged_mace',4,31,dict(RegularDamage=35,RegularDamageMax=50,StaminaModifier=-8),'A small weight below the grip brings the flanged head back into line. A handy weapon for repeated blows, if a little light in the head.'),
('split_link_flail','Split-Link Flail','flail',3,13,dict(RegularDamage=30,RegularDamageMax=45,ChanceToHitHead=15,StaminaModifier=-8),'A short, closely fitted chain carries a broad iron head. Less wild in its swing than most flails, and every bit as tiresome to carry.'),
('seamknife','Seamknife','rondel_dagger',2,13,dict(RegularDamage=15,RegularDamageMax=35),'A thin, stiff knife with a plain wooden grip. Made for patient work along the seams of armor, rather than a deep, hurried wound.'),
('travellers_crossbow',"Traveller's Crossbow",'crossbow',3,13,dict(RegularDamage=35,RegularDamageMax=55,StaminaModifier=-5),'A crossbow with a light stock and a modest prod. A welcome burden on a long road, though its bolts arrive with less authority.'),
('blackwood_bow','Blackwood Bow','hunting_bow',3,13,dict(RegularDamage=35,RegularDamageMax=55),'A dark bow with a carefully bound grip. A patient archer can hold a fine line with it, at the cost of a longer, tiring draw.'),
('broadhead_javelins','Broadhead Javelins','javelin',3,31,dict(RegularDamage=30,RegularDamageMax=40,ArmorDamageMult=.9,DirectDamageMult=.35,Ammo=4,AmmoMax=4),'Four javelins tipped with broad iron heads. They tear at armor well enough, but their weight leaves less room in the bundle.')]
A=[
('mail_gussets','Mail Gussets','mail_patch_upgrade',20,3,13,'Small rings sewn into the gaps beneath the arms. A little more iron where a bad wound often begins.','Body hits require 5% more damage to cause an injury.'),
('waxed_quilting','Waxed Quilting','additional_padding_upgrade',10,2,31,'Thick quilted cloth, stiffened with wax and worn beneath the outer layers. An arrow has one more thing to work through.','Reduces damage from ranged body hits by 5%.'),
('balanced_strapping','Balanced Strapping','leather_neckguard_upgrade',0,0,13,'Broad straps and well-placed buckles spread the burden of an armor across the shoulders. It still weighs what it weighs.','Recovers up to 2 points of this armor\'s equipment Fatigue penalty; cannot grant positive Fatigue.'),
('cross_stitched_lining','Cross-Stitched Lining','additional_padding_upgrade',0,1,13,'A close-stitched lining with an old marching prayer hidden in its seams. Whoever made it took some care.','+5 Resolve while the armor is equipped.'),
('runners_padding',"Runner's Padding",'additional_padding_upgrade',10,1,13,'Thin pads keep buckles and edges from catching when the wearer moves. A small comfort for a man who must be quick.','+5 Initiative while the armor is equipped.'),
('butted_plates','Butted Plates','metal_plating_upgrade',25,2,31,'Small iron plates laid edge to edge over a backing of leather. No masterwork, but sound protection for its weight.','+25 armor durability; -2 maximum Fatigue.')]
T=[('close_cast_net','Close-Cast Net','reinforced_throwing_net',13,'A close-woven, reinforced net with shortened casting cords. Easier to throw, provided the quarry is close.'),('quick_smoke_pot','Quick Smoke Pot','smoke_bomb_item',31,'A squat smoke pot with a broad neck and a strip of cord. Easy to cast a short distance; the smoke is no less thick.')]
D=[('stillhand_draught','Stillhand Draught',13,'A bitter dose sold to men who make their living at a distance. It settles the hands, and does rather less for a close fight.','+5 Ranged Skill; -5 Melee Skill.'),('bitter_courage','Bitter Courage',13,'A dark mouthful that dulls the little doubts a sensible man takes into battle. It also dulls the hurry.','+10 Resolve; -5 Initiative.'),('long_breath','Long Breath',31,'A sharp-smelling draught for a fight that will not end quickly. It lets the drinker keep working longer, though he is slower to begin.','+10 maximum Fatigue; -5 Initiative. Does not remove accumulated Fatigue.'),('guards_cordial',"Guard's Cordial",31,'A heavy, sour cordial favoured by guards who expect to hold their ground. Getting out of the way takes some thought.','+3 Melee Defence; -10 Initiative.')]
def literal(v):return json.dumps(v,ensure_ascii=True) if not isinstance(v,bool) else str(v).lower()
def write(path,text,check):
    path=ROOT/path
    if check:
        if not path.exists() or path.read_text(encoding='utf-8')!=text:raise ValueError('Generated source drift: '+str(path))
    else:path.parent.mkdir(parents=True,exist_ok=True);path.write_text(text,encoding='utf-8',newline='\n')
def main():
    p=argparse.ArgumentParser();p.add_argument('--check',action='store_true');args=p.parse_args();rows=[]
    for slug,name,base,price,day,stats,description in W:
        extra=''
        if slug=='watch_hook':extra=f'    function onUpdateProperties(p){{this.{base}.onUpdateProperties(p);if(this.isEquipped())p.MeleeDefense+=3;}}\n'
        mods={
            'longpoint_spear':('actives.thrust','skill.m.FatigueCost+=2;local original=skill.getHitChanceModifier;skill.getHitChanceModifier=function(){return original.call(this)+5;};'),
            'counterweight_mace':('actives.knock_out','skill.m.FatigueCost-=2;'),
            'seamknife':('actives.puncture','skill.m.FatigueCost-=2;'),
            'blackwood_bow':('actives.aimed_shot','skill.m.FatigueCost+=2;skill.m.AdditionalAccuracy <- skill.m.AdditionalAccuracy+5;local original=skill.onAfterUpdate;skill.onAfterUpdate=function(p){original.call(this,p);this.m.AdditionalAccuracy+=5;};')}
        modifiers=[]
        if slug in mods:
            active,code=mods[slug];modifiers.append(f'        if(skill.getID()=="{active}"){{{code}}}\n')
        penetration={'narrowblade':('actives.slash',0.05),'cartmans_hanger':('actives.slash',-0.05),'narrowbit_axe':('actives.chop',0.05),'rivet_hammer':('actives.hammer',-0.1),'broadhead_javelins':('actives.throw_javelin',-0.1)}
        if slug in penetration:
            active,delta=penetration[slug];modifiers.append(f'        if(skill.getID()=="{active}")skill.m.DirectDamageMult+={delta};\n')
        if modifiers:extra+='    function addSkill(skill){\n'+''.join(modifiers)+'        this.weapon.addSkill(skill);\n    }\n'
        tooltip={'watch_hook':'+3 Melee Defence while equipped.', 'longpoint_spear':'Thrust: +5 hit chance points; +2 base Fatigue.', 'counterweight_mace':'Knock Out: -2 base Fatigue.', 'seamknife':'Puncture: -2 base Fatigue.', 'blackwood_bow':'Aimed Shot: +5 hit chance points; +2 base Fatigue.'}.get(slug)
        if tooltip:extra+=f'    function getTooltip(){{local rows=this.{base}.getTooltip();rows.push({{id=28,type="text",icon="ui/icons/special.png",text={literal(tooltip)}}});return rows;}}\n'
        if slug=='broadhead_javelins':extra+='''    function setAmmo(amount){
        this.weapon.setAmmo(amount);
        this.m.Name=this.m.Ammo>0 ? "Broadhead Javelins":"Broadhead Javelins (Empty)";
        this.m.Icon=this.m.Ammo>0 ? "old_exchange/broadhead_javelins_70x70.png":"weapons/ranged/javelins_01_bag_70x70.png";
        this.m.IconLarge=this.m.Ammo>0 ? "old_exchange/broadhead_javelins.png":"weapons/ranged/javelins_01_bag.png";
        this.m.ShowArmamentIcon=this.m.Ammo>0;this.updateAppearance();
    }
'''
        code=f'// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.\nthis.oe_{slug} <- this.inherit("scripts/items/weapons/{base}",{{\n    m={{}},\n    function create(){{this.{base}.create();this.m.ID="weapon.oe_{slug}";this.m.Name={literal(name)};\n        this.m.Description={literal(description)};\n'
        code+=''.join(f'        this.m.{key}={literal(value)};\n' for key,value in stats.items())
        code+=f'        this.m.Icon="old_exchange/{slug}_70x70.png";this.m.IconLarge="old_exchange/{slug}.png";this.m.ArmamentIcon="icon_oe_{slug}";\n    }},\n'+extra.rstrip().rstrip(',').replace('}\n    function','},\n    function')+'\n});\n'
        # A final function separator is optional; create must not leave a trailing comma when no override exists.
        if not extra:code=code.replace('    },\n\n});','    }\n});')
        write(Path(f'mod/scripts/items/weapons/oe_{slug}.nut'),code,args.check)
        rows.append(dict(suffix=slug,name=name,category='weapon',base=f'scripts/items/weapons/{base}',script=f'scripts/items/weapons/oe_{slug}',id=f'weapon.oe_{slug}',price=price,day=day,count=1,dlc=[],stats=stats))
    for slug,name,base,armor,weight,day,description,effect in A:
        overlay={'mail_patch_upgrade':'09','leather_neckguard_upgrade':'13','metal_plating_upgrade':'12','additional_padding_upgrade':'03'}[base]
        visuals=f'        this.m.OverlayIcon="armor_upgrades/icon_upgrade_{overlay}.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_{overlay}.png";\n'
        for field,suffix in [('SpriteBack','back'),('SpriteDamagedBack','back' if overlay=='03' else 'back_damaged'),('SpriteCorpseBack','back_dead')]:
            visuals+=f'        this.m.{field}="upgrade_{overlay}_{suffix}";\n'
        if overlay=='03':
            for field,suffix in [('SpriteFront','front'),('SpriteDamagedFront','front_damaged'),('SpriteCorpseFront','front_dead')]:visuals+=f'        this.m.{field}="upgrade_{overlay}_{suffix}";\n'
        extra=''
        if slug=='balanced_strapping':extra='    function onAdded(){this.m.StaminaModifier=-this.Math.min(2,this.Math.max(0,-this.getArmor().m.StaminaModifier));this.armor_upgrade.onAdded();}\n    function onDeserialize(input){this.armor_upgrade.onDeserialize(input);this.m.StaminaModifier=-this.Math.min(2,this.Math.max(0,-this.m.PreviousStamina));}\n'
        if slug in ['cross_stitched_lining','runners_padding']:extra+=f'    function onUpdateProperties(p){{p.{"Bravery" if slug=="cross_stitched_lining" else "Initiative"}+=5;}}\n'
        if slug=='mail_gussets':extra+='    function onBeforeDamageReceived(attacker,skill,hit,p){if(hit.BodyPart==this.Const.BodyPart.Body)hit.InjuryThresholdMult*=1.05;}\n'
        if slug=='waxed_quilting':extra+='    function onBeforeDamageReceived(attacker,skill,hit,p){if(hit.BodyPart==this.Const.BodyPart.Body && skill!=null && skill.isRanged())p.DamageReceivedRangedMult*=0.95;}\n'
        tooltip=effect if slug=='butted_plates' else str(armor)+' added armor; '+str(weight)+' equipment Fatigue cost. '+effect
        code=f'''// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_{slug} <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{{
    m={{}},function create(){{this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_{slug}";this.m.Name={literal(name)};
        this.m.Description={literal(description)};this.m.ArmorDescription={literal(description)};
        this.m.Icon="old_exchange/{slug}_70x70.png";this.m.IconLarge=this.m.Icon;
{visuals.rstrip()}
        this.m.ConditionModifier={armor};this.m.StaminaModifier={weight};this.m.Value=350;
    }},
    function getTooltip(){{local rows=this.armor_upgrade.getTooltip();rows.push({{id=25,type="text",icon="ui/icons/armor_body.png",text={literal(tooltip)}}});return rows;}},
    function onArmorTooltip(rows){{rows.push({{id=25,type="text",icon="ui/icons/armor_body.png",text={literal(effect)}}});}},
{extra.rstrip()}
}});
'''
        if not extra:code=code.replace('});},\n\n});','});}\n});')
        write(Path(f'mod/scripts/items/armor_upgrades/oe_{slug}.nut'),code,args.check)
        rows.append(dict(suffix=slug,name=name,category='attachment',base=f'scripts/items/armor_upgrades/{base}',script=f'scripts/items/armor_upgrades/oe_{slug}',id=f'armor_upgrade.oe_{slug}',price=2,day=day,count=1,dlc=[],attachment=True,armor=armor,weight=weight))
    for slug,name,base,day,description in T:
        net=slug=='close_cast_net'
        active='actives.throw_net' if net else 'actives.throw_smoke_bomb'
        cost='Throw Net: 4 Action Points, 20 base Fatigue.' if net else 'Throw Smoke Pot: 5 Action Points, 15 base Fatigue.'
        clarity='''        foreach(row in rows)if("text" in row && row.text.find("Chance to break free is reduced by")!=null)
            row.text="Reduces the target's chance to break free by 15 points.";
''' if net else ''
        code=f'''this.oe_{slug} <- this.inherit("scripts/items/tools/{base}",{{
    m={{}},function create(){{this.{base}.create();this.m.ID="tool.oe_{slug}";this.m.Name={literal(name)};this.m.Description={literal(description)};
        this.m.RangeMax=2;this.m.Icon="old_exchange/{slug}_70x70.png";this.m.IconLarge="old_exchange/{slug}.png";this.m.ArmamentIcon="icon_oe_{slug}";
    }},
    function addSkill(skill){{
        if(skill.getID()=="{active}"){{skill.m.FatigueCost-=5;skill.m.MaxRange=2;}}
        this.weapon.addSkill(skill);
    }},
    function getTooltip(){{
        local rows=this.{base}.getTooltip();
{clarity}        rows.push({{id=26,type="text",icon="ui/icons/fatigue.png",text={literal(cost)}}});
        return rows;
    }}
}});
'''
        write(Path(f'mod/scripts/items/tools/oe_{slug}.nut'),code,args.check)
        rows.append(dict(suffix=slug,name=name,category='tool',base=f'scripts/items/tools/{base}',script=f'scripts/items/tools/oe_{slug}',id=f'tool.oe_{slug}',price=1,day=day,count=1,dlc=['Unhold' if slug=='close_cast_net' else 'Desert']))
    for index,(slug,name,day,description,effect) in enumerate(D):
        code=f'''this.oe_{slug} <- this.inherit("scripts/items/accessory/oe_draught",{{
    m={{}},function create(){{this.oe_draught.create();this.m.ID="accessory.oe_{slug}";this.m.Name={literal(name)};this.m.Description={literal(description)};
        this.m.Icon="old_exchange/{slug}_70x70.png";this.m.OEDose={index};this.m.OEEffect={literal(effect)};
    }}
}});
'''
        write(Path(f'mod/scripts/items/accessory/oe_{slug}.nut'),code,args.check)
        rows.append(dict(suffix=slug,name=name,category='preparation',script=f'scripts/items/accessory/oe_{slug}',id=f'accessory.oe_{slug}',price=1,day=day,count=2,dlc=[]))
    write(Path('catalogue/0.5.json'),json.dumps(dict(version='0.6.0',patterns=rows),indent=2)+'\n',args.check)
    registration='// Generated from the same catalogue as the owned item constructors.\nlocal S=::OldExchangeRuntime.Stock;\nlocal result=S.registerProvider("mod_old_exchange",{Name="Old Exchange",Version="0.6.0"});\nif(!result.OK)throw result.Code;\n'
    for row in rows:
        group='ranged' if row['suffix'] in ['travellers_crossbow','blackwood_bow','broadhead_javelins'] else 'melee' if row['category']=='weapon' else 'general'
        definition=f'{{Category="{row["category"]}",Group="{group}",Price={row["price"]},MinDay={row["day"]},DLC={json.dumps(row["dlc"])},Items=[{{Script="{row["script"]}",ID="{row["id"]}",Count={row["count"]}}}]'
        if row.get('attachment'):definition+=',IsEligible=function(context){return context.DLC.Unhold || context.DLC.Wildmen || context.DLC.Desert;}'
        registration+=f'result=S.registerOffer("mod_old_exchange:{row["suffix"]}",{definition}}});if(!result.OK)throw result.Field;\n'
        if row.get('attachment'):
            registration+=f'::OldExchangeRuntime.Catalogue.RefitUpgrades.push(["{row["id"]}","{row["script"]}",{row["armor"]},{row["weight"]}]);\n'
    write(Path('mod/old_exchange/patterns.nut'),registration,args.check)
    print('Catalogue',len(rows),'owned profiles', 'verified' if args.check else 'generated')
if __name__=='__main__':main()
