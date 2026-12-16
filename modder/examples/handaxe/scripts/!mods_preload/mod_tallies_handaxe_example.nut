local mod = ::Hooks.register("mod_tallies_handaxe_example", "1.0.0", "Tallies Handaxe Example");
mod.require("mod_modern_hooks >= 0.6.0", "mod_msu >= 1.9.0");
mod.queue(">mod_old_exchange", function()
{
    if (!("OldExchange" in ::getroottable()) || !("Stock" in ::OldExchange)
        || ::OldExchange.Stock.APIVersion != 1) return;

    local stock = ::OldExchange.Stock;
    local provider = "mod_tallies_handaxe_example";
    local offer = provider + ":handaxe";
    local registration = stock.registerProvider(provider, { Name = "Handaxe Example", Version = "1.0.0" });
    if (!registration.OK) throw registration.Code + ": " + registration.Field;

    local definition = stock.registerOffer(offer, {
        Channel = "order",
        Limit = "company_once",
        Revision = 1,
        Category = "weapon",
        Price = 1,
        MinDay = 1,
        Items = [{ Script = "scripts/items/weapons/hand_axe", ID = "weapon.hand_axe", Count = 1 }]
    });
    if (!definition.OK) throw definition.Code + ": " + definition.Field;

    ::TalliesHandaxeExample <- {
        // Call after the add-on's own story outcome has settled.
        function recordCompletedDelivery()
        {
            return stock.publishOrder(offer, "completed_delivery");
        }
    };
});
