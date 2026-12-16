// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_blackwood_bow <- this.inherit("scripts/items/weapons/hunting_bow",{
    m={},
    function create(){this.hunting_bow.create();this.m.ID="weapon.oe_blackwood_bow";this.m.Name="Blackwood Bow";
        this.m.Description="A dark bow with a carefully bound grip. A patient archer can hold a fine line with it, at the cost of a longer, tiring draw.";
        this.m.RegularDamage=35;
        this.m.RegularDamageMax=55;
        this.m.Icon="old_exchange/blackwood_bow_70x70.png";this.m.IconLarge="old_exchange/blackwood_bow.png";this.m.ArmamentIcon="icon_oe_blackwood_bow";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.aimed_shot"){skill.m.FatigueCost+=2;skill.m.AdditionalAccuracy <- skill.m.AdditionalAccuracy+5;local original=skill.onAfterUpdate;skill.onAfterUpdate=function(p){original.call(this,p);this.m.AdditionalAccuracy+=5;};}
        this.weapon.addSkill(skill);
    },
    function getTooltip(){local rows=this.hunting_bow.getTooltip();rows.push({id=28,type="text",icon="ui/icons/special.png",text="Aimed Shot: +5 hit chance points; +2 base Fatigue."});return rows;}
});
