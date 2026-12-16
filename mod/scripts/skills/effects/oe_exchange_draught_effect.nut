// Explicitly serialized preparation: opening a company screen or reserve cleanup is not a battle.
this.oe_exchange_draught_effect <- this.inherit("scripts/skills/skill",{
    m={OEDose=0,OECountingBattle=false},
    function create() {
        this.m.ID="effects.oe_exchange_draught";this.m.Name="Exchange Draught";
        this.m.Icon="skills/status_effect_90.png";this.m.IconMini="status_effect_90_mini";
        this.m.Type=this.Const.SkillType.StatusEffect | this.Const.SkillType.DrugEffect;
        this.m.Order=this.Const.SkillOrder.Perk;this.m.IsActive=false;
        this.m.IsSerialized=true;this.m.IsRemovedAfterBattle=false;this.m.IsStacking=false;
    },
    function configure(dose) {
        if(typeof dose!="integer" || dose<0 || dose>3)throw "Invalid Exchange dose";
        this.m.OEDose=dose;this.m.Name=["Stillhand Draught","Bitter Courage","Long Breath","Guard's Cordial"][dose];
        this.m.Icon="ui/items/old_exchange/"+["stillhand_draught","bitter_courage","long_breath","guards_cordial"][dose]+"_70x70.png";
    },
    function getDescription(){return "A measured dose from the Old Exchange. Its effects will pass after this brother's next battle.";},
    function getTooltip() {
        local rows=this.skill.getTooltip();rows.push({id=25,type="text",icon="ui/icons/special.png",
            text=["+5 Ranged Skill; -5 Melee Skill.","+10 Resolve; -5 Initiative.","+10 maximum Fatigue; -5 Initiative. Does not remove accumulated Fatigue.","+3 Melee Defence; -10 Initiative."][this.m.OEDose]});
        rows.push({id=26,type="hint",icon="ui/icons/action_points.png",text="Lasts for the next battle this brother enters."});return rows;
    },
    function onUpdate(p) {
        switch(this.m.OEDose) {
            case 0:p.RangedSkill+=5;p.MeleeSkill-=5;break;
            case 1:p.Bravery+=10;p.Initiative-=5;break;
            case 2:p.Stamina+=10;p.Initiative-=5;break;
            case 3:p.MeleeDefense+=3;p.Initiative-=10;break;
        }
    },
    function onCombatStarted(){this.m.OECountingBattle=true;},
    function onCombatFinished(){if(this.m.OECountingBattle)this.removeSelf();},
    function onSerialize(out){this.skill.onSerialize(out);out.writeU8(this.m.OEDose);out.writeBool(this.m.OECountingBattle);},
    function onDeserialize(input){this.skill.onDeserialize(input);this.configure(input.readU8());this.m.OECountingBattle=input.readBool();}
});
