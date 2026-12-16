// A marker-only subclass; all world behavior and tactical units remain vanilla.
this.oe_claims_party <- this.inherit("scripts/entity/world/party", {
    m={},
    function create() {
        this.party.create();
        this.getFlags().set("OE01.Owner",true);
        local O=::OldExchangeRuntime;
        // Native entity construction also runs before World.Flags finish loading.
        // Its inherited deserializer restores the exact saved marker afterward.
        this.getFlags().set("OE01.Job",O.Ready ? O.Store.capture().State.Job:0);
    },
    function getDescription(){return "Brigands carrying a courier's stolen Exchange claims. The broker has named this escort, not every outlaw on the road.";}
});
