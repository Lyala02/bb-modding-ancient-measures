// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_runners_padding <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{
    m={},function create(){this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_runners_padding";this.m.Name="Runner's Padding";
        this.m.Description="Thin pads keep buckles and edges from catching when the wearer moves. A small comfort for a man who must be quick.";this.m.ArmorDescription="Thin pads keep buckles and edges from catching when the wearer moves. A small comfort for a man who must be quick.";
        this.m.Icon="old_exchange/runners_padding_70x70.png";this.m.IconLarge=this.m.Icon;
        this.m.OverlayIcon="armor_upgrades/icon_upgrade_03.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_03.png";
        this.m.SpriteBack="upgrade_03_back";
        this.m.SpriteDamagedBack="upgrade_03_back";
        this.m.SpriteCorpseBack="upgrade_03_back_dead";
        this.m.SpriteFront="upgrade_03_front";
        this.m.SpriteDamagedFront="upgrade_03_front_damaged";
        this.m.SpriteCorpseFront="upgrade_03_front_dead";
        this.m.ConditionModifier=10;this.m.StaminaModifier=1;this.m.Value=350;
    },
    function getTooltip(){local rows=this.armor_upgrade.getTooltip();rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="10 added armor; 1 equipment Fatigue cost. +5 Initiative while the armor is equipped."});return rows;},
    function onArmorTooltip(rows){rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="+5 Initiative while the armor is equipped."});},
    function onUpdateProperties(p){p.Initiative+=5;}
});
