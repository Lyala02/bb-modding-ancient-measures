// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_narrowbit_axe <- this.inherit("scripts/items/weapons/fighting_axe",{
    m={},
    function create(){this.fighting_axe.create();this.m.ID="weapon.oe_narrowbit_axe";this.m.Name="Narrowbit Axe";
        this.m.Description="A narrow axe with a long, keen beard. It finds flesh through broken mail, but lacks the broad bite of a fighting axe.";
        this.m.RegularDamage=35;
        this.m.RegularDamageMax=50;
        this.m.DirectDamageMult=0.35;
        this.m.ArmorDamageMult=1.15;
        this.m.Icon="old_exchange/narrowbit_axe_70x70.png";this.m.IconLarge="old_exchange/narrowbit_axe.png";this.m.ArmamentIcon="icon_oe_narrowbit_axe";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.chop")skill.m.DirectDamageMult+=0.05;
        this.weapon.addSkill(skill);
    }
});
