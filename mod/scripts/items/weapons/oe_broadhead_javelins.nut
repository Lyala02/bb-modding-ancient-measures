// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_broadhead_javelins <- this.inherit("scripts/items/weapons/javelin",{
    m={},
    function create(){this.javelin.create();this.m.ID="weapon.oe_broadhead_javelins";this.m.Name="Broadhead Javelins";
        this.m.Description="Four javelins tipped with broad iron heads. They tear at armor well enough, but their weight leaves less room in the bundle.";
        this.m.RegularDamage=30;
        this.m.RegularDamageMax=40;
        this.m.ArmorDamageMult=0.9;
        this.m.DirectDamageMult=0.35;
        this.m.Ammo=4;
        this.m.AmmoMax=4;
        this.m.Icon="old_exchange/broadhead_javelins_70x70.png";this.m.IconLarge="old_exchange/broadhead_javelins.png";this.m.ArmamentIcon="icon_oe_broadhead_javelins";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.throw_javelin")skill.m.DirectDamageMult+=-0.1;
        this.weapon.addSkill(skill);
    },
    function setAmmo(amount){
        this.weapon.setAmmo(amount);
        this.m.Name=this.m.Ammo>0 ? "Broadhead Javelins":"Broadhead Javelins (Empty)";
        this.m.Icon=this.m.Ammo>0 ? "old_exchange/broadhead_javelins_70x70.png":"weapons/ranged/javelins_01_bag_70x70.png";
        this.m.IconLarge=this.m.Ammo>0 ? "old_exchange/broadhead_javelins.png":"weapons/ranged/javelins_01_bag.png";
        this.m.ShowArmamentIcon=this.m.Ammo>0;this.updateAppearance();
    }
});
