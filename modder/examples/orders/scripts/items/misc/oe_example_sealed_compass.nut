this.oe_example_sealed_compass <- this.inherit("scripts/items/item",{
    m={},function create(){this.item.create();this.m.ID="misc.oe_example_sealed_compass";this.m.Name="Sealed Compass";
        this.m.Description="A small compass in a sealed case. The papers folded beneath it are your company's concern.";
        this.m.Icon="misc/inventory_ledger_item.png";this.m.IconLarge="";this.m.SlotType=this.Const.ItemSlot.None;
        this.m.ItemType=this.Const.Items.ItemType.Misc;this.m.Value=0;this.m.IsSellable=false;this.m.IsDroppedAsLoot=false;
    },
    function configure(data) {
        if(!("Chapter" in data) || typeof data.Chapter!="integer" || data.Chapter<1 || data.Chapter>10)throw "Invalid chapter";
        this.getFlags().set("mod_exchange_order_example.Chapter",data.Chapter);
        if("Hidden" in data)this.getFlags().set("mod_exchange_order_example.Hidden",data.Hidden);
    },
    function getTooltip(){return [{id=1,type="title",text=this.getName()},{id=2,type="description",text=this.getDescription()}];}
    // Native item.onSerialize/onDeserialize preserve the namespaced item flags.
});
