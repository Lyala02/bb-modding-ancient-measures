// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_rivet_hammer <- this.inherit("scripts/items/weapons/warhammer",{
    m={},
    function create(){this.warhammer.create();this.m.ID="weapon.oe_rivet_hammer";this.m.Name="Rivet Hammer";
        this.m.Description="An armorer's heavy striking face, set opposite a short beak. Good for spoiling plate; less good for reaching what lies beneath it.";
        this.m.RegularDamage=25;
        this.m.RegularDamageMax=35;
        this.m.ArmorDamageMult=3.0;
        this.m.DirectDamageMult=0.4;
        this.m.Icon="old_exchange/rivet_hammer_70x70.png";this.m.IconLarge="old_exchange/rivet_hammer.png";this.m.ArmamentIcon="icon_oe_rivet_hammer";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.hammer")skill.m.DirectDamageMult+=-0.1;
        this.weapon.addSkill(skill);
    }
});
