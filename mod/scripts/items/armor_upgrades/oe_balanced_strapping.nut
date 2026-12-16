// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_balanced_strapping <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{
    m={},function create(){this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_balanced_strapping";this.m.Name="Balanced Strapping";
        this.m.Description="Broad straps and well-placed buckles spread the burden of an armor across the shoulders. It still weighs what it weighs.";this.m.ArmorDescription="Broad straps and well-placed buckles spread the burden of an armor across the shoulders. It still weighs what it weighs.";
        this.m.Icon="old_exchange/balanced_strapping_70x70.png";this.m.IconLarge=this.m.Icon;
        this.m.OverlayIcon="armor_upgrades/icon_upgrade_13.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_13.png";
        this.m.SpriteBack="upgrade_13_back";
        this.m.SpriteDamagedBack="upgrade_13_back_damaged";
        this.m.SpriteCorpseBack="upgrade_13_back_dead";
        this.m.ConditionModifier=0;this.m.StaminaModifier=0;this.m.Value=350;
    },
    function getTooltip(){local rows=this.armor_upgrade.getTooltip();rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="0 added armor; 0 equipment Fatigue cost. Recovers up to 2 points of this armor's equipment Fatigue penalty; cannot grant positive Fatigue."});return rows;},
    function onArmorTooltip(rows){rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="Recovers up to 2 points of this armor's equipment Fatigue penalty; cannot grant positive Fatigue."});},
    function onAdded(){this.m.StaminaModifier=-this.Math.min(2,this.Math.max(0,-this.getArmor().m.StaminaModifier));this.armor_upgrade.onAdded();}
    function onDeserialize(input){this.armor_upgrade.onDeserialize(input);this.m.StaminaModifier=-this.Math.min(2,this.Math.max(0,-this.m.PreviousStamina));}
});
