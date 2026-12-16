// Six base-game templates; native details are snapshotted before a visit is saved.
::OldExchangeRuntime.Catalogue <- {
    RefitArmors=[
        ["armor.body.basic_mail_shirt","scripts/items/armor/basic_mail_shirt"],
        ["armor.body.mail_shirt","scripts/items/armor/mail_shirt"],
        ["armor.body.mail_hauberk","scripts/items/armor/mail_hauberk"],
        ["armor.body.reinforced_mail_hauberk","scripts/items/armor/reinforced_mail_hauberk"],
        ["armor.body.coat_of_scales","scripts/items/armor/coat_of_scales"],
        ["armor.body.coat_of_plates","scripts/items/armor/coat_of_plates"],
        ["armor.body.black_leather","scripts/items/armor/named/black_leather_armor"],
        ["armor.body.blue_studded_mail","scripts/items/armor/named/blue_studded_mail_armor"],
        ["armor.body.brown_coat_of_plates","scripts/items/armor/named/brown_coat_of_plates_armor"],
        ["armor.body.golden_scale","scripts/items/armor/named/golden_scale_armor"],
        ["armor.body.green_coat_of_plates","scripts/items/armor/named/green_coat_of_plates_armor"],
        ["armor.body.heraldic_mail","scripts/items/armor/named/heraldic_mail_armor"]
    ],
    RefitUpgrades=[
        ["armor_upgrade.leather_neckguard","scripts/items/armor_upgrades/leather_neckguard_upgrade",10,0],
        ["armor_upgrade.mail_patch","scripts/items/armor_upgrades/mail_patch_upgrade",20,2],
        ["armor_upgrade.metal_plating","scripts/items/armor_upgrades/metal_plating_upgrade",30,3],
        ["armor_upgrade.joint_cover","scripts/items/armor_upgrades/joint_cover_upgrade",30,3],
        ["armor_upgrade.additional_padding","scripts/items/armor_upgrades/additional_padding_upgrade",0,2],
        ["armor_upgrade.bone_platings","scripts/items/armor_upgrades/bone_platings_upgrade",0,2]
    ],
    function refit(s) {
        if(s.Visit<1)throw "Invalid transfer appointment";
        s.O2_Kind="refit";s.O2_Name="Transfer Armor Attachment";s.O2_Price=1;
        s.O2_Icon="ui/icons/armor_body.png";s.O2_ScriptA="";s.O2_ScriptB="";s.O2_CountA=0;s.O2_CountB=0;
        s.O2_Text="";
        s.O2_Details="Move one attachment. Fully repaired stash armors; bare recipient. Both stay yours. Once per visit.";
    },
    // Constructor IDs from the unconditional native named pools; no generation or DLC import.
    NamedIDs={
        weapon=["weapon.named_axe","weapon.named_billhook","weapon.named_cleaver","weapon.named_dagger","weapon.named_flail","weapon.named_greataxe","weapon.named_greatsword","weapon.named_longaxe","weapon.named_mace","weapon.named_spear","weapon.named_sword","weapon.named_two_handed_hammer","weapon.named_warbrand","weapon.named_warhammer","weapon.named_pike","weapon.named_estoc","weapon.named_poleaxe","weapon.named_exesword","weapon.named_crossbow","weapon.named_javelin","weapon.named_throwing_axe","weapon.named_warbow"],
        shield=["shield.named_dragon","shield.named_full_metal_heater","shield.named_golden_round","shield.named_red_white","shield.named_rider_on_horse","shield.named_wing","shield.named_bandit_kite_shield","shield.named_bandit_heater"],
        armor=["armor.body.black_leather","armor.body.blue_studded_mail","armor.body.brown_coat_of_plates","armor.body.golden_scale","armor.body.green_coat_of_plates","armor.body.heraldic_mail"],
        helmet=["armor.head.golden_feathers","armor.head.heraldic_mail","armor.head.nasal_feather","armor.head.sallet_green","armor.head.wolf"]
    },
    function categoryText(category){return category=="armor" ? "named body armor":"named "+category;},
    function cache(s,id,category) {
        local C=::OldExchangeRuntime.Core;
        if(!C.leadVisit(s.Visit) || !C.integer(id,1) || !C.category(category))throw "Invalid lead selection";
        s.O0_ScriptA="";s.O0_ScriptB="";s.O0_CountA=0;s.O0_CountB=0;s.O0_Variant=0;
        s.O0_Kind="cache";s.O0_Name="Verified Cache Lead";s.O0_Price=3;s.O0_Target=id;s.O0_Category=category;
        s.O0_Text=s.Broker==0 ? "The Factor has traced a stolen consignment: "+this.categoryText(category)+" held in an outlaw camp."
            :"The Wayfinder has checked a field report: "+this.categoryText(category)+" held in an outlaw camp.";
        s.O0_Icon="ui/icons/scroll_01.png";
        s.O0_Details="A camp holding "+this.categoryText(category)+", checked at delivery. Quality and defenders unknown. Later events may change the camp; loot is not reserved.";
    },
    Equipment=[
        {Name="Arming Sword",Script="scripts/items/weapons/arming_sword",Price=3,Icon="ui/items/weapons/melee/sword_02_70x70.png",
            Text="A household blade from a settled claim."},
        {Name="Heater Shield",Script="scripts/items/shields/heater_shield",Price=2,Icon="",
            Text="Worn paint, sound boards. Released against a claim."},
        {Name="Kite Shield",Script="scripts/items/shields/kite_shield",Price=2,Icon="",
            Text="A caravan master's spare. Its old debt is settled."},
        {Name="Fighting Spear",Script="scripts/items/weapons/fighting_spear",Price=3,Icon="ui/items/weapons/melee/spear_03_70x70.png",
            Text="A retired guard's spear, cleaned and reset."},
        {Name="Pike",Script="scripts/items/weapons/pike",Price=3,Icon="ui/items/weapons/melee/pike_01_70x70.png",
            Text="A northern watchman's pike. Its claim is settled."},
        {Name="Light Crossbow",Script="scripts/items/weapons/light_crossbow",Price=3,Icon="ui/items/weapons/ranged/crossbow_02_70x70.png",
            Text="A scout's crossbow. Bolts sold separately."}
    ],
    function broker(s) {
        return s.Broker==0 ? {Name="The Factor",Portrait="gfx/ui/old_exchange/oe_broker_420.png",Event="gfx/ui/events/oe_broker.png",
            Voice="The Factor keeps his ledger clear of the goods. He checks the account before moving a single mark."}
            :{Name="The Wayfinder",Portrait="gfx/ui/old_exchange/oe_wayfinder_420.png",Event="gfx/ui/events/oe_wayfinder.png",
            Voice="The Wayfinder checks the dates on her road reports. Ask where a thing must go before agreeing to carry it."};
    },
    function equipmentIndex(script) {foreach(i,e in this.Equipment)if(e.Script==script)return i;return null;},
    function allowed(script) {return this.equipmentIndex(script)!=null || ["scripts/items/tools/throwing_net","scripts/items/accessory/bandage_item"].find(script)!=null;},
    function validVariant(script,variant) {
        if(typeof variant!="integer")return false;
        if(script=="scripts/items/shields/heater_shield")return variant>=1 && variant<=11;
        if(script=="scripts/items/shields/kite_shield")return variant>=0 && variant<=9;
        return variant==0;
    },
    function equipment(s,p,index,price=null) {
        local e=this.Equipment[index],seed=::OldExchangeRuntime.Core.visitSeed(s);
        s[p+"Kind"]="item";s[p+"Price"]=price==null ? e.Price:price;
        s[p+"Name"]=e.Name;s[p+"Text"]=e.Text;s[p+"Icon"]=e.Icon;s[p+"ScriptA"]=e.Script;s[p+"CountA"]=1;
        s[p+"Details"]="In perfect condition.";
        if(index==1 || index==2) {
            local variant=index==1 ? 1+(seed%11):seed%10;
            s[p+"Variant"]=variant;local digits=variant<10 ? "0"+variant:variant.tostring();
            s[p+"Icon"]="ui/items/shields/icon_"+(index==1 ? "heater":"kite")+"_shield_"+digits+".png";
        }
    },
    function populate(s,target) {
        for(local i=0;i<3;i++) {
            local p="O"+i+"_";
            s[p+"Status"]="open";s[p+"Target"]=0;s[p+"ScriptA"]="";s[p+"ScriptB"]="";
            s[p+"CountA"]=0;s[p+"CountB"]=0;s[p+"Variant"]=0;s[p+"Details"]="";s[p+"Category"]="";
        }
        local pool=s.Broker==0 ? [0,1,2]:[3,4,5],choices=[];
        foreach(i in pool)if(this.Equipment[i].Script!=s.PreviousEquipment)choices.push(i);
        local index=choices[::OldExchangeRuntime.Core.visitSeed(s)%choices.len()];
        this.equipment(s,"O1_",index);
        if(typeof target=="integer" && target>0) {
            s.O0_Kind="survey";s.O0_Name="Sealed Survey";s.O0_Price=1;s.O0_Target=target;
            s.O0_Text="An unmarked outlaw camp. Location only; loot unknown.";
            s.O0_Icon="ui/icons/scroll_01.png";s.O0_Details="Reveals one camp. Loot and defenders unknown.";
        } else {
            local fallback=index==1 ? 2:index==2 ? 1:1+::OldExchangeRuntime.Core.visitSeed(s)%2;
            this.equipment(s,"O0_",fallback,2);
        }
        s.O2_Kind="item";s.O2_Name="Broker's Supplies";s.O2_Price=1;
        s.O2_Text="Two nets, one bandage. Three stash slots needed.";
        s.O2_Details="Two throwing nets and one bandage.";
        s.O2_Icon="ui/items/tools/throwing_net_70x70.png";
        s.O2_ScriptA="scripts/items/tools/throwing_net";s.O2_CountA=2;
        s.O2_ScriptB="scripts/items/accessory/bandage_item";s.O2_CountB=1;
    }
};
