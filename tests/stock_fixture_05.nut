dofile(ROOT+"/tests/items_05.nut");
local O=::OldExchangeRuntime,F=::Fixture,B=::RefitFixture;::Checks=0;
::Const.Strings.RandomWeaponPrefix <- ["Test"];::Const.Strings.RandomShieldPrefix <- ["Test"];
::Const.Strings.SwordNames <- ["Sword"];::Const.Strings.SpearNames <- ["Spear"];::Const.Strings.ShieldNames <- ["Shield"];
::Const.Sound.ShieldDestroyed <- [];::Const.Sound.ShieldHitWood <- [];::Const.Sound.ShieldHitMetal <- [];
::Const.ItemSlot.Accessory <- 6;
::Const.DLC.Lindwurm <- false;::Const.DLC.Desert=true;
::Const.Serialization <- {Version=65};
::Math <- B.make("scripts/items/armor/mail_shirt").Math;
foreach(path in ["scripts/items/weapons/named/named_weapon","scripts/items/weapons/named/named_sword","scripts/items/weapons/named/named_spear",
    "scripts/items/shields/shield","scripts/items/shields/named/named_shield","scripts/items/shields/named/named_full_metal_heater_shield",
    "scripts/items/accessory/accessory","scripts/items/accessory/lionheart_potion_item","scripts/items/accessory/cat_potion_item","scripts/items/accessory/recovery_potion_item",
    "scripts/items/accessory/iron_will_potion_item","scripts/items/accessory/night_vision_elixir_item","scripts/items/tools/throwing_net",
    "scripts/items/accessory/bandage_item","scripts/items/accessory/antidote_item"]) {
    dofile(REFERENCE+"/vanilla/"+path+".nut");B.Prototypes[path] <- getroottable()[split(path,"/").top()];
    local hash=++B.NextHash;B.Scripts[hash] <- path;B.Hashes[path] <- hash;
}
foreach(name in ["codec","stock","stock_market","stock_native","patterns","stock_builtin"])dofile(ROOT+"/mod/old_exchange/"+name+".nut");
O.warn <- function(message){print("PREPARATION WARNING "+message+"\n");};
local S=O.Stock,N=O.Native;
F.stockCreate <- function(script){local item=::RefitFixture.make(script);if(item.m.Name=="")item.setName("Test consignment");return item;};
F.stockDLC <- function(){return {Unhold=::Const.DLC.Unhold,Wildmen=::Const.DLC.Wildmen,Desert=::Const.DLC.Desert,Lindwurm=false};};
F.stockRenown <- function(){return 1000;};F.stockText <- N.stockText.bindenv(N);
F.stockDetails <- function(item){return "Native constructor fixture: "+item.getName();};
F.stockRoll <- N.stockRoll.bindenv(N);F.stockRestore <- N.stockRestore.bindenv(N);F.stockMatches <- N.stockMatches.bindenv(N);
F.reset(80);
