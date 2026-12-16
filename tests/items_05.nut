if(!("ROOT" in getroottable()))::ROOT <- vargv[0];
if(!("REFERENCE" in getroottable()))::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");dofile(ROOT+"/tests/refit_fixture.nut");
local O=::OldExchangeRuntime,F=::Fixture,B=::RefitFixture;
::Checks <- 0;
function check(value,label){if(!value)throw "ITEMS05 FAIL: "+label;::Checks++;}
::Const.ItemSlot.Mainhand <- 3;::Const.ItemSlot.Offhand <- 4;::Const.ItemSlot.Ammo <- 5;
::Const.Sound.DefaultWeaponEquip <- [];::Const.Sound.Volume <- {Inventory=0};
::Const.ProjectileType <- {None=0,Arrow=1,Bomb2=2,Javelin=3};
::Const.SkillType <- {None=0,Active=1,StatusEffect=2,DrugEffect=4};
::Const.SkillOrder <- {Any=0,OffensiveTargeted=1,UtilityTargeted=2,Perk=3};
::Const.Injury <- {PiercingBody=[],PiercingHead=[],BluntBody=[],BluntHead=[],CuttingBody=[],CuttingHead=[]};
::Const.BodyPart <- {Body=0,Head=1};::Const.Combat <- {WeaponSpecFatigueMult=0.75,WeaponDurabilityLossOnHit=1};
local paths=["scripts/items/weapons/weapon","scripts/skills/skill","scripts/skills/actives/thrust","scripts/skills/actives/aimed_shot",
    "scripts/skills/actives/puncture","scripts/skills/actives/knock_out","scripts/skills/actives/throw_net","scripts/skills/actives/throw_smoke_bomb_skill",
    "scripts/skills/actives/slash","scripts/skills/actives/chop","scripts/skills/actives/hammer","scripts/skills/actives/crush_armor","scripts/skills/actives/throw_javelin"];
