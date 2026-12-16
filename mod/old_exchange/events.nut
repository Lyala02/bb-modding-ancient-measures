::OldExchangeRuntime.Events <- {
    function eligible(intro) {
        try {
        local O=::OldExchangeRuntime;
        if(!O.Ready || !O.Native.idle() || ::World.Contracts.getActiveContract()!=null)return false;
        if(!O.State.getPlayer().getTile().HasRoad || O.Native.anchor()==null)return false;
        local s=O.Store.capture().State,day=O.Native.day();
        return intro ? !s.IntroPaid && day>=s.IntroNext && !s.Blocked:O.Core.canVisit(s,day);
        }catch(e){::OldExchangeRuntime.Native.disable(e);return false;}
    },
    function prepareSafe(event,intro) {
        event.m.OEFailed=false;
        try {
            if(!::OldExchangeRuntime.Ready)throw "Exchange campaign is unavailable";
            this.prepare(event,intro);return true;
        } catch(e) {
            event.m.OEFailed=true;event.m.OEEpoch=-1;
            ::OldExchangeRuntime.Native.disable(e);return false;
        }
    },
    function prepare(event,intro) {
        local O=::OldExchangeRuntime;event.m.OEEpoch=O.Epoch;
        if(intro)return;
        local c=O.Store.capture(),s=c.State,town=O.Native.anchor();
        if(town==null || !O.Core.canVisit(s,O.Native.day()))throw "Broker meeting changed";
        local next=clone s;next.Visit=O.Core.next(s.Visit);
        local lead=O.Native.selectLead(next,town);
        local target=lead==null ? O.Native.selectTarget(next):lead.ID,dispatch=O.Native.selectDispatch(next,town),verification=O.FieldReport.select(next,town);
        if(!O.Store.current(c))throw "Broker campaign changed";
        if(O.Core.open(s,O.Native.day(),town.getID(),town.getName(),target,dispatch==null ? 0:dispatch.ID,dispatch==null ? "":dispatch.Name)) {
            O.Core.quoteVerification(s,verification);
            if("Bonded" in O)O.Bonded.quote(s,town);
            if(lead!=null)O.Catalogue.cache(s,lead.ID,lead.Category);
            if(O.Core.refitVisit(s.Visit) && O.Refit.enabled())O.Catalogue.refit(s);
            O.Native.prepareStock(s);O.Store.save(c,s);
        }
        else throw "Broker visit could not open";
    },
    function choose(event,intro,accept) {
        try {
        local O=::OldExchangeRuntime;
        if(!O.Ready || event.m.OEEpoch!=O.Epoch || O.State.getCombatStartTime()!=0)return false;
        local c=O.Store.capture(),s=c.State;
        if(intro) {
            if(!O.Core.intro(s,O.Native.day(),accept))return false;
            O.Store.save(c,s);
        } else if(accept && O.Core.active(s,O.Native.day()))O.PendingOpen=true;
        return true;
        }catch(e){::OldExchangeRuntime.Native.disable(e);return false;}
    }
};
::OldExchangeRuntime.MH.hook("scripts/events/event_manager",function(q) {
    q.onActorRetreated=@(__original) function(actor,combatID) {
        try{::OldExchangeRuntime.Native.onRetreated(actor,combatID);}
        catch(e){::OldExchangeRuntime.Native.disable(e);}
        return __original(actor,combatID);
    };
    q.create=@(__original) function() {
        __original();
        foreach(script in ["oe_sealed_account_event","oe_broker_event"])
            this.m.Events.push(::new("scripts/events/"+script));
    };
});
