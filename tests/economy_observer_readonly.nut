// Production account decoder/projection, explicit world/Bridge fixture edges.
local root=vargv[0],passed=0,writes=0,reads=0,day=10,hook=null,action=null;
function check(value,label){if(!value)throw label;passed++;}
function rejects(fn){try{fn();return false;}catch(e){return true;}}
::OldExchangeRuntime <- {Version="0.7.0",Epoch=1,Ready=true,Busy=0};
local O=::OldExchangeRuntime;
foreach(name in ["core","codec","catalogue","store","stock"])dofile(root+"/mod/old_exchange/"+name+".nut");
local flags={Values={},get=function(key){reads++;if(hook!=null)hook();return this.Values[key];},
    set=function(key,value){writes++;this.Values[key] <- value;}};
::World <- {Flags=flags,getTime=function(){return {Days=day};},State={getCombatStartTime=function(){return 0;}}};
::Math <- {rand=function(a,b){throw "Readonly observer must never consume RNG";}};
::AgentBridge <- {register=function(name,callback){check(name=="audit.economy_snapshot","one read-only action");action=callback;}};
dofile(root+"/tests/agent_bridge/economy_observer.nut");
local s=O.Core.defaults();flags.Values[O.Store.Key] <- O.Store.encode(s);
local original=flags.Values[O.Store.Key],result=action({});
check(result.visit==0 && result.balance==0 && result.offers.len()==0,"uncontacted snapshot creates no meeting or currency");
check(flags.Values[O.Store.Key]==original && writes==0,"uncontacted account remains byte exact without flag writes");
check(!("Raw" in result) && !("AnchorName" in result) && !("Notice" in result),"no raw account or private name projection");
check(O.Core.intro(s,10,true) && O.Core.open(s,13,7,"PRIVATE TOWN",0),"declared core-only appointment fixture");
day=13;flags.Values[O.Store.Key]=O.Store.encode(s);original=flags.Values[O.Store.Key];
result=action({});
check(result.visit==1 && result.broker=="factor" && result.opened==13 && result.next_visit==31,"saved visit timing is observed verbatim");
check(result.balance==3 && result.earned==3 && result.spent==0 && result.receipts.len()==1,"wallet and bounded receipt ring observed");
check(result.offers.len()==3 && result.offers[0].key=="service:0" && !("Name" in result.offers[0]),"saved offers projected without constructing or renaming goods");
check(action({}).revision==result.revision && flags.Values[O.Store.Key]==original && writes==0,"repeat snapshot is quiet and cannot reroll visit/account");
check(rejects(function(){action({force=true});}),"unknown inputs rejected");
O.Busy=1;check(rejects(function(){action({});}),"in-progress native transaction refused");O.Busy=0;
O.Ready=false;check(rejects(function(){action({});}),"unready campaign refused");O.Ready=true;
O.Version="other";check(rejects(function(){action({});}),"wrong runtime version refused");O.Version="0.7.0";
::World.State.getCombatStartTime=function(){return 1;};check(rejects(function(){action({});}),"combat snapshot refused");::World.State.getCombatStartTime=function(){return 0;};
local priorEpoch=O.Epoch;hook=function(){hook=null;::OldExchangeRuntime.Epoch++;};
check(rejects(function(){action({});}) && writes==0,"epoch changed by an external getter refuses without writes");O.Epoch=priorEpoch;
local beforeRead=reads;hook=function(){if(reads==beforeRead+2){hook=null;::OldExchangeRuntime.Ready=false;}};
check(rejects(function(){action({});}) && writes==0,"late native flag getter readiness loss refuses without writes");O.Ready=true;
::World.getTime=function(){::World.Flags={get=function(key){return original;}};return {Days=day};};
check(rejects(function(){action({});}) && writes==0,"replaced world owner refuses without writes");
print("PASS "+passed+" read-only economy observer checks; explicit fixture, no native game\n");
