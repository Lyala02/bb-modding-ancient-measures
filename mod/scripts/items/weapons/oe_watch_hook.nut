// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_watch_hook <- this.inherit("scripts/items/weapons/billhook",{
    m={},
    function create(){this.billhook.create();this.m.ID="weapon.oe_watch_hook";this.m.Name="Watchman's Hook";
        this.m.Description="A shortened bill with a heavy hook and a stout crosspiece. It is easier to keep between oneself and trouble, though it strikes with less force.";
        this.m.RegularDamage=55;
        this.m.RegularDamageMax=75;
        this.m.StaminaModifier=-12;
        this.m.Icon="old_exchange/watch_hook_70x70.png";this.m.IconLarge="old_exchange/watch_hook.png";this.m.ArmamentIcon="icon_oe_watch_hook";
    },
    function onUpdateProperties(p){this.billhook.onUpdateProperties(p);if(this.isEquipped())p.MeleeDefense+=3;},
    function getTooltip(){local rows=this.billhook.getTooltip();rows.push({id=28,type="text",icon="ui/icons/special.png",text="+3 Melee Defence while equipped."});return rows;}
});
