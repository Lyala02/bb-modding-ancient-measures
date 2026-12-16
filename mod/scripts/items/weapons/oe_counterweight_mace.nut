// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_counterweight_mace <- this.inherit("scripts/items/weapons/winged_mace",{
    m={},
    function create(){this.winged_mace.create();this.m.ID="weapon.oe_counterweight_mace";this.m.Name="Counterweight Mace";
        this.m.Description="A small weight below the grip brings the flanged head back into line. A handy weapon for repeated blows, if a little light in the head.";
        this.m.RegularDamage=35;
        this.m.RegularDamageMax=50;
        this.m.StaminaModifier=-8;
        this.m.Icon="old_exchange/counterweight_mace_70x70.png";this.m.IconLarge="old_exchange/counterweight_mace.png";this.m.ArmamentIcon="icon_oe_counterweight_mace";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.knock_out"){skill.m.FatigueCost-=2;}
        this.weapon.addSkill(skill);
    },
    function getTooltip(){local rows=this.winged_mace.getTooltip();rows.push({id=28,type="text",icon="ui/icons/special.png",text="Knock Out: -2 base Fatigue."});return rows;}
});
