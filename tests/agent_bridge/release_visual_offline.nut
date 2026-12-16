// Guard fixture semantics before spending another native launch.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
::OldExchangeRuntime <- {};
dofile(ROOT+"/mod/old_exchange/core.nut");dofile(ROOT+"/mod/old_exchange/catalogue.nut");
local C=::OldExchangeRuntime.Core;
foreach(visit in [1,2]){
    local s=C.defaults();s.Seed=C.seed("RELEASE-VISUAL");s.CaseToken="c4-7";
    if(!C.intro(s,10,true) || !C.open(s,13,1,"Native Town",0,2,"Native Destination"))throw "Initial fixture failed";
    if(visit==2 && !C.open(s,31,1,"Native Town",0,2,"Native Destination"))throw "Second fixture failed";
    s.Opened=1;s.Expires=6;s.NextVisit=19;s.BrokerDue=1;C.add(s,6,1,"Supplied UI regression resources");
    if(visit==2){
        ::OldExchangeRuntime.Catalogue.refit(s);s.ReportCount=1;
        foreach(k,v in {Visit=1,Target=1,Kind="survey",Category="",Name="Dated survey example",Day=1,Place="An explicitly supplied account display fixture"})s["P0_"+k]=v;
    }
    C.validate(s);if(s.Balance!=9 || s.Broker!=visit-1 || !C.active(s,1))throw "Bad fixture state";
}
::AgentBridge <- {register=function(...){}};
::OldExchangeRuntime.Store <- {capture=function(){return {Raw="synthetic snapshot witness"};}};
dofile(REFERENCE+"/vanilla/scripts/tools/tag_collection.nut");
local flags=clone ::tag_collection;flags.m={};
if(flags.get("OERelease.Role")!=false)throw "Unexpected native missing flag semantics";
local unrelated={getFlags=function(){return flags;}};
function armor(role){return {
    getFlags=function(){return {get=function(key){return role;}};},
    getID=function(){return "armor."+role;},getName=function(){return role;},
    getArmor=function(){return 150.0;},getArmorMax=function(){return 150;},
    getUpgrade=function(){return role=="donor" ? {getID=function(){return "armor_upgrade.bone_platings";}}:null;}
};}
local items=[unrelated,armor("recipient"),unrelated,armor("donor")];
::World <- {Assets={getStash=function(){return {getItems=function(){return items;}};}}};
dofile(ROOT+"/tests/agent_bridge/release_visual.nut");
local result=::OEReleaseVisual.snapshot();
if(result.Gear.len()!=2 || result.Gear[0].Role!="donor" || result.Gear[1].Role!="recipient" || result.Gear[0].Upgrade!="armor_upgrade.bone_platings" || result.Gear[1].Upgrade!="")throw "Native-false flag fixture regression";
print("RELEASE VISUAL FIXTURE PASS 3 cases: two valid visits; actual native missing flags; deterministic armor snapshot excludes nonarmor\n");
