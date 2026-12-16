// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_narrowblade <- this.inherit("scripts/items/weapons/arming_sword",{
    m={},
    function create(){this.arming_sword.create();this.m.ID="weapon.oe_narrowblade";this.m.Name="Factor's Narrowblade";
        this.m.Description="A narrow blade made for finding the gaps in mail. Light in the hand, it gives up some weight in the cut.";
        this.m.RegularDamage=35;
        this.m.RegularDamageMax=40;
        this.m.DirectDamageMult=0.25;
        this.m.StaminaModifier=-5;
        this.m.Icon="old_exchange/narrowblade_70x70.png";this.m.IconLarge="old_exchange/narrowblade.png";this.m.ArmamentIcon="icon_oe_narrowblade";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.slash")skill.m.DirectDamageMult+=0.05;
        this.weapon.addSkill(skill);
    }
});
