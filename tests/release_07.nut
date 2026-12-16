// Production core/store/controller/field report and native town/tick methods.
// Native world/visibility/navigation/callback edges below are explicit fakes.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;function check(v,n){if(!v)throw "RELEASE07 FAIL: "+n;::Checks++;}
function rejects(f,n){local yes=false;try{f();}catch(e){yes=true;}check(yes,n);}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store,V=O.FieldReport;
O.PendingOpen <- false;
::Const <- {World={LocationType={Unique=1}}};::Tactical <- {State=null,isActive=function(){return false;}};
::Time <- {getRealTimeF=function(){return 0.0;}};
local activeContract=null,seen=false,registry={},locations=[],routeCalls=0,routeOK=true,readTroops=0,markerSets=0,markerRemoves=0,fault="",originalFlags=null,atMarker=[];
function tile(x,y,d=8){return {ID=x*1000+y,SquareCoords={X=x,Y=y},Pos={X=x,Y=y},getDistanceTo=function(t){return t.ID==this.ID ? 0:d;},getDirection8To=function(t){return 0;}};}
local player={isAlive=function(){return true;},isAbleToSee=function(p){return seen;},getTile=function(){return tile(1,1);}};
local w={m={CombatProperties=null,EventScreen={isVisible=function(){return false;},isAnimating=function(){return false;}},WorldTownScreen={isVisible=function(){return false;}},CombatDialog={isVisible=function(){return false;}},MenuStack={hasBacksteps=function(){return false;}}},
 isInLoadingScreen=function(){return false;},getCombatStartTime=function(){return 0;},getPlayer=function(){return player;}};
local town={getID=function(){return 7;},getName=function(){return "Feld";},isAlive=function(){return true;},isDiscovered=function(){return true;},isAlliedWithPlayer=function(){return true;},getTile=function(){return tile(0,0);}};
local camp=null,N=null;
function reset() {
    F.reset();seen=false;activeContract=null;routeCalls=0;routeOK=true;readTroops=0;markerSets=0;markerRemoves=0;fault="";atMarker=[];w.m.WorldTownScreen={isVisible=function(){return false;}};
    ::World.State <- w;O.State=w;::World.getTime <- function(){return {Days=F.Day};};::World.Contracts <- {getActiveContract=function(){return activeContract;}};
    ::World.getEntityByID <- function(id){return id in registry ? registry[id]:null;};
    ::World.EntityManager <- {getLocations=function(){return locations;},getSettlements=function(){return [town];}};
    dofile(ROOT+"/mod/old_exchange/native.nut");N=O.Native;N.near=function(s){return F.Near;};N.place=function(t,s){return "north of "+s.AnchorName;};
    N.route=function(a,b,d=18,steps=64){routeCalls++;check(d==18 && steps==64,"finite verification route budget");return routeOK;};
    local flags=F.flags(),set=flags.set,remove=flags.remove;
    flags.set=function(k,v){
        if(k==V.Marker){markerSets++;atMarker.push(S.capture().State);if(fault=="set_before")throw "set refused";}
        set.call(this,k,v);
        if(k==V.Marker && fault=="set_after")throw "set returned after commit";
        if(k==V.Marker && fault=="set_load"){::World.Flags=F.flags();O.Epoch++;}
    };
    flags.remove=function(k){
        if(k==V.Marker){markerRemoves++;if(fault=="remove_before")throw "remove refused";}
        remove.call(this,k);
        if(k==V.Marker && fault=="remove_after")throw "remove returned after commit";
    };
    camp={m={OnDiscovered=null,OnEnter=null,OnDestroyed=null,OnEnterCallback=null,OnCombatWithPlayerCallback=null},Flags=flags,ID=100,Alive=true,Mapped=true,Hidden=true,Occupied=true,Owner=null,
        isAlive=function(){return this.Alive;},isLocation=function(){return true;},isDiscovered=function(){return this.Mapped;},isAlliedWithPlayer=function(){return false;},
        getTypeID=function(){return "location.bandit_camp";},getOwner=function(){return this.Owner;},isLocationType=function(t){return false;},
        getID=function(){return this.ID;},getFlags=function(){return this.Flags;},getTile=function(){return tile(8,0);},getName=function(){return "Old Camp";},
        getTroops=function(){readTroops++;return this.Occupied ? [{}]:[];},isHiddenToPlayer=function(){return this.Hidden;}};
    registry={};registry[7] <- town;registry[100] <- camp;locations=[camp];originalFlags=::World.Flags;
    local c=S.capture(),s=c.State;C.quoteVerification(s,{ID=100,Name="Old Camp",Type="location.bandit_camp",X=8,Y=0,Place="north of Feld"});C.advance(s);S.save(c,s);
}
function request(){local c=S.capture();return {Epoch=c.Epoch,Visit=c.State.Visit,Revision=c.State.Revision,Kind="verification"};}
function accept(){return O.Service.acceptJob(request());}
function observe(){seen=true;camp.Hidden=false;N.tick();}
function expire(){local c=S.capture();F.Day=c.State.JobDeadline;N.tick();}
function returnProof() {local c=S.capture();check(C.prepareEntry(c.State,c.State.Job,c.State.JobTown,F.Day),"actual return requires stage-one proof");S.save(c,c.State);return c;}
reset();local c=S.capture(),q=V.select(c.State,town);check(q!=null && q.ID==100 && q.X==8 && routeCalls==1,"mapped occupied candidate quoted once with finite actual route");
check(!seen && markerSets==0 && markerRemoves==0 && camp.Flags.m.len()==0,"selection never marks/reveals/materializes a camp");
camp.Mapped=false;readTroops=0;check(V.select(c.State,town)==null && readTroops==0,"unmapped camp exposes no hidden troop occupancy");camp.Mapped=true;
camp.Occupied=false;check(V.select(c.State,town)==null,"empty actual camp is unavailable without defender creation");camp.Occupied=true;
camp.m.OnEnter=function(){};check(V.select(c.State,town)==null,"foreign camp callback refuses");camp.m.OnEnter=null;
camp.Flags.set(V.Marker,false);check(V.select(c.State,town)==null,"false-valued marker presence is still a conflict");camp.Flags.remove(V.Marker);
seen=true;camp.Hidden=false;check(!V.available(S.capture().State),"currently visible camp cannot be accepted");seen=false;camp.Hidden=true;
activeContract={};check(!V.available(S.capture().State),"acceptance requires no active vanilla contract");activeContract=null;
routeOK=false;check(V.select(c.State,town)==null,"unreachable mapped camp remains unavailable");routeOK=true;
locations=[];for(local i=0;i<12;i++){local p=clone camp;p.ID=100+i;registry[p.ID] <- p;locations.push(p);}routeCalls=0;routeOK=false;
check(V.select(c.State,town)==null && routeCalls==8,"candidate rotation performs at most eight route probes");
reset();local before=S.capture().State,raw=S.capture().Raw;check(accept().OK,"production controller accepts one saved report");
local active=S.capture().State;check(active.JobKind=="verification" && active.JobStatus=="active" && active.CleanupPending && active.JobTarget==100 && active.JobTown==7
 && active.JobDeadline==20 && active.JobParty==0 && active.Balance==before.Balance && active.Earned==before.Earned && markerSets==1 && camp.Flags.get(V.Marker)==active.Job,"full accepted binding precedes one exact native marker");
