// Small explicit native stock; no automatic imports of loot, recipes or other mods' rewards.
local S=::OldExchangeRuntime.Stock;
foreach(row in [["scripts/items/accessory/cat_potion_item","accessory.cat_potion"],["scripts/items/accessory/lionheart_potion_item","accessory.lionheart_potion"],
    ["scripts/items/accessory/recovery_potion_item","accessory.recovery_potion"],["scripts/items/accessory/night_vision_elixir_item","accessory.night_vision_elixir"],["scripts/items/accessory/iron_will_potion_item","accessory.iron_will_potion"]]) {
    local result=S.registerOffer("mod_old_exchange:native_"+split(row[0],"/").top(),{Category="preparation",Price=1,MinDay=13,DLC=["Unhold"],
        Items=[{Script=row[0],ID=row[1],Count=1}]});if(!result.OK)throw result.Field;
}
local bundles=[
    ["couriers_supplies",1,[],[{Script="scripts/items/tools/throwing_net",ID="tool.throwing_net",Count=2},{Script="scripts/items/accessory/bandage_item",ID="accessory.bandage",Count=1}]],
    ["reinforced_supplies",1,["Unhold"],[{Script="scripts/items/tools/reinforced_throwing_net",ID="tool.reinforced_throwing_net",Count=1},{Script="scripts/items/accessory/bandage_item",ID="accessory.bandage",Count=1}]],
    ["smoke_and_antidote",2,["Desert"],[{Script="scripts/items/tools/smoke_bomb_item",ID="weapon.smoke_bomb",Count=1},{Script="scripts/items/accessory/antidote_item",ID="accessory.antidote",Count=1}]]
];
foreach(row in bundles) {
    local result=S.registerOffer("mod_old_exchange:"+row[0],{Category="tool",Price=row[1],MinDay=13,DLC=row[2],Items=row[3]});if(!result.OK)throw result.Field;
}
foreach(row in [["sword","scripts/items/weapons/named/named_sword","weapon.named_sword",7],
    ["spear","scripts/items/weapons/named/named_spear","weapon.named_spear",6],
    ["shield","scripts/items/shields/named/named_full_metal_heater_shield","shield.named_full_metal_heater",6],
    ["armor","scripts/items/armor/named/heraldic_mail_armor","armor.body.heraldic_mail",8]]) {
    local result=S.registerOffer("mod_old_exchange:famed_"+row[0],{Category="special",Adapter="named",Price=row[3],MinDay=60,Weight=1,
        Items=[{Script=row[1],ID=row[2],Count=1}]});if(!result.OK)throw result.Field;
}
