// Native overlay resources are installed dependencies; no native pixels are redistributed.
this.oe_mail_gussets <- this.inherit("scripts/items/armor_upgrades/armor_upgrade",{
    m={},function create(){this.armor_upgrade.create();this.m.ID="armor_upgrade.oe_mail_gussets";this.m.Name="Mail Gussets";
        this.m.Description="Small rings sewn into the gaps beneath the arms. A little more iron where a bad wound often begins.";this.m.ArmorDescription="Small rings sewn into the gaps beneath the arms. A little more iron where a bad wound often begins.";
        this.m.Icon="old_exchange/mail_gussets_70x70.png";this.m.IconLarge=this.m.Icon;
        this.m.OverlayIcon="armor_upgrades/icon_upgrade_09.png";this.m.OverlayIconLarge="armor_upgrades/inventory_upgrade_09.png";
        this.m.SpriteBack="upgrade_09_back";
        this.m.SpriteDamagedBack="upgrade_09_back_damaged";
        this.m.SpriteCorpseBack="upgrade_09_back_dead";
        this.m.ConditionModifier=20;this.m.StaminaModifier=3;this.m.Value=350;
    },
    function getTooltip(){local rows=this.armor_upgrade.getTooltip();rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="20 added armor; 3 equipment Fatigue cost. Body hits require 5% more damage to cause an injury."});return rows;},
    function onArmorTooltip(rows){rows.push({id=25,type="text",icon="ui/icons/armor_body.png",text="Body hits require 5% more damage to cause an injury."});},
    function onBeforeDamageReceived(attacker,skill,hit,p){if(hit.BodyPart==this.Const.BodyPart.Body)hit.InjuryThresholdMult*=1.05;}
});
