// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_waxed_quilting <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{
    m={},function create(){this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_waxed_quilting";this.m.Name="Waxed Quilting";
        this.m.Description="Thick quilted cloth, stiffened with wax and worn beneath the outer layers. An arrow has one more thing to work through.";this.m.ArmorDescription="Thick quilted cloth, stiffened with wax and worn beneath the outer layers. An arrow has one more thing to work through.";
        this.m.Icon="old_exchange/waxed_quilting_70x70.png";this.m.IconLarge=this.m.Icon;
        this.m.OverlayIcon="armor_upgrades/icon_upgrade_03.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_03.png";
        this.m.SpriteBack="upgrade_03_back";
        this.m.SpriteDamagedBack="upgrade_03_back";
        this.m.SpriteCorpseBack="upgrade_03_back_dead";
        this.m.SpriteFront="upgrade_03_front";
        this.m.SpriteDamagedFront="upgrade_03_front_damaged";
        this.m.SpriteCorpseFront="upgrade_03_front_dead";
        this.m.ConditionModifier=10;this.m.StaminaModifier=2;this.m.Value=350;
    },
    function getTooltip(){local rows=this.armor_upgrade.getTooltip();rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="10 added armor; 2 equipment Fatigue cost. Reduces damage from ranged body hits by 5%."});return rows;},
    function onArmorTooltip(rows){rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="Reduces damage from ranged body hits by 5%."});},
    function onBeforeDamageReceived(attacker,skill,hit,p){if(hit.BodyPart==this.Const.BodyPart.Body && skill!=null && skill.isRanged())p.DamageReceivedRangedMult*=0.95;}
});
