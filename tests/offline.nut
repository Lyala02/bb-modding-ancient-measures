local ROOT=vargv[0],REFERENCE=vargv[1];
::ROOT <- ROOT;::REFERENCE <- REFERENCE;
dofile(ROOT+"/tests/fixture.nut");
local checks=0;
function check(value,label){::Checks++;if(!value)throw "FAILED: "+label;}
::Checks <- 0;
function rejects(fn,label){local caught=false;try{fn();}catch(e){caught=true;}check(caught,label);}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store;

F.reset();local s=S.capture().State;
check(s.Balance==3 && s.Earned==3 && s.Spent==0,"intro wallet");
check(s.Visit==1 && s.Expires==18 && s.NextVisit==31,"initial visit cadence");
check(!C.intro(s,50,true),"intro cannot repeat");
check(S.decode(S.encode(s)).AnchorName=="Feld","state envelope roundtrip");
rejects(function(){S.decode("OE1:broken");},"malformed state");
rejects(function(){S.decode(S.encode(s)+"trailing");},"trailing bytes");
rejects(function(){local bad=clone s;bad.Balance=4;S.encode(bad);},"conservation validation");
rejects(function(){local bad=clone s;bad.Balance=-1;S.encode(bad);},"negative balance");
rejects(function(){local bad=clone s;bad.Earned=2147483647;bad.Balance=bad.Earned;C.add(bad,1);},"overflow");
foreach(amount in [0,-1,1.0,true,"1",null])rejects(function(){C.add(clone s,amount);},"invalid award type");
local empty=C.defaults();check(!C.intro(empty,9,true),"intro day gate");
check(C.intro(empty,10,false) && empty.IntroNext==17 && empty.Balance==0,"decline and retry");
check(C.intro(empty,17,true) && empty.Balance==3,"recovery after decline");

// Exercise the native scalar tag serializer, including rollback and foreign keys.
local flags=F.flags();flags.set("Foreign.Keep",23);flags.set(S.Key,S.encode(s));
local data=[],output={writeU16=function(v){::Buffer.push(v);},writeString=function(v){::Buffer.push(v);},writeU8=function(v){::Buffer.push(v);},writeI32=function(v){::Buffer.push(v);},writeBool=function(v){::Buffer.push(v);},writeF32=function(v){::Buffer.push(v);}};
::Buffer <- data;flags.onSerialize(output);
local input={Position=0,readU16=function(){return ::Buffer[this.Position++];},readString=function(){return ::Buffer[this.Position++];},readU8=function(){return ::Buffer[this.Position++];},readI32=function(){return ::Buffer[this.Position++];},readBool=function(){return ::Buffer[this.Position++];},readF32=function(){return ::Buffer[this.Position++];}};
local restored=F.flags();restored.onDeserialize(input);
check(restored.get("Foreign.Keep")==23 && S.decode(restored.get(S.Key)).Balance==3,"native flag serialization");

// The native stash class is used by the production controller fixture.
F.reset();local r=F.request(0),before=S.encode(S.capture().State);
check(O.Service.purchase(r).OK,"information purchase");
check(S.capture().State.Balance==2 && S.capture().State.O0_Status=="sold" && F.RevealCount==1,"survey charged and delivered once");
check(!O.Service.purchase(r).OK && F.RevealCount==1,"stale duplicate purchase");
check(O.Service.purchase(F.request(2)).OK && F.slots()==7 && S.capture().State.Balance==1,"parcel exact native insertion");
check(!O.Service.purchase(F.request(1)).OK,"insufficient balance");
F.reset(2);check(!O.Service.purchase(F.request(2)).OK && S.capture().State.Balance==3 && F.slots()==2,"full parcel preflight");
F.reset();F.Targets[100]=true;
check(!O.Service.purchase(F.request(0)).OK && S.capture().State.Balance==3,"independently discovered target");
F.reset();F.Targets.clear();check(!O.Service.purchase(F.request(0)).OK,"missing survey target");
F.reset();F.Near=false;check(!O.Service.purchase(F.request(1)).OK,"meeting area guard");
F.reset();F.Idle=false;check(!O.Service.purchase(F.request(1)).OK,"native menu guard");
F.reset();F.Day=18;check(!O.Service.purchase(F.request(1)).OK,"exact expiry boundary");
F.reset();F.AfterCreate=function(){::Fixture.Day=18;};
check(!O.Service.purchase(F.request(1)).OK && F.slots()==10,"expiry during preparation");

foreach(index in [-1,3,"0",null,true]){F.reset();local req=F.request();req.Index=index;check(!O.Service.purchase(req).OK,"invalid index");}
F.reset();local corrupt=F.request();corrupt.Price <- 0;corrupt.Amount <- -999;
check(O.Service.purchase(corrupt).OK && S.capture().State.Spent==1,"browser cannot supply price");