local weapons=["narrowblade","cartmans_hanger","longpoint_spear","watch_hook","narrowbit_axe","rivet_hammer","counterweight_mace","split_link_flail","seamknife","travellers_crossbow","blackwood_bow","broadhead_javelins"];
local bases=["arming_sword","falchion","fighting_spear","billhook","fighting_axe","warhammer","winged_mace","flail","rondel_dagger","crossbow","hunting_bow","javelin"];
foreach(nativeBase in bases)paths.push("scripts/items/weapons/"+nativeBase);
foreach(path in paths) {
    dofile(REFERENCE+"/vanilla/"+path+".nut");B.Prototypes[path] <- getroottable()[split(path,"/").top()];
    local hash=++B.NextHash;B.Scripts[hash] <- path;B.Hashes[path] <- hash;
}
local custom=[];
foreach(slug in weapons)custom.push("scripts/items/weapons/oe_"+slug);
local attachments=["mail_gussets","waxed_quilting","balanced_strapping","cross_stitched_lining","runners_padding","butted_plates"];
foreach(slug in attachments)custom.push("scripts/items/armor_upgrades/oe_"+slug);
foreach(nativeBase in ["reinforced_throwing_net","smoke_bomb_item"]) {
    local path="scripts/items/tools/"+nativeBase;dofile(REFERENCE+"/vanilla/"+path+".nut");B.Prototypes[path] <- getroottable()[nativeBase];
    local hash=++B.NextHash;B.Scripts[hash] <- path;B.Hashes[path] <- hash;
}
foreach(slug in ["close_cast_net","quick_smoke_pot"])custom.push("scripts/items/tools/oe_"+slug);
custom.push("scripts/items/accessory/oe_draught");
foreach(slug in ["stillhand_draught","bitter_courage","long_breath","guards_cordial"])custom.push("scripts/items/accessory/oe_"+slug);
custom.push("scripts/skills/effects/oe_exchange_draught_effect");
foreach(path in custom) {
    dofile(ROOT+"/mod/"+path+".nut");B.Prototypes[path] <- getroottable()[split(path,"/").top()];
    local hash=++B.NextHash;B.Scripts[hash] <- path;B.Hashes[path] <- hash;
}
foreach(i,slug in weapons) {
    local path="scripts/items/weapons/oe_"+slug,item=B.make(path),native=B.make("scripts/items/weapons/"+bases[i]);
    check(item.getID()=="weapon.oe_"+slug && item.m.ItemType==native.m.ItemType && item.m.SlotType==native.m.SlotType,"native family and slot "+slug);
    item.m.Condition-=3;local restored=B.unpack(B.pack(item));
    foreach(key in ["RegularDamage","RegularDamageMax","DirectDamageMult","ArmorDamageMult","ChanceToHitHead","StaminaModifier","AmmoMax"])
        check(item.m[key]==restored.m[key],"constructor reconstructs native unsaved field "+slug+" "+key);
    check(restored.m.Condition==item.m.Condition,"native item condition roundtrip "+slug);
}
// Exercise real native action update callbacks through the owned instance wrapper.
local hammer=B.make("scripts/items/weapons/oe_rivet_hammer"),flail=B.make("scripts/items/weapons/oe_split_link_flail");
check(hammer.m.RegularDamage==25 && hammer.m.RegularDamageMax==35 && hammer.m.ArmorDamageMult==3.0,"Rivet Hammer improves armor work without inflating health damage");
check(flail.m.StaminaModifier== -8 && flail.m.RegularDamage==30 && flail.m.RegularDamageMax==45,"Split-Link Flail retains its damage with a lighter equipment burden");
foreach(row in [["close_cast_net","throw_net",20,4],["quick_smoke_pot","throw_smoke_bomb_skill",15,5]]) {
    local item=B.make("scripts/items/tools/oe_"+row[0]);
    foreach(copy in [item,B.unpack(B.pack(item))]) {
        local skill=B.make("scripts/skills/actives/"+row[1]);copy.weapon.addSkill=function(s){};copy.addSkill(skill);
        check(copy.m.RangeMax==2 && skill.m.MaxRange==2 && skill.m.FatigueCost==row[2] && skill.m.ActionPointCost==row[3],"short-range tool native costs and reconstruction "+row[0]);
    }
}
foreach(row in [[0,"slash",0.25],[1,"slash",0.15],[4,"chop",0.35],[5,"hammer",0.4],[11,"throw_javelin",0.35],[5,"crush_armor",0.0]]) {
    local item=B.make("scripts/items/weapons/oe_"+weapons[row[0]]),skill=B.make("scripts/skills/actives/"+row[1]);
    item.weapon.addSkill=function(s){};item.addSkill(skill);
    check(fabs(skill.getDirectDamage()-row[2])<0.00001,"actual native attack penetration, not just item tooltip "+weapons[row[0]]+" "+row[1]);
}
foreach(row in [[2,"thrust",25,12],[6,"knock_out",0,23],[8,"puncture",0,18],[10,"aimed_shot",0,22]]) {
    local item=B.make("scripts/items/weapons/oe_"+weapons[row[0]]),skill=B.make("scripts/skills/actives/"+row[1]);
    item.weapon.addSkill=function(s){};item.addSkill(skill);
    check(skill.m.FatigueCost==row[3],"owned native base Fatigue "+row[1]);
    if(row[1]=="thrust")check(skill.getHitChanceModifier()==row[2],"Thrust native accuracy wrapper");
    if(row[1]=="aimed_shot") {
        skill.m.Item=item;skill.onAfterUpdate({IsSpecializedInBows=false});check(skill.m.AdditionalAccuracy==5 && skill.m.FatigueCostMult==1.0,"Aimed Shot update retains bonus");
        skill.onAfterUpdate({IsSpecializedInBows=true});check(skill.m.AdditionalAccuracy==5 && skill.m.FatigueCostMult==0.75,"Aimed Shot mastery and repeat update do not stack");
    }
}
foreach(slug in attachments) {
    local upgrade=B.make("scripts/items/armor_upgrades/oe_"+slug),armor=B.make("scripts/items/armor/mail_hauberk"),before=armor.m.StaminaModifier;
    armor.setUpgrade(upgrade);check(O.Native.unwrap(upgrade.getArmor())==armor && armor.m.Condition==armor.m.ConditionMax,"native attachment ownership "+slug);
    local saved=B.unpack(B.pack(armor));check(saved.getUpgrade().getID()==upgrade.getID() && saved.m.StaminaModifier==armor.m.StaminaModifier,"native attachment serialization "+slug);
    armor.setUpgrade(null);check(armor.m.StaminaModifier==before,"native attachment removal restores weight "+slug);
}
local plates=B.make("scripts/items/armor_upgrades/oe_butted_plates"),loose=plates.getTooltip(),installed=[];
plates.onArmorTooltip(installed);local modifiers=[];foreach(row in loose)if(row.id==25)modifiers.push(row.text);
check(modifiers.len()==1 && installed.len()==1 && modifiers[0]==installed[0].text,"loose and installed Butted Plates show one consistent modifier clause");
check(modifiers[0].find("25")!=null && modifiers[0].find("25",modifiers[0].find("25")+2)==null,"loose tooltip does not repeat its armor bonus");
local platedArmor=B.make("scripts/items/armor/mail_hauberk"),condition=platedArmor.m.ConditionMax,stamina=platedArmor.m.StaminaModifier;
platedArmor.setUpgrade(plates);
check(platedArmor.m.ConditionMax==condition+25 && platedArmor.m.StaminaModifier==stamina-2,"native onAdded still applies exactly 25 armor and two equipment Fatigue cost");
local restoredPlates=B.unpack(B.pack(platedArmor));
check(restoredPlates.m.ConditionMax==condition+25 && restoredPlates.m.StaminaModifier==stamina-2,"real native armor/attachment serializers retain modifiers once");
local gussets=B.make("scripts/items/armor_upgrades/oe_mail_gussets"),hit={BodyPart=0,InjuryThresholdMult=1.0};gussets.onBeforeDamageReceived(null,null,hit,{});
check(hit.InjuryThresholdMult>1.049 && hit.InjuryThresholdMult<1.051,"body injury threshold direction");hit.BodyPart=1;gussets.onBeforeDamageReceived(null,null,hit,{});check(hit.InjuryThresholdMult<1.051,"no head injury benefit");
local wax=B.make("scripts/items/armor_upgrades/oe_waxed_quilting"),p={DamageReceivedRangedMult=1.0};wax.onBeforeDamageReceived(null,{isRanged=function(){return true;}},{BodyPart=0},p);
check(p.DamageReceivedRangedMult>0.949 && p.DamageReceivedRangedMult<0.951,"single ranged-body multiplier");
local balanced=B.make("scripts/items/armor_upgrades/oe_balanced_strapping"),light=B.make("scripts/items/armor/mail_shirt");light.m.StaminaModifier=-1;light.setUpgrade(balanced);
check(light.m.StaminaModifier==0,"strapping clamps a one-point penalty");light.setUpgrade(null);check(light.m.StaminaModifier== -1,"strapping restores exact original weight");
foreach(slug in ["cross_stitched_lining","runners_padding"]) {
    local lining=B.make("scripts/items/armor_upgrades/oe_"+slug),properties={DamageReceivedDirectMult=1.0,DamageReceivedRangedMult=1.0};
    lining.onBeforeDamageReceived(null,null,{BodyPart=0},properties);check(properties.DamageReceivedDirectMult==1.0 && properties.DamageReceivedRangedMult==1.0,"overlay inheritance grants no unrelated fur-padding protection "+slug);
}
local javelins=B.make("scripts/items/weapons/oe_broadhead_javelins");javelins.updateAppearance=function(){};
foreach(ammo in [3,0,4]) {
    javelins.setAmmo(ammo);check(javelins.m.Ammo==ammo && javelins.m.AmmoMax==4 && javelins.getName().find("Broadhead")==0,"native ammo capacity and owned javelin name");
    check(ammo==0 ? !javelins.m.ShowArmamentIcon:javelins.getIcon()=="old_exchange/broadhead_javelins_70x70.png","native empty state and owned refill art");
}
local hook=B.make("scripts/items/weapons/oe_watch_hook");hook.billhook.onUpdateProperties <- function(p){};
foreach(slot in [::Const.ItemSlot.None,::Const.ItemSlot.Bag,::Const.ItemSlot.Mainhand]) {
    hook.m.CurrentSlotType=slot;local p={MeleeDefense=0};hook.onUpdateProperties(p);
    check(p.MeleeDefense==(slot==::Const.ItemSlot.Mainhand ? 3:0),"watch hook passive applies only while equipped");
}
::Sound <- {play=function(...){}};
::Tactical <- {Active=false,isActive=function(){return this.Active;}};
::Const.Tactical <- {Common={Calls=0,checkDrugEffect=function(actor){this.Calls++;}}};
local actor={Alive=true,Dying=false,Placed=false,Skills={Effect=null,
    hasSkill=function(id){return this.Effect!=null;},add=function(effect){this.Effect=effect;}},
    isAlive=function(){return this.Alive;},isDying=function(){return this.Dying;},isPlacedOnMap=function(){return this.Placed;},getSkills=function(){return this.Skills;}};
