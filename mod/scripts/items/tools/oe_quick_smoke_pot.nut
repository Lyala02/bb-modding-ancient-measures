this.oe_quick_smoke_pot <- this.inherit("scripts/items/tools/smoke_bomb_item",{
    m={},function create(){this.smoke_bomb_item.create();this.m.ID="tool.oe_quick_smoke_pot";this.m.Name="Quick Smoke Pot";this.m.Description="A squat smoke pot with a broad neck and a strip of cord. Easy to cast a short distance; the smoke is no less thick.";
        this.m.RangeMax=2;this.m.Icon="old_exchange/quick_smoke_pot_70x70.png";this.m.IconLarge="old_exchange/quick_smoke_pot.png";this.m.ArmamentIcon="icon_oe_quick_smoke_pot";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.throw_smoke_bomb"){skill.m.FatigueCost-=5;skill.m.MaxRange=2;}
        this.weapon.addSkill(skill);
    },
    function getTooltip(){
        local rows=this.smoke_bomb_item.getTooltip();
        rows.push({id=26,type="text",icon="ui/icons/fatigue.png",text="Throw Smoke Pot: 5 Action Points, 15 base Fatigue."});
        return rows;
    }
});
