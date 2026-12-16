// Actual read-only observer callback over production schema8 state; engine/world edges are fixtures.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/stock_fixture_05.nut");
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store;
O.Version <- vargv[2];
::ObserverChecks <- 0;
::check=function(v,n){::ObserverChecks++;if(!v)throw "OBSERVER_SCHEMA8_ASSERT "+n;};
::World.State <- {getCombatStartTime=function(){return 0;}};
::World.getTime <- function(){return {Days=::Fixture.Day};};
::ObserverCallback <- null;
::AgentBridge <- {register=function(id,callback){check(id=="audit.economy_snapshot","exact developer-only route");::ObserverCallback=callback;}};
dofile(ROOT+"/tests/agent_bridge/economy_observer.nut");
function escaped(text){local out="\"";foreach(c in text){if(c==34)out+="\\\"";else if(c==92)out+="\\\\";else if(c==10)out+="\\n";else out+=format("%c",c);}return out+"\"";}
function json(v){
 local kind=typeof v;
 if(kind=="string")return escaped(v);
 if(kind=="integer"||kind=="float")return v.tostring();
 if(kind=="bool")return v?"true":"false";
 if(v==null)return "null";
 local parts=[];
 if(kind=="array"){foreach(x in v)parts.push(json(x));}
 else{local keys=[];foreach(k,x in v)keys.push(k);keys.sort();foreach(k in keys)parts.push(escaped(k)+":"+json(v[k]));}
 local out=kind=="array"?"[":"{";foreach(i,p in parts){if(i)out+=",";out+=p;}return out+(kind=="array"?"]":"}");
}
function emit(label){local before=S.capture().Raw,view=::ObserverCallback({});check(S.capture().Raw==before&&O.Busy==0,"snapshot never writes or retains Busy");print("OE_OBSERVER_SAMPLE "+label+" "+json(view)+"\n");}
function rejects(label,fn){local caught=false;try{fn();}catch(e){caught=true;}check(caught,label);print("OE_OBSERVER_REFUSAL "+label+"\n");}
emit("settled_meeting");
local c=S.capture();C.beginJob(c.State,13,"recovery");C.bindJob(c.State,99,1,1);S.save(c,c.State);emit("active_recovery");
F.reset(80);c=S.capture();C.beginJob(c.State,13,"dispatch");C.bindDispatch(c.State);S.save(c,c.State);emit("active_dispatch");
F.reset(80);c=S.capture();C.quoteVerification(c.State,{ID=100,Name="Camp",Type="location.bandit_camp",X=1,Y=1,Place="near Feld"});
C.beginJob(c.State,13,"verification");c.State.JobStatus="active";S.save(c,c.State);emit("active_verification");
foreach(plan in ["onward","carry"]){
 F.reset(80);c=S.capture();local s=c.State;s.CollectTown=8;s.CollectName="Hohen";C.advance(s);S.save(c,s);
 check(O.Bonded.begin(s,13,plan),"real collection plan begins");S.save(c,s);emit(plan+"_awaiting_pickup");
 check(O.Bonded.prepare(s,8,14),"real entry intent");F.Day=14;
 if(plan=="onward"){check(O.Bonded.onward(s,8,14),"onward settles once");S.save(c,s);emit("onward_won");}
 else{
  check(O.Bonded.armCarry(s),"saved collecting intent");S.save(c,s);emit("carry_collecting");
  local flags=F.flags();flags.set("OE.Token",s.CaseToken);flags.set("OE.Job",s.Job);flags.set("OE.Plan","carry");flags.set("OE.Rev",1);
  local item={getID=function(){return "misc.oe_bonded_case";},getFlags=function(){return flags;}};
  check(O.Bonded.carried(s,item),"exact flagged case helper readback");S.save(c,s);emit("carry_carried");
  check(O.Bonded.prepare(s,7,15)&&O.Bonded.armReturn(s),"saved returning intent");F.Day=15;S.save(c,s);emit("carry_returning");
  check(O.Bonded.returned(s),"return settles once");S.save(c,s);emit("carry_won");
 }
}
local before=S.capture().Raw,version=O.Version;
O.Version="0.0.0";rejects("wrong_runtime_version",function(){::ObserverCallback({});});O.Version=version;
O.Busy=1;rejects("busy",function(){::ObserverCallback({});});O.Busy=0;
O.Ready=false;rejects("not_ready",function(){::ObserverCallback({});});O.Ready=true;
rejects("unknown_argument",function(){::ObserverCallback({extra=true});});
local epoch=O.Epoch;
::World.getTime=function(){O.Epoch++;return {Days=F.Day};};rejects("stale_owner_during_clock_read",function(){::ObserverCallback({});});O.Epoch=epoch;
local replacement=clone O;
check(replacement!=O && replacement.Epoch==O.Epoch,"distinct runtime retains same epoch");
::World.getTime=function(){::OldExchangeRuntime=replacement;return {Days=F.Day};};rejects("replaced_runtime_same_epoch_during_clock_read",function(){::ObserverCallback({});});
check(::OldExchangeRuntime==replacement && replacement.Epoch==epoch && replacement.Ready && replacement.Busy==0,"refusal leaves replacement runtime unchanged");::OldExchangeRuntime=O;
local world=::World,worldState=world.State;
::World.getTime=function(){::World=clone world;return {Days=F.Day};};rejects("replaced_world_during_clock_read",function(){::ObserverCallback({});});::World=world;
::World.getTime=function(){::World.State={getCombatStartTime=function(){return 0;}};return {Days=F.Day};};rejects("replaced_state_during_clock_read",function(){::ObserverCallback({});});::World.State=worldState;
::World.getTime=function(){return {Days=F.Day};};
::World.Flags.set(S.Key,"OE7:"+before.slice(4));rejects("wrong_save_schema",function(){::ObserverCallback({});});::World.Flags.set(S.Key,before);
check(S.capture().Raw==before&&O.Busy==0,"negative snapshots preserve original account");
print("OBSERVER_SCHEMA8_PASS "+::ObserverChecks+" checks; interpreted production observer, not native game\n");
