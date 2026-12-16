// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_cross_stitched_lining <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{
    m={},function create(){this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_cross_stitched_lining";this.m.Name="Cross-Stitched Lining";
        this.m.Description="A close-stitched lining with an old marching prayer hidden in its seams. Whoever made it took some care.";this.m.ArmorDescription="A close-stitched lining with an old marching prayer hidden in its seams. Whoever made it took some care.";
        this.m.Icon="old_exchange/cross_stitched_lining_70x70.png";this.m.IconLarge=this.m.Icon;
        this.m.OverlayIcon="armor_upgrades/icon_upgrade_03.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_03.png";
        this.m.SpriteBack="upgrade_03_back";
        this.m.SpriteDamagedBack="upgrade_03_back";
        this.m.SpriteCorpseBack="upgrade_03_back_dead";
        this.m.SpriteFront="upgrade_03_front";
        this.m.SpriteDamagedFront="upgrade_03_front_damaged";
        this.m.SpriteCorpseFront="upgrade_03_front_dead";
        this.m.ConditionModifier=0;this.m.StaminaModifier=1;this.m.Value=350;
    },
    function getTooltip(){local rows=this.armor_upgrade.getTooltip();rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="0 added armor; 1 equipment Fatigue cost. +5 Resolve while the armor is equipped."});return rows;},
    function onArmorTooltip(rows){rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="+5 Resolve while the armor is equipped."});},
    function onUpdateProperties(p){p.Bravery+=5;}
});
