// Execute production adapters and hook closures against native script classes.
// Engine C++ edges are explicit fakes; this does not emulate a running campaign.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;
function check(value,name){if(!value)throw "INTEGRATION FAIL: "+name;::Checks++;}
function inherit(path,body){
    if(path!="scripts/events/event")return body;
    local result=clone ::event;result.m=clone ::event.m;
    foreach(k,v in body)if(k!="m")result[k] <- v;
    foreach(k,v in body.m)result.m[k] <- v;return result;
}
dofile(REFERENCE+"/vanilla/scripts/events/event.nut");
::Const <- {Combat={MiasmaTimeout=1,FireTimeout=1,SmokeTimeout=1},World={Settings={Vision=100}}};
dofile(REFERENCE+"/vanilla/scripts/ui/global/menu_stack.nut");
dofile(REFERENCE+"/vanilla/scripts/states/world_state.nut");
dofile(REFERENCE+"/vanilla/scripts/states/tactical_state.nut");
dofile(REFERENCE+"/vanilla/scripts/ui/screens/world/world_town_screen.nut");
dofile(REFERENCE+"/vanilla/scripts/entity/world/world_entity.nut");
dofile(REFERENCE+"/vanilla/scripts/entity/world/location.nut");
local O=::OldExchangeRuntime,F=::Fixture;
F.reset();O.PendingOpen <- false;O.LastWarning <- "";O.warn <- function(e){throw e;};
::Time <- {getRealTimeF=function(){return 10.0;}};
::World.getTime <- function(){return {Days=::Fixture.Day,SecondsPerDay=86400};};
::World.Contracts <- {getActiveContract=function(){return null;}};
::World.EntityManager <- {getSettlements=function(){return [];},getLocations=function(){return [];}};
::Entities <- {};
::World.getEntityByID <- function(id){return id in ::Entities ? ::Entities[id]:null;};
dofile(ROOT+"/mod/old_exchange/native.nut");
local N=O.Native;
O.Service.Port=F;
// Native getOwner really returns null: a zero-owner guess excludes all camps.
check(::location.getOwner()==null,"observed native unowned location contract");
local camp={m={OnDiscovered=null},Flags=F.flags(),Discovered=false,
    isAlive=function(){return true;},isLocation=function(){return true;},isAlliedWithPlayer=function(){return false;},
    getTypeID=function(){return "location.bandit_camp";},getOwner=::location.getOwner,
    isDiscovered=function(){return this.Discovered;},getTroops=function(){return [1];},
    getFlags=function(){return this.Flags;},getTile=function(){return {Pos=123};},
    setDiscovered=function(v){this.Discovered=v;::Trace.push("discovered");}};
