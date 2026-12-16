// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_butted_plates <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{
    m={},function create(){this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_butted_plates";this.m.Name="Butted Plates";
        this.m.Description="Small iron plates laid edge to edge over a backing of leather. No masterwork, but sound protection for its weight.";this.m.ArmorDescription="Small iron plates laid edge to edge over a backing of leather. No masterwork, but sound protection for its weight.";
        this.m.Icon="old_exchange/butted_plates_70x70.png";this.m.IconLarge=this.m.Icon;
        this.m.OverlayIcon="armor_upgrades/icon_upgrade_12.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_12.png";
        this.m.SpriteBack="upgrade_12_back";
        this.m.SpriteDamagedBack="upgrade_12_back_damaged";
        this.m.SpriteCorpseBack="upgrade_12_back_dead";
        this.m.ConditionModifier=25;this.m.StaminaModifier=2;this.m.Value=350;
    },
    function getTooltip(){local rows=this.armor_upgrade.getTooltip();rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="+25 armor durability; -2 maximum Fatigue."});return rows;},
    function onArmorTooltip(rows){rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="+25 armor durability; -2 maximum Fatigue."});}
});