foreach(slug in ["stillhand_draught","bitter_courage","long_breath","guards_cordial"]) {
    local bottle=B.make("scripts/items/accessory/oe_"+slug);actor.Skills.Effect=null;
    actor.Alive=false;check(!bottle.onUse(actor),"dead brother refuses "+slug);actor.Alive=true;
    actor.Dying=true;check(!bottle.onUse(actor),"dying brother refuses "+slug);actor.Dying=false;
    check(!bottle.onUse(null) && !bottle.onUse(actor,{}),"non-actor targets refuse "+slug);
    bottle.m.IsConsumed=true;check(!bottle.onUse(actor),"consumed bottle refuses "+slug);bottle.m.IsConsumed=false;
    bottle.m.IsGarbage=true;check(!bottle.onUse(actor),"garbage bottle refuses "+slug);bottle.m.IsGarbage=false;
    local calls=::Const.Tactical.Common.Calls;
    check(bottle.onUse(actor) && ::Const.Tactical.Common.Calls==calls+1 && !actor.Skills.Effect.m.OECountingBattle,"world dose invokes native drug check and remains prepared "+slug);
    check(!bottle.onUse(actor) && ::Const.Tactical.Common.Calls==calls+1,"group duplication does not invoke drug check "+slug);
    actor.Skills.Effect=null;::Tactical.Active=true;actor.Placed=false;
    check(bottle.onUse(actor) && !actor.Skills.Effect.m.OECountingBattle,"reserve dose keeps next battle "+slug);
    actor.Skills.Effect=null;actor.Placed=true;
    check(bottle.onUse(actor) && actor.Skills.Effect.m.OECountingBattle,"deployed tactical dose counts current battle "+slug);
    ::Tactical.Active=false;actor.Placed=false;
}
for(local dose=0;dose<4;dose++) {
    local effect=B.make("scripts/skills/effects/oe_exchange_draught_effect");effect.configure(dose);
    check(effect.m.IsSerialized && !effect.m.IsRemovedAfterBattle && (effect.m.Type & ::Const.SkillType.DrugEffect)!=0,"real serialized drug classification");
    local props={RangedSkill=60,MeleeSkill=60,Bravery=60,Initiative=60,Stamina=60,MeleeDefense=60};effect.onUpdate(props);
    local values=[[65,55,60,60,60,60],[60,60,70,55,60,60],[60,60,60,55,70,60],[60,60,60,50,60,63]];
    foreach(i,key in ["RangedSkill","MeleeSkill","Bravery","Initiative","Stamina","MeleeDefense"])check(props[key]==values[dose][i],"explicit property pair "+dose+" "+key);
    effect.removeSelf=function(){this.m.IsGarbage=true;};effect.onCombatFinished();check(!effect.m.IsGarbage,"reserve/screen cleanup preserves preparation");
    local out=B.writer();effect.onSerialize(out);local input=B.reader(out.Data);
    // Native bool and U8 share one byte; the native skill parent reads the IsNew byte as U8.
    input.readU8=function(){local row=this.Data[this.Index++];if(row.Type!="U8" && row.Type!="Bool")throw "Expected byte";return row.Value;};
    local restored=B.make("scripts/skills/effects/oe_exchange_draught_effect");restored.onDeserialize(input);
    check(restored.m.OEDose==dose && !restored.m.OECountingBattle,"pre-battle dose native serializer roundtrip");
    restored.removeSelf=function(){this.m.IsGarbage=true;};restored.onCombatStarted();restored.onCombatFinished();check(restored.m.IsGarbage,"participating battle cleanup");
}
print("ITEMS05 PASS "+::Checks+" checks; real native constructors/actives/serialization, explicit engine stand-ins\n");