::Entities[100] <- camp;
check(N.validTarget(100),"eligible vanilla camp");
// Native creation supplies spawn intent; getTroops itself never materializes it.
local deferred=clone camp;deferred.m=clone ::location.m;deferred.m.Troops <- [];
deferred.m.DefenderSpawnList=[{Cost=180,Troops=[{Num=4,Type={}}]}];
deferred.m.Resources=180;deferred.m.DefenderSpawnDay=0;
deferred.getTroops=::world_entity.getTroops;
deferred.getID <- function(){return 101;};
deferred.getResources <- ::location.getResources;
deferred.getDefenderSpawnList <- ::location.getDefenderSpawnList;
deferred.getTooltip <- function(){throw "information selection must not invoke tooltip";};
deferred.createDefenders <- function(){throw "information selection must not create defenders";};
deferred.onVisibleToPlayer <- function(){throw "information selection must not invoke visibility";};
deferred.getLoot <- function(){throw "survey selection must not inspect hidden loot";};
::Const.World <- {Spawn={BanditDefenders=deferred.m.DefenderSpawnList,BanditMarauders=[{Cost=180,Troops=[{Num=4,Type={}}]}]}};
::Math <- {rand=function(a,b){throw "information selection must not roll";}};
::Entities[101] <- deferred;
::World.EntityManager.getLocations=function(){return [::Entities[101]];};
local untouched=deferred.m.Troops,plan=deferred.m.DefenderSpawnList,seedState=O.Core.defaults();
check(N.validTarget(101) && N.selectTarget(seedState)==101,"native unmaterialized camp selected without defender creation");
check(deferred.m.Troops==untouched && untouched.len()==0 && deferred.m.DefenderSpawnList==plan && deferred.m.DefenderSpawnDay==0,"information read preserves exact deferred native state");
deferred.m.DefenderSpawnList=::Const.World.Spawn.BanditMarauders;
check(N.validTarget(101),"native deferred marauder camp also eligible");deferred.m.DefenderSpawnList=plan;
foreach(value in [null,[],[{}],clone plan]){deferred.m.DefenderSpawnList=value;check(!N.validTarget(101),"missing empty damaged or foreign deferred spawn intent refused");}deferred.m.DefenderSpawnList=plan;
deferred.m.Resources=0;check(!N.validTarget(101),"empty resource-less camp refused");deferred.m.Resources=180;
deferred.m.Resources=-1;check(!N.validTarget(101),"damaged negative native resources refused");deferred.m.Resources=180;
deferred.m.IsSpawningDefenders=false;check(!N.validTarget(101),"disabled defender spawn refused");deferred.m.IsSpawningDefenders=true;
deferred.m.DefenderSpawnDay=4;check(!N.validTarget(101),"previously materialized now-empty camp refused");deferred.m.DefenderSpawnDay=0;
deferred.m.rawdelete("DefenderSpawnDay");check(!N.validTarget(101),"missing native deferred marker refused");deferred.m.DefenderSpawnDay <- 0;
deferred.rawdelete("getDefenderSpawnList");check(!N.validTarget(101),"missing native intent getter refused");deferred.getDefenderSpawnList <- ::location.getDefenderSpawnList;
local spawned=deferred.m.Troops;deferred.m.Troops=[1];deferred.m.DefenderSpawnList=null;
check(N.validTarget(101),"existing native defenders need no deferred spawn fallback");deferred.m.Troops=spawned;deferred.m.DefenderSpawnList=plan;
foreach(flag in ["IsEventLocation","IsContractLocation"]){deferred.Flags.set(flag,true);check(!N.validTarget(101),"deferred camp still respects foreign quest flags");deferred.Flags.set(flag,false);}
deferred.m.OnDiscovered="foreign";check(!N.validTarget(101),"deferred foreign discovery refused");deferred.m.OnDiscovered=null;
deferred.getOwner=function(){return {};};check(!N.validTarget(101),"foreign-owned deferred camp refused");deferred.getOwner=::location.getOwner;
deferred.Discovered=true;check(!N.validTarget(101),"already discovered deferred camp refused");deferred.Discovered=false;
local deferredInfo={Entity=deferred},survey=O.Core.defaults();survey.O0_Kind="survey";survey.O0_Target=101;
check(N.validInformation(survey,0,deferredInfo),"deferred information validates exact quoted object");
::Entities[101]=clone deferred;check(!N.validInformation(survey,0,deferredInfo),"stale quoted native object refused before reveal");::Entities[101]=deferred;
deferred.m.Resources=0;check(!N.validInformation(survey,0,deferredInfo),"lost deferred intent invalidates purchase");deferred.m.Resources=180;
::World.EntityManager.getLocations=function(){return [];};
camp.Flags.set("IsEventLocation",true);check(!N.validTarget(100),"event-owned camp excluded");camp.Flags.set("IsEventLocation",false);
camp.Flags.set("IsContractLocation",true);check(!N.validTarget(100),"contract-owned camp excluded");camp.Flags.set("IsContractLocation",false);
camp.m.OnDiscovered="story";check(!N.validTarget(100),"scripted discovery excluded");camp.m.OnDiscovered=null;
::World.Contracts.getActiveContract=function(){return {};};check(!N.validTarget(100),"active contract protects surveys");
::World.Contracts.getActiveContract=function(){return null;};
::Trace <- [];
::World.uncoverFogOfWar <- function(pos,radius){::Trace.push("fog:"+pos+":"+radius.tointeger());};
N.reveal(100);check(::Trace[0]=="fog:123:700" && ::Trace[1]=="discovered","native map event call order");
check(!N.validTarget(100) && N.discovered(100),"discovery invalidates own target");
try{N.reveal(100);throw "no guard";}catch(e){check(e!="no guard","duplicate native reveal rejected");}
// The real native stash methods remain the delivery implementation.
local delivery=N.delivery(),item=F.createItem("scripts/items/weapons/arming_sword");
N.insert(delivery,item);check(N.contains(delivery,item) && N.slots()==9,"native insertion treats index zero as success");
N.remove(delivery,item);check(!N.contains(delivery,item) && N.slots()==10,"native removal uses exact instance");
F.Stash=F.stash();check(!N.sameDelivery(delivery),"replacement stash changes delivery owner");
// Native menu implementation, production pause and screen backend.
dofile(ROOT+"/mod/old_exchange/ui.nut");
local stack=clone ::menu_stack;stack.m=clone ::menu_stack.m;stack.create();
local w={m={IsGamePaused=false,MenuStack=stack},setPause=function(v){this.m.IsGamePaused=v;},getCombatStartTime=function(){return 0;}};
stack.setEnviroment(w);
O.State=w;O.UI.World=w;O.ScreenOpen=false;
O.UI.Screen={m={JSHandle={asyncCall=function(method,data){::Trace.push(method);}}},isConnected=function(){return true;}};
N.idle=function(allow=false){return ::Fixture.Idle;};
check(O.UI.open() && w.m.IsGamePaused && stack.hasBacksteps(),"market pushes native menu and pauses");
O.UI.close();check(!O.ScreenOpen && !w.m.IsGamePaused && !stack.hasBacksteps(),"normal close pops native menu and restores unpaused state");
w.m.IsGamePaused=true;O.UI.open();stack.pop();
check(!O.ScreenOpen && w.m.IsGamePaused,"native backstep restores preexisting pause");
w.m.IsGamePaused=false;O.UI.open();O.UI.reset();
check(!O.ScreenOpen && !w.m.IsGamePaused && !stack.hasBacksteps(),"reset releases owned menu and pause");
F.Idle=false;check(!O.UI.open() && !stack.hasBacksteps(),"busy world rejects opening");F.Idle=true;
local normalCall=O.UI.Screen.m.JSHandle.asyncCall,normalWarn=O.warn;
O.warn=function(e){::Trace.push("warning");};
O.UI.Screen.m.JSHandle.asyncCall=function(method,data){throw "lost connection";};
check(!O.UI.open() && !O.ScreenOpen && !w.m.IsGamePaused && !stack.hasBacksteps(),"failed screen connection releases pause and menu");
O.UI.Screen.m.JSHandle.asyncCall=normalCall;O.warn=normalWarn;
// Capture real Modern Hooks wrapper factories without replacing vanilla files.
::HookDefinitions <- {};
O.MH <- {hook=function(path,callback){
    local prototype=path=="scripts/states/world_state" ? ::world_state : path=="scripts/states/tactical_state" ? ::tactical_state : ::world_town_screen;
    local q=clone prototype;callback(q);local wrappers={};
    foreach(k,v in q)if(typeof v=="function" && k in prototype && v!=prototype[k])wrappers[k] <- v;
    if(!(path in ::HookDefinitions))::HookDefinitions[path] <- {};
    foreach(k,v in wrappers)::HookDefinitions[path][k] <- v;
}};
dofile(ROOT+"/mod/old_exchange/hooks.nut");
dofile(ROOT+"/mod/old_exchange/io_guard.nut");
local worldHooks=::HookDefinitions["scripts/states/world_state"],battleHooks=::HookDefinitions["scripts/states/tactical_state"];
check(worldHooks.len()==15 && battleHooks.len()==1 && ::HookDefinitions["scripts/ui/screens/world/world_town_screen"].len()==3,"all hooked native methods exist");
local originalKey=function(key){::Trace.push(key);return false;};
local key=worldHooks.onKeyInput(originalKey).bindenv(w);
O.UI.open();check(key("space"),"market consumes world hotkeys");O.UI.close();check(!key("space"),"world input restored after close");
local serialize=worldHooks.onSerialize(function(out){out.Called=true;}).bindenv(w),output={Called=false};
O.Busy=1;try{serialize(output);throw "unguarded";}catch(e){check(e!="unguarded" && !output.Called,"save blocked during native effect");}
O.Busy=0;serialize(output);check(output.Called,"normal save delegated");
// Actual wrapper: bind exact party before prebattle save, resolve before cleanup.
F.reset();O.State=w;O.Service.Port=F;O.Service.acceptJob(F.request());
local s=O.Store.capture().State;
local escort={Flags=F.flags(),Troops=[1],ID=s.JobParty,
    getID=function(){return this.ID;},isAlive=function(){return true;},
    getFlags=function(){return this.Flags;},getTroops=function(){return this.Troops;}};
