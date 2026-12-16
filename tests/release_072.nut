// Production closure controllers, native tick and native shown-town adapter.
// Engine world lookup/time/cleanup edges are supplied; no running game.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;function check(v,n){if(!v)throw "RELEASE072 FAIL: "+n;::Checks++;}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store,N=null,entities={},town=null,screen=null,cleanups=0;
O.PendingOpen <- false;::Time <- {getRealTimeF=function(){return 1.0;}};
::World.getTime <- function(){return {Days=F.Day};};
::World.getEntityByID <- function(id){return id in entities ? entities[id]:null;};
::World.EntityManager <- {getSettlements=function(){return [town];}};
local world={m={WorldTownScreen=null,MenuStack={hasBacksteps=function(){return false;}}},
    getCombatStartTime=function(){return 0;},isInLoadingScreen=function(){return false;},getCurrentTown=function(){return town;}};
function setup(visit,wallet,kind) {
    F.reset();if(visit==2){local c=S.capture();F.Day=31;C.open(c.State,31,7,"Feld",100,8,"Hohen");S.save(c,c.State);}
    if(wallet==0){local c=S.capture();C.pay(c.State,3);S.save(c,c.State);}
    O.State=world;entities={};cleanups=0;
    town={Alive=true,Allied=true,getID=function(){return 8;},isAlive=function(){return this.Alive;},isAlliedWithPlayer=function(){return this.Allied;},isDiscovered=function(){return true;}};
    entities[8] <- town;
    dofile(ROOT+"/mod/old_exchange/native.nut");N=O.Native;O.Service.Port=F;
    // Retiring world entities is an engine edge. Assert invocation without
    // fabricating a native die() or claiming that this test removes a party.
    N.cleanup=function(s){cleanups++;};
    screen={m={JSHandle="fixture-town"},getTown=function(){return town;},isVisible=function(){return true;}};
    world.m.WorldTownScreen=screen;
    local r=F.request();r.Kind <- kind;check(O.Service.acceptJob(r).OK,"actual controller accepts "+kind);
    local s=S.capture().State;
    if(kind=="recovery"){
        local flags=F.flags();flags.set("OE01.Owner",true);flags.set("OE01.Job",s.Job);
        entities[s.JobParty] <- {Flags=flags,isAlive=function(){return true;},getFlags=function(){return this.Flags;}};
    }
}
function financesEqual(a,b) {
    foreach(k in ["Balance","Earned","Spent","ReceiptCount"])if(a[k]!=b[k])return false;
    for(local i=0;i<8;i++)foreach(k in ["Amount","Incoming","Day","Reason"])if(a["R"+i+"_"+k]!=b["R"+i+"_"+k])return false;
    return true;
}
foreach(visit in [1,2])foreach(wallet in [0,3])foreach(kind in ["recovery","dispatch"])
foreach(path in kind=="recovery" ? ["abandon","deadline","missing","unbound","battle_deadline"]:["abandon","deadline","shown_hostile","shown_deadline"]) {
    setup(visit,wallet,kind);local before=S.capture().State,definition=C.jobDefinition(before.JobVariant),terms=C.jobQuote(before,kind).Terms;
    if(path=="abandon")check(O.Service.abandon(F.request()).OK,"actual abandon controller accepts once");
    else if(path=="deadline"){F.Day=before.JobDeadline;N.tick();}
    else if(path=="battle_deadline"){F.Day=before.JobDeadline;N.captureBattle([]);}
    else if(path=="missing"){entities.rawdelete(before.JobParty);N.tick();}
    else if(path=="unbound"){entities[before.JobParty].Flags.set("OE01.Job",before.Job+1);N.tick();}
    else {
        N.TownContext=S.owner();N.TownContext.World <- world;N.prepareTown(screen);
        check(S.capture().State.EntryJob==before.Job,"actual pre-show adapter records entry without payment");
        if(path=="shown_hostile")town.Allied=false;else F.Day=before.JobDeadline;
        N.confirmTown(screen);
    }
    local after=S.capture().State,expected=path=="abandon" ? "abandoned":path.find("deadline")!=null ? "expired":"failed";
    check(after.JobStatus==expected && after.RetiredJob==before.Job,"production path closes accepted job "+path);
    check(after.Notice.find(definition.Name)!=null && after.Notice.find(definition.Lost)!=null && after.Notice.find("No Tallies were paid.")!=null,"actual notice names accepted brief and unpaid outcome "+path);
    check(after.Notice.find("offer work")==null,"closed notice promises no work while cleanup may be unresolved");
    check(financesEqual(before,after),"balance earned spent and every existing receipt remain exact");
    check(after.JobVariant==before.JobVariant && after.JobKind==before.JobKind && after.JobDeadline==before.JobDeadline && C.jobQuote(after,kind).Terms==terms,"accepted terms reward variant and deadline unchanged");
    check(!C.settle(after) && !C.settleDispatch(after,after.Job,after.JobTown,F.Day),"late reward callbacks cannot pay a closed job");
    local raw=S.capture().Raw;O.Epoch++;S.load();
    check(S.capture().Raw==raw && O.Service.view().Notice==after.Notice,"whole unpaid notice survives same-build native-scalar save/load");
    check(!O.Service.abandon(F.request()).OK && S.capture().Raw==raw,"duplicate abandonment leaves the saved result untouched");
}
foreach(status in ["abandoned","expired","failed"]) {
    F.reset();local c=S.capture(),s=c.State;
    C.quoteVerification(s,{ID=100,Name="Old Camp",Type="location.bandit_camp",X=8,Y=0,Place="north of Feld"});
    check(C.beginJob(s,F.Day,"verification"),"verification intent accepted");s.JobStatus="active";
    local before=clone s;check(C.closeJob(s,status),"verification closes through the shared production function");
    check(s.Notice.find("No Tallies were paid.")!=null && s.Notice.find("No Tallies were paid.",s.Notice.find("No Tallies were paid.")+1)==null,"verification keeps one existing unpaid sentence");
    check(s.Notice.find("offer work")==null && s.CleanupPending && !C.jobAvailable(s,F.Day),"unresolved report cleanup keeps admission blocked without promising another assignment");
    check(financesEqual(before,s),"verification payment and receipts unchanged");
}
print("RELEASE072 PASS "+::Checks+" checks; generic unpaid closures through production controllers/native adapters; explicit engine edges\n");
