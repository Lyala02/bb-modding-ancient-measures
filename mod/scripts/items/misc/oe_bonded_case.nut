this.oe_bonded_case <- this.inherit("scripts/items/item", {
    m = {},
    function create() {
        this.item.create();
        this.m.ID = "misc.oe_bonded_case";
        this.m.Name = "Sealed Case";
        this.m.Description = "A small wooden case, tied with cord and sealed in red wax. The Exchange's mark is pressed into the seal.";
        this.m.Icon = "old_exchange/bonded_case_70x70.png";
        this.m.IconLarge = "old_exchange/bonded_case.png";
        this.m.SlotType = ::Const.ItemSlot.None;
        this.m.ItemType = ::Const.Items.ItemType.Quest;
        this.m.IsDroppedAsLoot = false;
        this.m.IsSellable = false;
        this.m.IsUsable = false;
        this.m.IsAllowedInBag = false;
        this.m.Value = 0;
    },
    function bind(token, job, plan, rev) {
        // Item.onSerialize already writes m.Flags. Extra bytes after that stream
        // would be read as the next stash item if a later game version adds fields.
        this.m.Flags.set("OE.Token", token);
        this.m.Flags.set("OE.Job", job);
        this.m.Flags.set("OE.Plan", plan);
        this.m.Flags.set("OE.Rev", rev);
    },
    function getValue() { return 0; },
    function getBuyPrice() { return 0; },
    function getSellPrice() { return 0; },
    function isSellable() { return false; },
    function isDroppedAsLoot() { return false; },
    function onRemovedFromStash(_stashID) {
        this.item.onRemovedFromStash(_stashID);
        try { ::OldExchangeRuntime.Bonded.noteRemoved(this, _stashID); } catch(e) {}
    }
});
