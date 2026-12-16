// Audit regressions exercise production paths and selected actual native methods.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
::Passed <- 0;::Failed <- 0;
function check(v,label){if(!v)throw label;}
function runCase(name,fn){try{fn();::Passed++;}catch(e){::Failed++;print("REGRESSION FAIL "+name+": "+e+"\n");}}
function inherit(path,body){return body;}
function createColor(v){return v;}
function createVec(x,y){return {X=x,Y=y};}
::Const <- {Combat={MiasmaTimeout=1,FireTimeout=1,SmokeTimeout=1},World={Settings={Vision=500}},
    BloodType={None=0},MoraleState={Steady=0,Confident=1},DefaultMovementAPCost=[],DefaultMovementFatigueCost=[],
    Movement={LevelDifferenceActionPointCost=1,LevelDifferenceFatigueCost=1},ShakeCharacterLayers=[],
    MoraleCheckType={Default=0},FatalityType={None=0},
    Tactical={MovementType={Default=0},CombatResult={EnemyDestroyed=1,EnemyRetreated=2,PlayerRetreated=3}}};
dofile(REFERENCE+"/vanilla/scripts/entity/tactical/actor.nut");
dofile(REFERENCE+"/vanilla/scripts/entity/world/world_entity.nut");
dofile(REFERENCE+"/vanilla/scripts/events/event_manager.nut");
dofile(REFERENCE+"/vanilla/scripts/states/world_state.nut");
dofile(REFERENCE+"/vanilla/scripts/states/tactical_state.nut");
dofile(REFERENCE+"/vanilla/scripts/ui/screens/world/world_town_screen.nut");
dofile(REFERENCE+"/vanilla/scripts/ui/global/menu_stack.nut");
local O=::OldExchangeRuntime,F=::Fixture;
F.reset();O.PendingOpen <- false;O.warn <- function(e){};
::Time <- {getRealTimeF=function(){return 10.0;}};
::World.Contracts <- {getActiveContract=function(){return null;},onActorRetreated=function(actor,id){}};
::World.getTime <- function(){return {Days=::Fixture.Day,SecondsPerDay=86400};};
dofile(ROOT+"/mod/old_exchange/native.nut");
local realIdle=O.Native.idle;
dofile(ROOT+"/mod/old_exchange/ui.nut");
::Factories <- {};
O.MH <- {hook=function(path,callback){
    local prototype=path=="scripts/states/world_state" ? ::world_state : path=="scripts/states/tactical_state" ? ::tactical_state : path=="scripts/ui/screens/world/world_town_screen" ? ::world_town_screen : ::event_manager;
    local q=clone prototype;callback(q);local wrappers={};
    foreach(k,v in q)if(typeof v=="function" && k in prototype && v!=prototype[k])wrappers[k] <- v;
    if(!(path in ::Factories))::Factories[path] <- {};
    foreach(k,v in wrappers)::Factories[path][k] <- v;
}};
dofile(ROOT+"/mod/old_exchange/hooks.nut");dofile(ROOT+"/mod/old_exchange/io_guard.nut");dofile(ROOT+"/mod/old_exchange/events.nut");
local wh=::Factories["scripts/states/world_state"],th=::Factories["scripts/states/tactical_state"],eh=::Factories["scripts/events/event_manager"];
function makeWorld(){
    local stack=clone ::menu_stack;stack.m=clone ::menu_stack.m;stack.create();
    local w={m={MenuStack=stack,IsGamePaused=false},setPause=function(v){this.m.IsGamePaused=v;},getCombatStartTime=function(){return 0;},isInLoadingScreen=function(){return false;}};
    stack.setEnviroment(w);return w;
}
function setupUI(){
    local O=::OldExchangeRuntime;O.UI.reset();::Fixture.reset();
    local w=makeWorld();O.State=w;O.UI.World=w;
    O.UI.Screen={m={JSHandle={asyncCall=function(method,data){}}},isConnected=function(){return true;}};
    O.Native.idle=function(allow=false){return true;};return w;
}