F.reset();F.InsertFailure=1;F.BeforeInsert=true;
check(!O.Service.purchase(F.request(1)).OK && S.capture().State.Balance==3 && F.slots()==10,"failure before insertion");
F.reset();F.InsertFailure=1;
check(O.Service.purchase(F.request(1)).OK && S.capture().State.Balance==0 && F.slots()==9,"post insertion callback confirmed");
F.reset();F.InsertFailure=2;
check(!O.Service.purchase(F.request(2)).OK && F.slots()==10 && S.capture().State.Balance==3,"partial parcel rolls back exact native objects");
F.reset();F.InsertFailure=3;
check(O.Service.purchase(F.request(2)).OK && F.slots()==7 && S.capture().State.Balance==2,"complete parcel survives callback failure");
F.reset();F.LoadOnInsert=true;
check(!O.Service.purchase(F.request(1)).OK && S.capture().State.Balance==0 && O.Busy==0,"load inside delivery does not charge new campaign");
F.reset();F.RevealFailure=true;
check(!O.Service.purchase(F.request()).OK && S.capture().State.Balance==3,"survey failure before effect");
F.reset();F.RevealFailure=true;F.RevealAfter=true;
check(O.Service.purchase(F.request()).OK && F.RevealCount==1 && S.capture().State.Balance==2,"survey completion acknowledged after callback");
F.reset();F.RevealPartial=true;
check(!O.Service.purchase(F.request()).OK && S.capture().State.Blocked && S.capture().State.Balance==3,"partial fog reveal blocks ambiguous operation");
check(O.Service.view().Visible && !O.Service.purchase(F.request(1)).OK,"blocked visit keeps diagnostic access and prevents other payments");
F.reset();local c=S.capture();c.State.O0_Status="pending";S.save(c,c.State);O.Ready=false;
check(S.load().Blocked && S.capture().State.O0_Status=="blocked","pending native effects never auto replay on load");

F.reset();local checkpoint=::World.Flags.get(S.Key);r=F.request();
O.Service.purchase(r);O.Epoch++;::World.Flags.set(S.Key,checkpoint);S.load();F.Targets[100]=false;
check(!O.Service.purchase(r).OK,"preload request rejected even after balance rollback");
check(O.Service.purchase(F.request()).OK && S.capture().State.Balance==2,"restored timeline buys once");
F.reset();c=S.capture();::World.Flags.set("Foreign.Keep",55);c.State.Notice="next";S.save(c,c.State);
check(::World.Flags.get("Foreign.Keep")==55 && ::World.Flags.m.len()==2,"only one owned flag");

// Work can be accepted with an empty wallet; placement failure does not consume it.
F.reset();c=S.capture();C.pay(c.State,3);S.save(c,c.State);r=F.request();F.CanPlace=false;
check(!O.Service.acceptJob(r).OK && S.capture().State.Job==0,"failed placement preflight");
F.CanPlace=true;check(O.Service.acceptJob(F.request()).OK && F.SpawnCount==1,"zero wallet job access");
check(!O.Service.acceptJob(F.request()).OK && F.SpawnCount==1,"no duplicate party");
s=S.capture().State;check(s.JobStatus=="active" && s.JobDeadline==20,"deadline snapshot");
check(!C.evidence(s,s.Job,123,14,true,true),"foreign target cannot pay");
check(C.evidence(s,s.Job,s.JobParty,14,false,true) && !C.settle(s),"defeat cannot pay");
check(C.evidence(s,s.Job,s.JobParty,14,true,false) && !C.settle(s),"surviving escort cannot pay");
check(C.evidence(s,s.Job,s.JobParty,14,true,true) && C.settle(s),"verified player recovery");
check(s.Balance==2 && !C.settle(s),"settlement exactly once");
check(!C.evidence(s,1,s.JobParty,14,true,true),"retired job cannot be reopened");
check(!C.open(s,30,7,"Feld",100) && C.open(s,31,7,"Feld",100),"visit cooldown");
check(C.beginJob(s,31),"second recurring job");C.bindJob(s,902,12,12);
check(!C.evidence(s,s.Job,s.JobParty,38,true,true),"exact deadline excludes late reward");
check(C.closeJob(s,"expired") && !C.settle(s),"expired job cannot pay");

local longest=0,cycles=2000,keyCount=S.keys().len();
s=C.defaults();s.CaseToken="c4-1";C.intro(s,10,true);
for(local i=0;i<cycles;i++) {
    local day=13+i*18;C.open(s,day,7,"Feld",0);C.beginJob(s,day);C.bindJob(s,900+i,11,12);
    C.evidence(s,s.Job,s.JobParty,day+1,true,true);check(C.settle(s),"recurring settlement");C.pay(s,2);
    local encoded=S.encode(s);if(encoded.len()>longest)longest=encoded.len();
}
check(s.Balance==3 && s.Job==cycles && longest<8192 && S.keys().len()==keyCount,"bounded long campaign without accumulating saved fields");
check(!C.evidence(s,1,900,14,true,true),"compacted old sequence cannot pay");
print("OFFLINE PASS "+::Checks+" checks; "+cycles+" recurring cycles; max envelope "+longest+" bytes\n");
