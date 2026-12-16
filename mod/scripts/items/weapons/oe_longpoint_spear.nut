// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_longpoint_spear <- this.inherit("scripts/items/weapons/fighting_spear",{
    m={},
    function create(){this.fighting_spear.create();this.m.ID="weapon.oe_longpoint_spear";this.m.Name="Longpoint Spear";
        this.m.Description="A slim spearhead fitted to a carefully straightened shaft. Placing the point is easy enough; keeping it steady takes work.";
        this.m.RegularDamage=30;
        this.m.RegularDamageMax=35;
        this.m.Icon="old_exchange/longpoint_spear_70x70.png";this.m.IconLarge="old_exchange/longpoint_spear.png";this.m.ArmamentIcon="icon_oe_longpoint_spear";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.thrust"){skill.m.FatigueCost+=2;local original=skill.getHitChanceModifier;skill.getHitChanceModifier=function(){return original.call(this)+5;};}
        this.weapon.addSkill(skill);
    },
    function getTooltip(){local rows=this.fighting_spear.getTooltip();rows.push({id=28,type="text",icon="ui/icons/special.png",text="Thrust: +5 hit chance points; +2 base Fatigue."});return rows;}
});
