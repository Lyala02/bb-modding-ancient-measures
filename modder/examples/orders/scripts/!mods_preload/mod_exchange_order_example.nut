local mod=::Hooks.register("mod_exchange_order_example","1.0.0","Exchange Order Example");
mod.require("mod_modern_hooks >= 0.6.0","mod_msu >= 1.9.0");
mod.queue(">mod_old_exchange",function() {
    if(!("OldExchange" in ::getroottable()) || !("Stock" in ::OldExchange) || ::OldExchange.Stock.APIVersion!=1)return;
    local S=::OldExchange.Stock;
    local owner=S.registerProvider("mod_exchange_order_example",{Name="Example Story",Version="1.0.0"});
    if(!owner.OK)throw owner.Code;
    local result=S.registerOffer("mod_exchange_order_example:sealed_compass",{Revision=1,Channel="order",Limit="company_once",Category="special",Price=2,MinDay=0,
        Items=[{Script="scripts/items/misc/oe_example_sealed_compass",ID="misc.oe_example_sealed_compass",Count=1}],
        Configure=function(item,data){item.configure(data);}});
    if(!result.OK)throw result.Code+": "+result.Field;
});