escort.Flags.set("OE01.Owner",true);escort.Flags.set("OE01.Job",s.Job);
local getProps=worldHooks.getLocalCombatProperties(function(pos,ignore=false){return {Parties=[::Escort]};}).bindenv(w);
::Escort <- escort;
getProps(null);check(O.Store.capture().State.BattleDay==13,"participation captures strategic day before combat reset");
::Const <- {Tactical={CombatResult={EnemyDestroyed=1,EnemyRetreated=2,PlayerRetreated=3}}};
::Tactical <- {Entities={getCombatResult=function(){return ::Outcome;}}};::Outcome <- 1;
local tactical=clone ::tactical_state;tactical.m=clone ::tactical_state.m;
tactical.m.StrategicProperties={IsArenaMode=false,Parties=[escort]};
local loot=battleHooks.gatherLoot(function(){::Trace.push("loot");}).bindenv(tactical);
local cleanupBalance=-1;
local finish=worldHooks.onCombatFinished(function(){::BalanceAtCleanup=::OldExchangeRuntime.Store.capture().State.Balance;}).bindenv(w);
::BalanceAtCleanup <- -1;
F.Day=0;loot();finish();check(O.Store.capture().State.Balance==3,"victory with surviving target does not pay");
escort.Troops=[];::Outcome=3;loot();finish();check(O.Store.capture().State.Balance==3,"player retreat does not pay");
::Outcome=1;loot();finish();check(O.Store.capture().State.Balance==5 && ::BalanceAtCleanup==5,"verified reward precedes native cleanup and autosave");
finish();loot();check(O.Store.capture().State.Balance==5,"repeated loot and world callbacks do not pay twice");
// A marked party from another job cannot produce evidence.
F.reset();O.Service.acceptJob(F.request());s=O.Store.capture().State;escort.ID=s.JobParty;escort.Flags.set("OE01.Job",999);
getProps(null);loot();finish();check(O.Store.capture().State.Balance==3,"foreign job marker rejected");
// Campaign reset hook invalidates old prepared requests before native load begins.
local oldEpoch=O.Epoch,seenEpoch=0;
local before=worldHooks.onBeforeDeserialize(function(input){::SeenEpoch=::OldExchangeRuntime.Epoch;return input;}).bindenv(w);
::SeenEpoch <- 0;
check(before("stream")=="stream" && ::SeenEpoch>oldEpoch && !O.Ready,"before-load signature and early epoch invalidation");
local after=worldHooks.onDeserialize(function(input){return input;}).bindenv(w);
check(after("stream")=="stream" && O.Ready,"native load delegates before state restoration");
// Production event classes use native screens and defer opening until event closes.
local eventsQ={create=function(){},onActorRetreated=function(actor,combatID){}};O.MH.hook=function(path,callback){callback(::EventsQ);};::EventsQ <- eventsQ;
dofile(ROOT+"/mod/old_exchange/events.nut");
dofile(ROOT+"/mod/scripts/events/oe_sealed_account_event.nut");
dofile(ROOT+"/mod/scripts/events/oe_broker_event.nut");
foreach(event in [::oe_sealed_account_event,::oe_broker_event]) {
    event.m.Screens <- [];event.World <- ::World;event.create();
    check(event.m.Screens.len()>0 && event.m.Screens[0].Options.len()==2,"authored event offers both choices");
}
F.reset();local intro=::oe_sealed_account_event;intro.m.OEEpoch=O.Epoch;
// Reset fixture's paid state to a new company for the real event callback.
local fresh=O.Core.defaults();fresh.Seed=1;fresh.CaseToken="c4-2";::World.Flags.set(O.Store.Key,O.Store.encode(fresh));F.Day=10;
check(intro.m.Screens[0].Options[0].getResult(intro)=="Paid" && O.Store.capture().State.Balance==3,"authored intro awards through campaign controller");
check(intro.m.Screens[0].Options[0].getResult(intro)=="Changed" && O.Store.capture().State.Balance==3,"intro callback cannot repeat grant");
F.Day=13;local c=O.Store.capture();O.Core.open(c.State,13,7,"Feld",100);O.Store.save(c,c.State);
local broker=::oe_broker_event;broker.m.OEEpoch=O.Epoch;O.State.getCombatStartTime <- function(){return 0;};
broker.m.Screens[0].Options[0].getResult(broker);check(O.PendingOpen,"broker defers custom screen until event closes");
// Native create executes during entity load while the economy is unavailable.
local normalInherit=::inherit;
::inherit=function(path,body){
    body.party <- {create=function(){this.Flags <- ::Fixture.flags();}.bindenv(body)};
    body.getFlags <- function(){return this.Flags;};return body;
};
dofile(ROOT+"/mod/scripts/entity/world/oe_claims_party.nut");
local marker=::oe_claims_party;O.Ready=false;marker.create();
check(marker.getFlags().get("OE01.Owner")==true && marker.getFlags().get("OE01.Job")==0,"saved party construction does not require loaded campaign wallet");
O.Ready=true;F.reset();O.Service.acceptJob(F.request());marker.create();
check(marker.getFlags().get("OE01.Job")==O.Store.capture().State.Job,"new job construction receives current serial");
::inherit=normalInherit;
// Own event faults must not strand the native scheduler before the world observer runs.
::EventFailures <- 0;
function eventCase(name,fn){try{fn();}catch(e){::EventFailures++;print("EVENT REGRESSION FAIL "+name+": "+e+"\n");}}
O.warn=function(e){};
N.anchor=function(){return {getID=function(){return 7;},getName=function(){return "Feld";}};};
O.State.getPlayer <- function(){return {getTile=function(){return {HasRoad=true};}};};
local eventTime={getVirtualTimeF=function(){return 1000.0;}};
foreach(e in [intro,broker]){e.Time <- eventTime;e.buildText <- function(text){return text;};e.m.CooldownUntil=0;}
eventCase("damaged event score cannot escape native update",function(){
    F.reset();::World.Flags.set(O.Store.Key,"damaged");intro.m.Score=6;
    ::event.update.call(intro);
    check(!O.Ready && intro.m.Score==0,"event scan retained a failing positive score");
});
eventCase("failed broker preparation leaves a dismissible native event",function(){
    F.reset();F.Day=31;local before=::World.Flags.get(O.Store.Key),prepare=N.prepareStock;
    N.prepareStock=function(s){throw "native item snapshot failed";};
    dofile(REFERENCE+"/vanilla/scripts/events/event_manager.nut");
    local manager=clone ::event_manager;manager.m=clone manager.m;manager.m.Events=[broker];manager.m.ActiveEvent=null;
    ::EventShown <- false;::EventClosed <- false;
    ::World.State <- {showEventScreen=function(e){::EventShown=true;return true;},getMenuStack=function(){return {pop=function(v){::EventClosed=true;}};}};
    manager.World <- ::World;manager.logInfo <- function(text){};
    local error=null;try{manager.fire("event.oe_broker",false);}catch(e){error=e;}N.prepareStock=prepare;
    if(error!=null)throw error;
    check(!O.Ready && ::EventShown && broker.m.ActiveScreen.ID=="Changed" && ::World.Flags.get(O.Store.Key)==before,"failed preparation did not preserve account and safe continuation");
    manager.processInput(0);check(manager.m.ActiveEvent==null && ::EventClosed,"native event stayed queued after Continue");
});
eventCase("failed introductory choice can continue without a reward",function(){
    F.reset();intro.m.OEEpoch=O.Epoch;::World.Flags.set(O.Store.Key,"damaged");
    intro.setScreen(intro.getScreen("A"));intro.processInput(0);
    check(!O.Ready && intro.m.ActiveScreen.ID=="Changed" && ::World.Flags.get(O.Store.Key)=="damaged","failed choice escaped its owned event or replaced state");
});
if(::EventFailures>0)throw "EVENT REGRESSIONS FAILED "+::EventFailures;
print("INTEGRATION PASS "+::Checks+" checks; native script methods with explicit engine fakes; no game process\n");