check(atMarker.len()==1 && atMarker[0].JobStatus=="spawning" && atMarker[0].CleanupPending && atMarker[0].JobTarget==100 && atMarker[0].JobTown==7 && atMarker[0].JobDeadline==20,"native marker sees complete committed nonpaying write-ahead identity");
check(!O.Service.acceptJob(request()).OK && markerSets==1,"duplicate/current acceptance cannot repeat marker or opportunity");
check(!C.prepareEntry(active,active.Job,7,F.Day),"return before observation is not proof");
activeContract={};observe();local proved=S.capture().State;
check(proved.ProofResult=="occupied" && proved.ProofDay==13 && proved.Balance==before.Balance && proved.ReceiptCount==before.ReceiptCount,"actual sight gives dated occupied proof without payment, unrelated later contract allowed");
raw=S.capture().Raw;N.tick();check(S.capture().Raw==raw,"repeated occupied sight is idempotent");activeContract=null;
// Destruction after proof preserves the dated report. Return is the original town.
camp.Alive=false;N.tick();check(S.capture().State.JobStatus=="active","post-proof camp destruction does not erase dated evidence");
c=returnProof();check(!C.settleVerification(c.State,c.State.Job,8,F.Day),"other town cannot collect report");
check(C.settleVerification(c.State,c.State.Job,7,F.Day),"original contact settles once");S.save(c,c.State);V.cleanup(c,c.State);
local settled=S.capture().State;check(settled.JobStatus=="won" && settled.Balance==before.Balance+2 && settled.ReceiptCount==before.ReceiptCount+1 && !settled.CleanupPending,"return pays exactly two and retires known missing target cleanup");
check(!C.settleVerification(settled,settled.Job,7,F.Day),"duplicate return cannot pay again");
reset();check(accept().OK,"fresh report for exact native marker cleanup");observe();c=returnProof();C.settleVerification(c.State,c.State.Job,7,F.Day);S.save(c,c.State);V.cleanup(c,c.State);
check(markerSets==1 && markerRemoves==1 && !camp.Flags.has(V.Marker) && !S.capture().State.Blocked && !S.capture().State.CleanupPending,"one write-ahead removal clears only exact owned marker");
raw=S.capture().Raw;N.tick();check(markerRemoves==1 && S.capture().Raw==raw,"settled tick does not replay cleanup");
foreach(proof in [false,true]) {
 reset();accept();if(proof)observe();expire();local expired=S.capture().State;
 check(expired.JobStatus=="expired" && expired.Balance==3 && expired.Earned==3 && expired.ReceiptCount==1 && !expired.CleanupPending && markerRemoves==1,"deadline first expires either stage without payment and cleans exact marker");
}
reset();accept();F.Day=20;seen=true;camp.Hidden=false;N.tick();check(S.capture().State.JobStatus=="expired" && S.capture().State.ProofResult=="","deadline-day sight never creates proof");
reset();accept();camp.Occupied=false;N.tick();check(S.capture().State.JobStatus=="failed" && S.capture().State.Balance==3,"emptied camp before sight fails unpaid");
reset();accept();camp.Flags.set(V.Marker,999);N.tick();check(S.capture().State.Blocked && S.capture().State.CleanupPending && camp.Flags.get(V.Marker)==999 && markerRemoves==0,"foreign marker is quarantined, never removed");
raw=S.capture().Raw;N.tick();S.load();N.tick();
check(S.capture().Raw==raw && markerRemoves==0,"unchanged foreign marker quarantine is stable across world ticks and reload");
reset();accept();camp.m.OnEnter=function(){};N.tick();
raw=S.capture().Raw;N.tick();S.load();N.tick();
check(S.capture().Raw==raw && S.capture().State.Blocked && markerRemoves==0,"changed camp callback is quarantined once without marker removal");
reset();accept();check(O.Service.abandon(request()).OK && S.capture().State.JobStatus=="abandoned" && !S.capture().State.CleanupPending && markerRemoves==1,"normal abandonment retires and cleans exact marker without payment");
foreach(mode in ["set_before","set_after"]) {
 reset();fault=mode;local result=accept(),s=S.capture().State;
 check(markerSets==1 && O.Busy==0 && s.Balance==3 && (mode=="set_after" ? result.OK && s.JobStatus=="active":!result.OK && s.JobStatus=="blocked" && s.Blocked && s.CleanupPending),"marker callback known/unknown outcome never writes twice: "+mode);
 raw=S.capture().Raw;S.load();check(markerSets==1 && (mode=="set_after" || S.capture().State.Blocked),"load never repeats acceptance marker");
}
reset();fault="set_load";rejects(function(){accept();},"marker callback changed campaign owner refuses old finalization");
check(::World.Flags!=originalFlags && ::World.Flags.m.len()==0 && O.Busy==0 && markerSets==1,"replacement company receives no old-account commit");
foreach(mode in ["remove_before","remove_after"]) {
 reset();accept();observe();c=returnProof();C.settleVerification(c.State,c.State.Job,7,F.Day);S.save(c,c.State);fault=mode;V.cleanup(c,c.State);local s=S.capture().State;
 check(s.Balance==5 && s.JobStatus=="won" && markerRemoves==1 && O.Busy==0,"cleanup callback cannot undo or duplicate settled receipt: "+mode);
 if(mode=="remove_before") {
  check(s.Blocked && s.CleanupPending && camp.Flags.has(V.Marker),"uncertain removal keeps persisted exact binding/quarantine");
  fault="";N.tick();S.load();N.tick();check(markerRemoves==1 && S.capture().State.CleanupPending,"uncertain removal never automatically replays across tick/load");
  local next=S.capture().State;F.Day=31;next.NextVisit=31;check(!C.beginJob(next,31,"recovery"),"pending cleanup cannot be overwritten by another assignment");
 }else check(!s.Blocked && !s.CleanupPending && !camp.Flags.has(V.Marker),"throw after known absence is completed without a second removal");
}
reset();accept();observe();c=returnProof();local pending=S.encode(c.State);S.load();check(S.capture().State.EntryJob==0 && S.capture().State.ProofResult=="occupied","reload preserves occupied stage but requires a new real town presentation");
rejects(function(){S.decode("OE6:"+pending.slice(4));},"OE6 saves explicitly rejected without adapter");
// The native preparation hook runs before the screen is visible. Only its real
// onScreenShown confirmation may settle, even after the five-day meeting ends.
reset();accept();observe();local screenVisible=false,screen={m={JSHandle="native-test-handle"},getTown=function(){return town;},isVisible=function(){return screenVisible;}};
w.m.WorldTownScreen=screen;w.getCurrentTown <- function(){return town;};N.TownContext=S.owner();N.TownContext.World <- w;
F.Day=19;N.prepareTown(screen);check(S.capture().State.EntryJob==1 && S.capture().State.Balance==3,"not-yet-visible native preparation saves proof without paying after broker expiry");
N.confirmTown(screen);check(S.capture().State.EntryJob==0 && S.capture().State.Balance==3,"unshown screen confirmation cancels provisional entry without payment");
N.TownContext=S.owner();N.TownContext.World <- w;N.prepareTown(screen);screenVisible=true;N.confirmTown(screen);
check(S.capture().State.JobStatus=="won" && S.capture().State.Balance==5 && markerRemoves==1,"actual native shown callback pays one dated report after broker departure");
N.confirmTown(screen);check(S.capture().State.Balance==5,"duplicate native shown callback cannot pay twice");
reset();accept();observe();screenVisible=false;w.m.WorldTownScreen=screen;N.TownContext=S.owner();N.TownContext.World <- w;F.Day=19;N.prepareTown(screen);F.Day=20;screenVisible=true;N.confirmTown(screen);
check(S.capture().State.JobStatus=="expired" && S.capture().State.Balance==3 && markerRemoves==1,"deadline crossed between preparation and real shown callback pays nothing");
reset();accept();observe();screenVisible=false;w.m.WorldTownScreen=screen;N.TownContext=S.owner();N.TownContext.World <- w;F.Day=19;N.prepareTown(screen);
check(S.capture().State.EntryJob==1,"deadline and hostile-destination fixture has valid prepared entry");
F.Day=20;screenVisible=true;N.dispatchValid=function(id){return false;};N.confirmTown(screen);
check(S.capture().State.JobStatus=="expired" && S.capture().State.Balance==3 && markerRemoves==1,"deadline takes precedence when the shown destination has also turned hostile");
// Cache withdrawal and report observation must both persist in the same tick.
foreach(stage in ["unseen","occupied","simultaneous","same_category"]) {
    reset();c=S.capture();
    foreach(day in [31,49]){F.Day=day;C.open(c.State,day,7,"Feld",200,8,"Hohen");}
    O.Catalogue.cache(c.State,200,"shield");
    C.quoteVerification(c.State,{ID=100,Name="Old Camp",Type="location.bandit_camp",X=8,Y=0,Place="north of Feld"});S.save(c,c.State);
    local categories=["shield"],cacheReads=0;
    N.cacheCategories=function(id,allowDiscovered=false,checkAdmission=true){cacheReads++;return categories;};
    N.validInformation=function(s,index,info=null,delivered=false){return categories.find(s.O0_Category)!=null;};
    N.dispatchValid=function(id){return true;};
    check(accept().OK,"combined cache/report accepts real report: "+stage);
    if(stage=="occupied")observe();
    local before=S.capture();
    if(stage!="same_category")categories=[]; // A native same-category replacement still qualifies.
    if(stage=="simultaneous"){seen=true;camp.Hidden=false;}
    N.tick();local after=S.capture();
    check(cacheReads>0 && after.State.O0_Status==(stage=="same_category" ? "open":"unavailable"),"native withdrawal retained: "+stage);
    check(after.State.ProofResult==((stage=="occupied" || stage=="simultaneous") ? "occupied":""),"observation still executes when already dirty: "+stage);
    check(after.State.Balance==before.State.Balance && after.State.Earned==before.State.Earned && after.State.Spent==before.State.Spent
        && after.State.ReceiptCount==before.State.ReceiptCount && after.State.ReportCount==before.State.ReportCount
        && after.State.Job==before.State.Job && after.State.JobTarget==before.State.JobTarget && after.State.JobTown==before.State.JobTown
        && after.State.JobDeadline==before.State.JobDeadline && after.State.JobTakenVisit==before.State.JobTakenVisit,"no finance/receipt/job-binding change: "+stage);
    if(stage!="same_category")check(after.Raw!=before.Raw && after.State.Revision>before.State.Revision,"withdrawal commits revision: "+stage);
    else check(after.Raw==before.Raw,"valid category/no observation is unchanged control");
    categories=["shield"];local view=O.Service.view();
    check(view.Offers[0].CanBuy==(stage=="same_category"),"evidence return never reopens withdrawn row: "+stage);
    local roundtrip=S.encode(after.State);check(S.encode(S.decode(roundtrip))==roundtrip,"same-build roundtrip: "+stage);
    S.load();check(S.capture().State.O0_Status==after.State.O0_Status && S.capture().State.Balance==before.State.Balance,"reload retains withdrawal without payment: "+stage);
}
print("RELEASE07 PASS "+::Checks+" checks; production field-report core/controller/marker/tick with explicit native world/navigation/visibility edges\n");
