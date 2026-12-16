// Actual native town presentation with its frontend acknowledgement withheld.
::OEDispatchPending <- {Hold=false,Held=0};
local A=::OEDispatchPending,B=::AgentBridge;
B.Hooks.hook("scripts/ui/screens/world/world_town_screen",function(q){
    q.onScreenShown=@(__original)function(){
        local A=::OEDispatchPending,O=::OldExchangeRuntime;
        if(A.Hold && ::AgentBridge.owned() && O.Ready){
            local s=O.Store.capture().State,town=O.Native.unwrap(this.getTown());
            if(s.JobStatus=="active" && s.JobKind=="dispatch" && town!=null && town.getID()==s.JobTown){A.Held++;return;}
        }
        return __original();
    };
});
B.register("audit.pending_setup",function(args){
    local O=::OldExchangeRuntime,c=O.Store.capture(),s=c.State,anchor=null,dispatch=null;
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer())t.setDiscovered(true);
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer()){
        local d=O.Native.selectDispatch(s,t);if(d!=null){anchor=t;dispatch=d;break;}}
    if(anchor==null || O.Native.day()!=31)throw "No day-31 native dispatch route";
    ::World.State.getPlayer().setPos(anchor.getTile().Pos);
    if(!O.Core.intro(s,10,true) || !O.Core.open(s,13,anchor.getID(),anchor.getName(),0)
        || !O.Core.open(s,31,anchor.getID(),anchor.getName(),0,dispatch.ID,dispatch.Name))throw "Synthetic dispatch appointment refused";
    O.Native.prepareStock(s);O.Store.save(c,s);
    return {Synthetic=true,Anchor=anchor.getID(),Destination=dispatch.ID,State=O.Store.capture().State};
});
B.register("audit.pending_hold",function(args){::OEDispatchPending.Hold=args.Enabled;return {Hold=::OEDispatchPending.Hold,Held=::OEDispatchPending.Held};},"owned");
B.register("audit.pending_state",function(args){
    local O=::OldExchangeRuntime,w=::World.State;
    return {State=O.Store.capture().State,Held=::OEDispatchPending.Held,Proof=O.Native.TownProof!=null,TownVisible=w.m.WorldTownScreen.isVisible(),Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
},"owned");
B.register("audit.pending_save",function(args){
    local w=::World.State,name=::World.Assets.getName()+"_"+::World.Assets.getCampaignID();
    if(!::World.Assets.isIronman() || !::OEDispatchPending.Hold || ::OEDispatchPending.Held<1)throw "Unconfirmed owned Ironman town required";
    w.autosave();return {Name=name};
},"owned");
B.register("audit.pending_town_exit",function(args){::World.State.town_screen_main_dialog_module_onLeaveButtonClicked();return true;},"owned");
