// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_cartmans_hanger <- this.inherit("scripts/items/weapons/falchion",{
    m={},
    function create(){this.falchion.create();this.m.ID="weapon.oe_cartmans_hanger";this.m.Name="Cartman's Hanger";
        this.m.Description="A thick-backed hanger carried beneath a wagon seat. Its edge bites into armor rather better than the man behind it.";
        this.m.RegularDamage=35;
        this.m.RegularDamageMax=40;
        this.m.ArmorDamageMult=0.9;
        this.m.DirectDamageMult=0.15;
        this.m.Icon="old_exchange/cartmans_hanger_70x70.png";this.m.IconLarge="old_exchange/cartmans_hanger.png";this.m.ArmamentIcon="icon_oe_cartmans_hanger";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.slash")skill.m.DirectDamageMult+=-0.05;
        this.weapon.addSkill(skill);
    }
});
