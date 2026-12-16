// Standalone transaction guard: optional dossier/company mods are absent.
::AgentBridge.register("audit.old_initialize",function(args){
    local B=::AgentBridge;B.IsolateEvents=true;B.IsolateAI=true;::World.State.m.IsAutosaving=true;
    return {OldExchange=::OldExchangeRuntime.Version,DCD="Dossier" in getroottable(),DCP="CompanyProfile" in getroottable(),NE="NarrativeExpansion" in getroottable()};
});
::AgentBridge.register("audit.old_busy_io",function(args){
    local O=::OldExchangeRuntime,B=::AgentBridge,prior={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading},
        account=O.Store.capture().Raw,epoch=B.Epoch,caught=false,error=null;
    O.Busy++;
    try {
        if(args.Operation=="save")::World.State.saveCampaign(args.Name);
        else if(args.Operation=="load")::World.State.loadCampaign(args.Name);
        else throw "Unknown owned I/O fixture";
    }catch(e){caught=true;error=e.tostring();}
    O.Busy--;
    local after={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
    ::MSU.Serialization.IsSaving=prior.Saving;::MSU.Serialization.IsLoading=prior.Loading;
    return {Caught=caught,Error=error,Prior=prior,After=after,EpochPreserved=B.Epoch==epoch,AccountPreserved=O.Store.capture().Raw==account};
});
::AgentBridge.register("audit.old_account",function(args){return ::OldExchangeRuntime.Store.capture().Raw;});
