// Shared usable lifecycle; profile classes own their fixed dose and inventory identity.
this.oe_draught <- this.inherit("scripts/items/item",{
    m={OEDose=0,OEEffect=""},
    function create() {
        this.item.create();this.m.ID="accessory.oe_draught";this.m.Name="Exchange Draught";
        this.m.SlotType=this.Const.ItemSlot.None;this.m.ItemType=this.Const.Items.ItemType.Usable;
        this.m.IsDroppedAsLoot=true;this.m.IsAllowedInBag=false;this.m.IsUsable=true;
        this.m.IconLarge="";this.m.Value=150;
    },
    function getTooltip() {
        return [{id=1,type="title",text=this.getName()},{id=2,type="description",text=this.getDescription()},
            {id=3,type="image",image=this.getIcon()}, {id=66,type="text",text=this.getValueString()},
            {id=25,type="text",icon="ui/icons/special.png",text=this.m.OEEffect},
            {id=26,type="hint",icon="ui/icons/action_points.png",text="Lasts for the next battle this brother enters. One Exchange draught at a time."},
            {id=65,type="text",text="Right-click or drag onto a living brother to drink. Refused doses are not consumed."},
            {id=27,type="hint",icon="ui/tooltips/warning.png",text="Overindulgence may lead to sickness"}];
    },
    function playInventorySound(eventType){this.Sound.play("sounds/bottle_01.wav",this.Const.Sound.Volume.Inventory);},
    function onUse(actor,item=null) {
        if(this.isConsumed() || this.isGarbage() || actor==null || item!=null || !actor.isAlive() || actor.isDying() || actor.getSkills().hasSkill("effects.oe_exchange_draught"))return false;
        local effect=this.new("scripts/skills/effects/oe_exchange_draught_effect");effect.configure(this.m.OEDose);
        if(this.Tactical.isActive() && actor.isPlacedOnMap())effect.m.OECountingBattle=true;
        actor.getSkills().add(effect);
        if(!actor.getSkills().hasSkill("effects.oe_exchange_draught"))return false;
        this.Sound.play("sounds/combat/drink_01.wav",this.Const.Sound.Volume.Inventory);
        this.Const.Tactical.Common.checkDrugEffect(actor);return true;
    }
});
