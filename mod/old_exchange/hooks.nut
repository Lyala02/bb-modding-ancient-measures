local O=::OldExchangeRuntime,mod=O.MH;
mod.hook("scripts/states/world_state",function(q) {
    q.onInit=@(__original) function(){::OldExchangeRuntime.UI.reset();::OldExchangeRuntime.Epoch++;::OldExchangeRuntime.Ready=false;::OldExchangeRuntime.State=this;return __original();};
    q.startNewCampaign=@(__original) function() {
        if(::OldExchangeRuntime.Busy>0)throw "Cannot start a campaign during an Exchange transaction";
        local seed=this.m.CampaignSettings.Seed,result=__original();
        // Vanilla has now reseeded away from deterministic world generation.
        // Allocate once for this account; load never draws or replaces it.
        ::OldExchangeRuntime.Store.initialize(seed,::OldExchangeRuntime.Native.accountToken());return result;
    };
    q.onInitUI=@(__original) function() {
        local result=__original();::OldExchangeRuntime.UI.create(this);return result;
    };
    q.onBeforeDeserialize=@(__original) function(data) {
        ::OldExchangeRuntime.UI.reset();::OldExchangeRuntime.Epoch++;::OldExchangeRuntime.Ready=false;
        return __original(data);
    };
    q.onDeserialize=@(__original) function(input) {
        local result=__original(input);
        try{::OldExchangeRuntime.Store.load();}catch(e){::logWarning("[OldExchange] Campaign unavailable: "+e);}
        return result;
    };
    q.onSerialize=@(__original) function(output) {
        if(::OldExchangeRuntime.Busy>0)throw "Cannot save during an Exchange transaction";
        return __original(output);
    };
    q.showTownScreen=@(__original) function() {
        local O=::OldExchangeRuntime,previous=O.Native.TownContext,result=null;
        O.Native.TownContext=null;
        if(O.Ready){local context=O.Store.owner();context.World <- this;O.Native.TownContext=context;}
        try{result=__original();}catch(e){O.Native.TownContext=previous;throw e;}
        O.Native.TownContext=previous;return result;
    };
    q.onUpdate=@(__original) function() {
        local result=__original(),O=::OldExchangeRuntime;
        try{O.Native.tick();}catch(e){O.Native.disable(e);}
        // Even a failed observer must let the UI release its menu entry and pause.
        try{O.UI.update();}catch(e){O.warn(e);}
        return result;
    };
    // DOM handles the market's ESC/Tab; world hotkeys must not unpause behind it.
    q.onKeyInput=@(__original) function(key) {
        if(::OldExchangeRuntime.ScreenOpen && ::OldExchangeRuntime.UI.isTop())return true;
        return __original(key);
    };
    q.getLocalCombatProperties=@(__original) function(pos,ignore=false) {
        local result=__original(pos,ignore),O=::OldExchangeRuntime;
        try{O.Native.captureBattle(result.Parties);}catch(e){O.Native.disable(e);}
        return result;
    };
    q.startScriptedCombat=@(__original) function(properties=null,initiated=true,visible=true,formation=true) {
        local O=::OldExchangeRuntime;
        // Null properties is the native commit path, immediately before its autosave.
        if(properties==null && this.m.CombatProperties!=null)
            try{O.Native.captureBattle(this.m.CombatProperties.Parties);}catch(e){O.Native.disable(e);}
        return __original(properties,initiated,visible,formation);
    };
    q.onCombatFinished=@(__original) function() {
        local O=::OldExchangeRuntime;
        try{if(O.Ready) {local c=O.Store.capture(),s=c.State;if(O.Core.settle(s))O.Store.save(c,s);}}
        catch(e){O.Native.disable(e);}
        // The receipt and balance precede vanilla's Ironman autosave and party cleanup.
        return __original();
    };
    q.onFinish=@(__original) function(){::OldExchangeRuntime.UI.destroy();::OldExchangeRuntime.Epoch++;::OldExchangeRuntime.Ready=false;::OldExchangeRuntime.State=null;return __original();};
});
mod.hook("scripts/ui/screens/world/world_town_screen",function(q) {
    q.show=@(__original) function() {
        local result=__original();
        try{::OldExchangeRuntime.Native.prepareTown(this);}catch(e){::OldExchangeRuntime.Native.disable(e);}
        return result;
    };
    q.onScreenShown=@(__original) function() {
        local result=__original();
        try{::OldExchangeRuntime.Native.confirmTown(this);}catch(e){::OldExchangeRuntime.Native.disable(e);}
        return result;
    };
    q.hide=@(__original) function() {
        local result=__original(),N=::OldExchangeRuntime.Native,proof=N.TownProof;
        try{if(proof!=null && proof.Screen==this){N.TownProof=null;N.cancelTown(proof);}}
        catch(e){N.disable(e);}
        return result;
    };
});
mod.hook("scripts/states/tactical_state",function(q) {
    q.gatherLoot=@(__original) function() {
        local O=::OldExchangeRuntime;
        try{if(O.Ready && !this.isScenarioMode() && this.m.StrategicProperties!=null && !this.m.StrategicProperties.IsArenaMode) {
            local c=O.Store.capture(),s=c.State,result=::Tactical.Entities.getCombatResult();
            local won=result==::Const.Tactical.CombatResult.EnemyDestroyed || result==::Const.Tactical.CombatResult.EnemyRetreated;
            if(s.JobStatus=="active" && s.BattleJob==s.Job)foreach(party in this.m.StrategicProperties.Parties)
                if(party.getID()==s.JobParty && O.Native.owns(party,s)) {
                    if(O.Core.evidence(s,s.Job,party.getID(),s.BattleDay,won,party.getTroops().len()==0))O.Store.save(c,s);
                    break;
                }
        }}catch(e){O.Native.disable(e);}
        return __original();
    };
});
