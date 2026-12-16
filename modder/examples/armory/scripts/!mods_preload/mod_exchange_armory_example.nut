local mod=::Hooks.register("mod_exchange_armory_example","1.0.0","Exchange Armory Example");
mod.require("mod_modern_hooks >= 0.6.0","mod_msu >= 1.9.0");
// A load-order edge is optional; no Exchange requirement is declared.
mod.queue(">mod_old_exchange",function() {
    if(!("OldExchange" in ::getroottable()) || !("Stock" in ::OldExchange) || ::OldExchange.Stock.APIVersion!=1)return;
    local S=::OldExchange.Stock;
    local owner=S.registerProvider("mod_exchange_armory_example",{Name="Example Armory",Version="1.0.0"});
    if(!owner.OK)throw owner.Code;
    local result=S.registerOffer("mod_exchange_armory_example:field_axe",{Revision=1,Category="weapon",Group="melee",Price=2,MinDay=13,
        Items=[{Script="scripts/items/weapons/oe_example_field_axe",ID="weapon.oe_example_field_axe",Count=1}]});
    if(!result.OK)throw result.Code+": "+result.Field;
});