runCase("escaped target must not pay",function(){
    F.reset();O.Service.acceptJob(F.request());local c=O.Store.capture();
    local party={ID=c.State.JobParty,m={Troops=[]},Flags=F.flags(),isNull=function(){return false;},
        getID=function(){return this.ID;},isAlive=function(){return true;},getFlags=function(){return this.Flags;},
        getTroops=function(){return this.m.Troops;},removeTroop=::world_entity.removeTroop,updateStrength=function(){}};
    party.Flags.set("OE01.Owner",true);party.Flags.set("OE01.Job",c.State.Job);
    local troop={Party=party};party.m.Troops.push(troop);
    O.Core.evidence(c.State,c.State.Job,party.ID,13,false,false);O.Store.save(c,c.State);
    local tactical=clone ::tactical_state;tactical.m=clone ::tactical_state.m;
    tactical.m.StrategicProperties={IsArenaMode=false,CombatID="WorldBattle",Parties=[party]};
    ::Tactical <- {State=tactical,Entities={getCombatResult=function(){return 2;},setLastCombatResult=function(v){}}};
    local manager={onActorRetreated=::event_manager.onActorRetreated};
    if("onActorRetreated" in eh)manager.onActorRetreated=eh.onActorRetreated(manager.onActorRetreated).bindenv(manager);
    ::World.Events <- manager;
    local actor=clone ::actor;actor.m=clone ::actor.m;actor.m.WorldTroop=troop;actor.m.IsAlive <- true;
    actor.World <- ::World;actor.Tactical <- ::Tactical;actor.Const <- ::Const;
    actor.isHiddenToPlayer <- function(){return true;};actor.isPlayerControlled <- function(){return false;};actor.die <- function(){};
    actor.retreat();check(party.getTroops().len()==0,"native retreat did not empty last troop");
    th.gatherLoot(function(){}).call(tactical);wh.onCombatFinished(function(){}).call(makeWorld());
    check(O.Store.capture().State.Balance==3 && O.Store.capture().State.JobStatus=="failed","escaped claims received a reward");
});
runCase("job preflight is revalidated",function(){
    F.reset();local original=F.jobPlan;
    F.jobPlan=function(s){this.Day=18;return {X=11,Y=12};};
    local result=null;try{result=O.Service.acceptJob(F.request());}catch(e){F.jobPlan=original;throw e;}
    F.jobPlan=original;check(!result.OK && F.SpawnCount==0 && O.Store.capture().State.Job==0,"expired preflight spawned an unbound party");
});
runCase("late battle cannot reuse an earlier preview",function(){
    F.reset();O.Service.acceptJob(F.request());local c=O.Store.capture();
    local party={ID=c.State.JobParty,Flags=F.flags(),getID=function(){return this.ID;},
        isAlive=function(){return true;},getFlags=function(){return this.Flags;},getTroops=function(){return [];}};
    party.Flags.set("OE01.Owner",true);party.Flags.set("OE01.Job",c.State.Job);
    O.Core.evidence(c.State,c.State.Job,party.ID,13,false,false);O.Store.save(c,c.State);
    F.Day=20;local props={Parties=[party],IsArenaMode=false};
    wh.getLocalCombatProperties(function(pos,ignore=false){return props;}).call(makeWorld(),null);
    local tactical=clone ::tactical_state;tactical.m=clone ::tactical_state.m;tactical.m.StrategicProperties=props;
    F.Day=0;th.gatherLoot(function(){}).call(tactical);wh.onCombatFinished(function(){}).call(makeWorld());
    check(O.Store.capture().State.Balance==3,"expired battle reused the preview's earlier day");
});
runCase("retired escorts are cleaned after another job starts",function(){
    F.reset();O.Service.acceptJob(F.request());local c=O.Store.capture();O.Core.closeJob(c.State,"abandoned");O.Store.save(c,c.State);
    local old={Flags=F.flags(),Alive=true,getID=function(){return 901;},isAlive=function(){return this.Alive;},getFlags=function(){return this.Flags;},
        isInCombat=function(){return false;},die=function(){this.Alive=false;}};
    old.Flags.set("OE01.Owner",true);old.Flags.set("OE01.Job",1);
    c=O.Store.capture();F.Day=31;O.Core.open(c.State,31,7,"Feld",100);O.Store.save(c,c.State);O.Service.acceptJob(F.request());
    local current=clone old;current.Flags=F.flags();current.Flags.set("OE01.Owner",true);current.Flags.set("OE01.Job",2);current.getID=function(){return 902;};
    local foreign=clone old;foreign.Flags=F.flags();foreign.Flags.set("OE01.Job",1);foreign.getID=function(){return 903;};
    local fighting=clone old;fighting.getID=function(){return 904;};fighting.isInCombat=function(){return true;};
    ::CleanupParties <- [old,current,foreign,fighting];::CurrentEscort <- current;
    ::Const.FactionType <- {Bandits=1};::World.FactionManager <- {getFactionOfType=function(type){return {getUnits=function(){return ::CleanupParties;}};}};
    ::World.getTileSquare <- function(x,y){return {Pos=0};};::World.getAllEntitiesAtPos <- function(pos,radius){return ::CleanupParties;};
    O.Native.cleanup(O.Store.capture().State);check(!old.Alive,"retired serial stopped matching cleanup");
    check(current.Alive && foreign.Alive && fighting.Alive,"cleanup touched a current, foreign or fighting party");
    old.Alive=true;O.State=makeWorld();O.Native.NextCleanupAt=0.0;
    ::World.getEntityByID <- function(id){return id==902 ? ::CurrentEscort:null;};
    O.Native.tick();check(!old.Alive && O.Store.capture().State.JobStatus=="active","active jobs prevented older cleanup");
});
runCase("parcel rollback checks final contents",function(){
    F.reset();F.InsertFailure=2;local original=F.remove,first=null;
    F.remove=function(d,item){
        d.Stash.remove(item);if(first==null)first=item;else d.Stash.add(first);
    };
    local result=null;try{result=O.Service.purchase(F.request(2));}catch(e){F.remove=original;throw e;}
    F.remove=original;check(!result.OK && O.Store.capture().State.Blocked,"rollback callback retained a free item while offer reopened");
});
runCase("market owns its menu entry",function(){
    local w=setupUI();O.UI.open();local externalClosed=false;
    w.m.MenuStack.push(function(){externalClosed=true;});
    local hidden={isVisible=function(){return false;},isAnimating=function(){return false;}};
    w.isInLoadingScreen <- function(){return false;};w.m.EventScreen <- hidden;w.m.WorldTownScreen <- hidden;w.m.CombatDialog <- hidden;
    check(!realIdle.call(O.Native,true),"foreign modal admitted a market transaction");
    O.UI.close();check(!externalClosed && !O.ScreenOpen && w.m.MenuStack.m.Stack.len()==1,"closing market popped a foreign menu");
    w.m.MenuStack.pop(true);
});
runCase("old backstep cannot close a new market",function(){
    local w=setupUI();O.UI.open();local old=w.m.MenuStack.m.Stack.top().backstepCallback;
    O.UI.close();O.UI.open();old();check(O.ScreenOpen && w.m.IsGamePaused,"old closure unwound a later session");O.UI.close();
});
runCase("foreign modal retains its input and visibility",function(){
    local w=setupUI();O.UI.open();local closed=false;w.m.MenuStack.push(function(){closed=true;});
    local delegated=false;
    wh.onKeyInput(function(key){delegated=true;return false;}).call(w,"escape");
    check(delegated,"market stole foreign modal input");
    O.UI.update(true);
    check(!O.ScreenOpen && !closed && w.m.MenuStack.m.Stack.len()==1,"market obscured or closed foreign modal");
    w.m.MenuStack.pop(true);
});
runCase("old screen callbacks cannot close a new market",function(){
    local w=setupUI();O.UI.open();dofile(ROOT+"/mod/scripts/ui/screens/oe_exchange_screen.nut");
    ::oe_exchange_screen.onClosePressed();check(O.ScreenOpen,"stale backend closed current screen");
    ::oe_exchange_screen.onScreenDisconnected();check(O.ScreenOpen,"stale disconnect closed current screen");O.UI.close();
    ::oe_exchange_screen.onOpenPressed();check(!O.ScreenOpen,"stale backend opened current company's market");
});
runCase("scripted combat binds the actual start day",function(){
    F.reset();O.Service.acceptJob(F.request());local s=O.Store.capture().State;
    local party={Flags=F.flags(),getID=function(){return ::OldExchangeRuntime.Store.capture().State.JobParty;},
        isAlive=function(){return true;},getFlags=function(){return this.Flags;}};
    party.Flags.set("OE01.Owner",true);party.Flags.set("OE01.Job",s.Job);
    local w=makeWorld();w.m.CombatProperties <- {Parties=[party]};F.Day=15;
    local dayAtSave=0;
    wh.startScriptedCombat(function(properties=null,initiated=true,visible=true,formation=true){dayAtSave=O.Store.capture().State.BattleDay;return 42;}).call(w);
    check(dayAtSave==15,"scripted commit did not bind before original autosave");
});
runCase("unrelated retreat does not fail a recovered target",function(){
    F.reset();O.Service.acceptJob(F.request());local c=O.Store.capture();
    local target={ID=c.State.JobParty,Flags=F.flags(),getID=function(){return this.ID;},isNull=function(){return false;},
        isAlive=function(){return true;},getFlags=function(){return this.Flags;},getTroops=function(){return [];}};
    target.Flags.set("OE01.Owner",true);target.Flags.set("OE01.Job",c.State.Job);
    O.Core.evidence(c.State,c.State.Job,target.ID,13,false,false);O.Store.save(c,c.State);
    local tactical=clone ::tactical_state;tactical.m=clone ::tactical_state.m;
    tactical.m.StrategicProperties={CombatID="WorldBattle",IsArenaMode=false,Parties=[target]};::Tactical.State=tactical;
    local other=clone target;other.ID=123;
    O.Native.onRetreated({getWorldTroop=function(){return {Party=other};}},"WorldBattle");
    check(O.Store.capture().State.JobStatus=="active","foreign escort retreat failed this job");
    th.gatherLoot(function(){}).call(tactical);wh.onCombatFinished(function(){}).call(makeWorld());
    check(O.Store.capture().State.Balance==5,"foreign retreat suppressed a valid recovery");
});
foreach(entry in [["onCombatFinished",false],["getLocalCombatProperties",true]]) {
    local name=entry[0],props=entry[1];
    runCase("native "+name+" still delegates after own state failure",function(){
        F.reset();::World.Flags.set(O.Store.Key,"damaged");local called=false;
        local original=props ? function(pos,ignore=false){called=true;return {Parties=[]};}:function(){called=true;};
        local wrapped=wh[name](original).bindenv(makeWorld());
        try{if(props)wrapped(null);else wrapped();}catch(e){}
        check(called && !O.Ready,"mod exception skipped native lifecycle or left economy enabled");
    });
}
runCase("native loot still runs after own state failure",function(){
    F.reset();::World.Flags.set(O.Store.Key,"damaged");local called=false;
    local tactical=clone ::tactical_state;tactical.m=clone ::tactical_state.m;tactical.m.StrategicProperties={IsArenaMode=false,Parties=[]};
    try{th.gatherLoot(function(){called=true;}).call(tactical);}catch(e){}
    check(called && !O.Ready,"mod exception skipped native loot or left economy enabled");
});
runCase("world update fault closes the market and disables the economy",function(){
    local w=setupUI();O.UI.open();check(O.ScreenOpen && w.m.IsGamePaused,"market did not open");
    ::World.Flags.set(O.Store.Key,"damaged");local calls=0,warnings=0,originalWarn=O.warn;
    O.warn=function(e){warnings++;};
    local update=wh.onUpdate(function(){calls++;return 37;}).bindenv(w);
    local result=update();update();O.warn=originalWarn;
    check(result==37 && calls==2,"observer changed native update delegation/return");
    check(!O.Ready && !O.ScreenOpen && !w.m.IsGamePaused,"damaged state left a stale paused market enabled");
    check(warnings==1,"damaged state was retried and logged every frame");
});
runCase("initialization verifies campaign ownership after writing",function(){
    F.reset();::World.Flags=F.flags();O.Ready=false;local flags=::World.Flags,write=flags.set,rejected=false;
    flags.set=function(k,v){write.call(this,k,v);O.Epoch++;::World.Flags=F.flags();};
    try{O.Store.initialize("new world","c3-7");}catch(e){rejected=true;}
    check(rejected && !O.Ready && !::World.Flags.has(O.Store.Key),"new foreign campaign was marked ready without a wallet");
});
runCase("load recovery verifies campaign ownership after writing",function(){
    F.reset();local c=O.Store.capture();c.State.O0_Status="pending";O.Store.save(c,c.State);
    local flags=::World.Flags,write=flags.set,rejected=false;
    flags.set=function(k,v){write.call(this,k,v);O.Epoch++;::World.Flags=F.flags();};
    try{O.Store.load();}catch(e){rejected=true;}
    check(rejected && !O.Ready && !::World.Flags.has(O.Store.Key),"load recovery marked a changed campaign ready");
});
runCase("load recovery verifies the written account",function(){
    F.reset();local c=O.Store.capture();c.State.O0_Status="pending";O.Store.save(c,c.State);
    local flags=::World.Flags,write=flags.set,rejected=false;
    flags.set=function(k,v){write.call(this,k,v);write.call(this,k,"interrupted");};
    try{O.Store.load();}catch(e){rejected=true;}
    check(rejected && !O.Ready && flags.get(O.Store.Key)=="interrupted","load accepted an overwritten recovery commit");
});
runCase("two-phase purchases reserve both revisions before delivery",function(){
    F.reset();local c=O.Store.capture();c.State.Revision=O.Core.Maximum-1;O.Store.save(c,c.State);
    local before=O.Store.capture().Raw,result=O.Service.purchase(F.request(2));
    check(!result.OK && F.Inserted==0 && O.Store.capture().Raw==before && O.Busy==0,"exhausted parcel delivered before settlement failed");
    check(!O.Service.view().Offers[2].CanBuy,"exhausted parcel still offered as purchasable");
});
runCase("native save and load are refused before entering engine I/O",function(){
    F.reset();local calls=0,world=makeWorld();
    local save=wh.saveCampaign(function(file,label=null){calls++;return "saved";}).bindenv(world),load=wh.loadCampaign(function(file){calls++;return "loaded";}).bindenv(world);
    O.Busy=1;local refused=0;
    try{save("checkpoint");}catch(e){refused++;}
    try{load("checkpoint");}catch(e){refused++;}
    O.Busy=0;check(refused==2 && calls==0,"nested campaign I/O reached native engine");
    check(save("checkpoint")=="saved" && load("checkpoint")=="loaded" && calls==2,"idle native save/load delegation changed");
});
runCase("two-phase jobs reserve both revisions before native spawning",function(){
    F.reset();local c=O.Store.capture();c.State.Revision=O.Core.Maximum-1;O.Store.save(c,c.State);
    local before=O.Store.capture().Raw,result=O.Service.acceptJob(F.request());
    check(!result.OK && F.SpawnCount==0 && O.Store.capture().Raw==before && O.Busy==0,"exhausted job spawned before binding failed");
    check(!O.Service.view().JobAvailable,"exhausted job still offered as available");
});
runCase("last complete revision pair can settle an ordinary parcel",function(){
    F.reset();local c=O.Store.capture();c.State.Revision=O.Core.Maximum-2;O.Store.save(c,c.State);
    local result=O.Service.purchase(F.request(2)),after=O.Store.capture().State;
    check(result.OK && F.Inserted==3 && after.Revision==O.Core.Maximum && after.O2_Status=="sold" && after.Balance==2,"last complete transaction pair incorrectly refused or incomplete");
});
if(::Failed>0)throw "AUDIT REGRESSIONS FAILED "+::Failed;
print("AUDIT PASS "+::Passed+" regression cases; explicit engine edges; no game process\n");
