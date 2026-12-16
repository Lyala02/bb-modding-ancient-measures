this.oe_close_cast_net <- this.inherit("scripts/items/tools/reinforced_throwing_net",{
    m={},function create(){this.reinforced_throwing_net.create();this.m.ID="tool.oe_close_cast_net";this.m.Name="Close-Cast Net";this.m.Description="A close-woven, reinforced net with shortened casting cords. Easier to throw, provided the quarry is close.";
        this.m.RangeMax=2;this.m.Icon="old_exchange/close_cast_net_70x70.png";this.m.IconLarge="old_exchange/close_cast_net.png";this.m.ArmamentIcon="icon_oe_close_cast_net";
    },
    function addSkill(skill){
        if(skill.getID()=="actives.throw_net"){skill.m.FatigueCost-=5;skill.m.MaxRange=2;}
        this.weapon.addSkill(skill);
    },
    function getTooltip(){
        local rows=this.reinforced_throwing_net.getTooltip();
        foreach(row in rows)if("text" in row && row.text.find("Chance to break free is reduced by")!=null)
            row.text="Reduces the target's chance to break free by 15 points.";
        rows.push({id=26,type="text",icon="ui/icons/fatigue.png",text="Throw Net: 4 Action Points, 20 base Fatigue."});
        return rows;
    }
});
