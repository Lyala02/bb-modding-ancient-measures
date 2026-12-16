// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_seamknife <- this.inherit("scripts/items/weapons/rondel_dagger",{
    m={},
    function create(){this.rondel_dagger.create();this.m.ID="weapon.oe_seamknife";this.m.Name="Seamknife";
        this.m.Description="A thin, stiff knife with a plain wooden grip. Made for patient work along the seams of armor, rather than a deep, hurried wound.";
        this.m.RegularDamage=15;
        this.m.RegularDamageMax=35;
        this.m.Icon="old_exchange/seamknife_70x70.png";this.m.IconLarge="old_exchange/seamknife.png";this.m.ArmamentIcon="icon_oe_seamknife";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.puncture"){skill.m.FatigueCost-=2;}
        this.weapon.addSkill(skill);
    },
    function getTooltip(){local rows=this.rondel_dagger.getTooltip();rows.push({id=28,type="text",icon="ui/icons/special.png",text="Puncture: -2 base Fatigue."});return rows;}
});
