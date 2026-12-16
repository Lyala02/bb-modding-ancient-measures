// Production transactions, actual native item/stash/tag/serialization methods.
// World, screen/navigation, factories, RNG and typed stream framing are explicit engine stand-ins.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];dofile(ROOT+"/tests/fixture.nut");dofile(ROOT+"/tests/refit_fixture.nut");
::Checks <- 0;function check(v,n){if(!v)throw "BONDED080 FAIL: "+n;::Checks++;}
function rejects(f,n){local yes=false;try{f();}catch(e){yes=true;}check(yes,n);}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store,B=O.Bonded,R=::RefitFixture,N=null;
O.PendingOpen <- false;
local script="scripts/items/misc/oe_bonded_case";dofile(ROOT+"/mod/"+script+".nut");
R.Prototypes[script] <- ::oe_bonded_case;R.Hashes[script] <- ++R.NextHash;R.Scripts[R.NextHash] <- script;
::new <- function(path){return ::RefitFixture.make(path);};
::Time <- {getRealTimeF=function(){return 0.0;}};
local towns={},w=null,screen=null,currentTown=null,visible=false,fault="",effects=[],inserted=0,removed=0,created=0,reentrant=false,routeCalls=0;
function town(id,name) {return {ID=id,Name=name,Alive=true,Allied=true,Mapped=true,
    getID=function(){return this.ID;},getName=function(){return this.Name;},isAlive=function(){return this.Alive;},isAlliedWithPlayer=function(){return this.Allied;},isDiscovered=function(){return this.Mapped;},
    getTile=function(){return {ID=this.ID,getDistanceTo=function(other){return other.ID==this.ID ? 0:6;}};}};}
function reset(slots=4) {
    F.reset(slots);F.Stash.setID("player");fault="";effects=[];inserted=0;removed=0;created=0;reentrant=false;routeCalls=0;visible=false;
    towns={};towns[7] <- town(7,"Feld");towns[8] <- town(8,"Hohen");currentTown=towns[7];
    screen={m={JSHandle="test-native-handle"},getTown=function(){return currentTown;},isVisible=function(){return visible;}};
    w={m={WorldTownScreen=screen,MenuStack={hasBacksteps=function(){return false;}},CombatProperties=null},
        isInLoadingScreen=function(){return false;},getCombatStartTime=function(){return 0;},getCurrentTown=function(){return currentTown;},getPlayer=function(){return {};}};
    O.State=w;::World.State <- w;::World.getTime <- function(){return {Days=F.Day};};::World.getEntityByID <- function(id){return id in towns ? towns[id]:null;};
    ::World.EntityManager <- {getSettlements=function(){local out=[];foreach(id,t in towns)out.push(t);return out;}};
    ::World.Contracts <- {getActiveContract=function(){return null;}};
    dofile(ROOT+"/mod/old_exchange/native.nut");N=O.Native;N.cleanup=function(s){};N.near=function(s){return F.Near;};N.idle=function(allow=false){return true;};
    N.validInformation=F.validInformation.bindenv(F);
    N.route=function(a,b,d=18,steps=64){routeCalls++;check(d==18 && steps==64,"collection uses existing finite eighteen-hex/64-step dispatch budget");return F.CanRoute;};
    local create=N.createCase,insert=N.insert,remove=N.remove;
    N.createCase=function(s) {
        created++;local item=create.call(this,s);
        if(fault=="create_stash")F.Stash=F.stash(4);
        if(fault=="create_owner"){O.Epoch++;::World.Flags=F.flags();S.initialize("same world","c99-88");}
        if(fault=="create_screen")visible=false;
        if(fault=="create_day")F.Day++;
        return item;
    };
    N.insert=function(d,item) {
        inserted++;effects.push(S.capture().State);check(O.Busy>0,"native insertion occurs under the real I/O busy fence");
        reentrant=!O.Service.acceptJob(F.request()).OK;
        if(fault=="insert_before")throw "insertion refused";
        insert.call(this,d,item);
        if(fault=="insert_after")throw "insertion callback threw after write";
        if(fault=="insert_stash")F.Stash=F.stash(4);
        if(fault=="insert_owner"){O.Epoch++;::World.Flags=F.flags();S.initialize("replacement","c99-88");}
        if(fault=="insert_screen")visible=false;
    };
    N.remove=function(d,item) {
        removed++;effects.push(S.capture().State);check(O.Busy>0,"native removal occurs under the real I/O busy fence");
        if(fault=="remove_before")throw "removal refused";
        remove.call(this,d,item);
        if(fault=="remove_after")throw "removal callback threw after write";
        if(fault=="remove_stash")F.Stash=F.stash(4);
        if(fault=="remove_screen")visible=false;
        if(fault=="remove_owner"){O.Epoch++;::World.Flags=F.flags();S.initialize("replacement","c99-88");}
    };
    local c=S.capture();c.State.CollectTown=8;c.State.CollectName="Hohen";C.advance(c.State);S.save(c,c.State);O.Service.Port=N;
}
function request(plan="carry") {local r=F.request();r.Kind <- "collection";r.Plan <- plan;return r;}
function accept(plan="carry") {return O.Service.acceptJob(request(plan));}
function prepare(id) {currentTown=towns[id];visible=false;N.TownContext=S.owner();N.TownContext.World <- w;N.prepareTown(screen);}
function show(id) {prepare(id);visible=true;N.confirmTown(screen);}
function bound(token=null,job=null,plan="carry",revision=1) {
    local s=S.capture().State,item=::new(script);item.bind(token==null ? s.CaseToken:token,job==null ? s.Job:job,plan,revision);return item;
}
function financial(s,earned,receipts,n) {check(s.Balance==earned && s.Earned==earned && s.Spent==0 && s.ReceiptCount==receipts,n);}

// Immutable quotes and one acceptance opportunity: clients cannot pick money/destination/brief.
reset();local before=S.capture().Raw,r=request();r.Reward <- 99;r.Town <- 999;r.Variant <- "forged";
check(O.Service.acceptJob(r).OK,"production controller accepts offered carry plan");
local s=S.capture().State;check(s.JobKind=="collection" && s.JobVariant=="bonded_factor" && s.CollectTown==8 && s.JobTown==7 && s.JobDeadline==23,"complete accepted terms are saved without client substitutions");
financial(s,3,1,"acceptance earns no money");check(!O.Service.acceptJob(r).OK,"repeated acceptance cannot consume a second opportunity");
check(!O.Service.acceptJob(F.request()).OK,"collection excludes recovery in the same meeting");
reset();r=request("forged");before=S.capture().Raw;check(!O.Service.acceptJob(r).OK && S.capture().Raw==before,"unknown plan is refused without accepting work");
reset();towns[8].Allied=false;before=S.capture().Raw;check(!accept().OK && S.capture().Raw==before,"hostile saved pickup is rechecked before acceptance");
reset();F.CanRoute=false;check(!accept().OK && S.capture().State.Job==0,"a vanished saved route cannot be accepted");
reset();local view=O.Service.view(),row=view.Jobs[3];
foreach(plan in row.Plans)check(plan.Terms.find("Feld")!=null && plan.Terms.find("Hohen")!=null && plan.Terms.find("ten days")!=null && plan.Terms.find("automatically")!=null,"each selected confirmation contains immutable towns, automatic handover and deadline");
foreach(plan in row.Plans)check(plan.Terms.find("before day "+(F.Day+10))!=null,"offered terms name the exact deadline computed from the same day as acceptance");
before=S.capture().Raw;F.Day++;local tomorrow=O.Service.view();
foreach(plan in tomorrow.Jobs[3].Plans)check(plan.Terms.find("before day "+(F.Day+10))!=null,"a refreshed quote advances the displayed deadline without accepting work");
check(S.capture().Raw==before,"deadline display never writes the saved account");
check(view.Jobs[0].Kind=="recovery" && view.Jobs[1].Kind=="dispatch" && view.Jobs[2].Kind=="verification","collection preserves all ordinary quoted families");

// Onward payment is independent of stash capacity and survives broker expiry.
reset(0);accept("onward");F.Day=19;
N.delivery=function(){throw "onward must never inspect inventory";};N.slots=function(){throw "onward must never require capacity";};
prepare(8);financial(S.capture().State,3,1,"preparation before actual shown callback remains unpaid");
visible=true;N.confirmTown(screen);s=S.capture().State;
check(s.JobStatus=="won" && s.RetiredJob==s.Job && s.EntryJob==0 && created==0 && inserted==0 && removed==0,"full-stash onward closes atomically with no item operation after broker departure");financial(s,4,2,"one onward receipt pays exactly one");
N.confirmTown(screen);show(8);financial(S.capture().State,4,2,"duplicate town presentation cannot pay again");

// Carry write-ahead, exact object readback, return with a full stash, native flags roundtrip.
reset();accept();show(8);s=S.capture().State;
check(s.CollectStage=="carried" && s.CollectIntent=="" && inserted==1 && reentrant && effects[0].CollectIntent=="collecting" && effects[0].CollectStage=="collecting","persisted collecting intent precedes one insertion and blocks reentrant jobs");
financial(s,3,1,"case pickup pays nothing");local original=B.find(F.Stash,s)[0],instance=original.getInstanceID(),writer=R.writer();original.onSerialize(writer);
local restored=::new(script);restored.onDeserialize(R.reader(writer.Data));
check(instance!=restored.getInstanceID() && B.matches(restored,s),"actual native item/tag serialization preserves binding across a different transient object ID");
check(restored.getValue()==0 && !restored.isSellable() && !restored.isDroppedAsLoot() && restored.isItemType(::Const.Items.ItemType.Quest) && restored.getSlotType()==::Const.ItemSlot.None,"actual case has zero value, quest protection and no equipment slot");
F.Stash.m.Items[0]=restored;O.Epoch++;S.load();check(B.matches(restored,S.capture().State) && S.capture().State.CaseToken==s.CaseToken,"exact-build reload preserves saved account identity without replay");
F.Day=22;for(local i=0;i<F.Stash.m.Items.len();i++)if(F.Stash.m.Items[i]==null)F.Stash.m.Items[i]=R.make("scripts/items/armor/armor");
show(7);s=S.capture().State;check(s.JobStatus=="won" && removed==1 && effects.top().CollectIntent=="returning" && effects.top().CollectStage=="returning" && B.find(F.Stash,s).len()==0,"full-stash return removes exactly its case after persisted returning intent");financial(s,5,2,"carry return pays two once after broker expiry");
show(7);financial(S.capture().State,5,2,"repeated shown callback cannot pay twice");
reset(0);accept();show(8);s=S.capture().State;check(s.JobStatus=="active" && s.CollectStage=="awaiting_pickup" && s.EntryJob==0 && created==0 && inserted==0,"full stash leaves carry pickup uncompleted and unpaid");
F.Stash.resize(1);show(8);check(S.capture().State.CollectStage=="carried" && inserted==1,"one freed slot permits later presentation without duplicate acceptance");

// Faults before/after native mutation: positive readback may settle; unknown effects quarantine.
foreach(mode in ["insert_before","insert_after","insert_stash","insert_screen","create_stash","create_screen","create_day"]) {
    reset();accept();fault=mode;show(8);s=S.capture().State;
    check(O.Busy==0 && (mode=="insert_after" ? s.CollectStage=="carried" && !s.Blocked:s.Blocked && s.JobStatus=="blocked" && s.CollectIntent=="collecting"),"known versus unknown insertion result: "+mode);financial(s,3,1,"insertion fault cannot pay: "+mode);
    local count=inserted;fault="";S.load();N.tick();check(inserted==count,"load/tick cannot replay insertion: "+mode);
}
foreach(mode in ["create_owner","insert_owner"]) {
    reset();accept();local oldFlags=::World.Flags;fault=mode;show(8);
    check(::World.Flags!=oldFlags && S.capture().State.CaseToken=="c99-88" && S.capture().State.Job==0 && S.capture().State.Balance==0 && O.Busy==0,"late constructor/insertion callback cannot commit to replacement account: "+mode);
    if(mode=="create_owner")check(inserted==0,"old item is not inserted after constructor changes owner");
}
foreach(mode in ["remove_before","remove_after","remove_stash","remove_screen","remove_owner"]) {
    reset();accept();show(8);fault=mode;show(7);s=S.capture().State;check(O.Busy==0 && removed==1,"return attempts exact removal once: "+mode);
    if(mode=="remove_owner")check(s.Job==0 && s.Balance==0 && s.CaseToken=="c99-88","replacement company receives no old return payment");
    else {
        check(mode=="remove_after" ? s.JobStatus=="won" && !s.Blocked:s.Blocked && s.CollectIntent=="returning","known versus unknown return result: "+mode);
        financial(s,mode=="remove_after" ? 5:3,mode=="remove_after" ? 2:1,"no ambiguous return reward: "+mode);
        fault="";S.load();N.tick();check(removed==1,"load/tick cannot repeat case removal: "+mode);
    }
}

// A refused final financial write cannot be smuggled into quarantine.
reset();accept();show(8);local flags=::World.Flags,set=flags.set,refused=false;
flags.set=function(k,v){
    if(k==S.Key && !refused && S.decode(v).JobStatus=="won"){refused=true;throw "final save refused";}
    set.call(this,k,v);
};
show(7);s=S.capture().State;check(refused && s.Blocked && s.CollectIntent=="returning" && removed==1,"refused final write retains nonpaying return intent");financial(s,3,1,"quarantine uses last committed state, never tentative reward");

// Exact case matching: wrong tokens/jobs/plans/revisions and arbitrary duplicates never pay.
foreach(mark in ["account","job","plan","revision","type"]) {
    reset();accept();show(8);s=S.capture().State;local bad=bound();
    if(mark=="account")bad.getFlags().set("OE.Token","c99-77");if(mark=="job")bad.getFlags().set("OE.Job",s.Job+1);
    if(mark=="plan")bad.getFlags().set("OE.Plan","onward");if(mark=="revision")bad.getFlags().set("OE.Rev",2);if(mark=="type")bad.getFlags().set("OE.Job",s.Job.tostring());
    F.Stash.m.Items[0]=bad;show(7);s=S.capture().State;
    check(s.JobStatus=="failed" && removed==0 && F.Stash.getItems()[0]==bad,"wrong/orphaned/forged stamp is neither consumed nor paid: "+mark);financial(s,3,1,"wrong stamp gives no reward: "+mark);
}
reset();accept();show(8);F.Stash.add(bound());show(7);s=S.capture().State;
check(s.Blocked && removed==0 && B.find(F.Stash,s).len()==2,"duplicate exact stamps quarantine without choosing an arbitrary case");financial(s,3,1,"duplicates never pay");
reset();accept();show(8);original=B.find(F.Stash,S.capture().State)[0];F.Stash.add(bound());F.Stash.remove(original);s=S.capture().State;
check(s.Blocked && removed==0 && B.find(F.Stash,s).len()==1,"discarding one duplicated case does not authorize removal of the other");

// Actual native discard hook and direct quest-item loss; no search outside company stores.
reset();accept();show(8);original=B.find(F.Stash,S.capture().State)[0];F.Stash.remove(original);s=S.capture().State;
check(s.JobStatus=="failed" && !s.CleanupPending && removed==0 && s.RetiredJob==s.Job,"actual native stash removal positively closes lost case unpaid");financial(s,3,1,"discard pays nothing");
reset();accept();show(8);F.Stash.m.Items[0]=null;N.tick();check(S.capture().State.JobStatus=="failed" && removed==0,"direct native stash pruning is detected without relying solely on callbacks");
reset();accept();show(8);local getItems=F.Stash.getItems;F.Stash.getItems=function(){throw "stash read refused";};N.tick();s=S.capture().State;
check(s.Blocked && s.JobStatus=="blocked" && removed==0,"failed inventory read is unknown, never positive absence");F.Stash.getItems=getItems;

// Deadline, cancellation, wrong screen/town, hostility, stale owner and expired meeting.
foreach(stage in ["awaiting_pickup","carried"]) {
    reset();accept();if(stage=="carried")show(8);F.Day=23;N.tick();s=S.capture().State;
    check(s.JobStatus=="expired" && !s.CleanupPending && removed==(stage=="carried" ? 1:0),"deadline-first cleanup is finite and unpaid: "+stage);financial(s,3,1,"expiry gives no partial reward");
    show(8);show(7);financial(S.capture().State,3,1,"late callbacks cannot restore expired payment");
}
reset();accept();prepare(8);F.Day=23;visible=true;N.confirmTown(screen);check(S.capture().State.JobStatus=="expired" && created==0,"deadline crossed before shown callback never inserts a case");
reset();accept();prepare(8);N.confirmTown(screen);check(S.capture().State.EntryJob==0 && created==0,"unshown screen cancels preparation without reward");
reset();accept();show(7);check(S.capture().State.CollectStage=="awaiting_pickup" && created==0,"original town cannot stand in for pickup");
reset();accept();prepare(8);local foreign=clone screen;N.confirmTown(foreign);check(N.TownProof!=null && inserted==0,"foreign shown callback cannot consume owned proof");
towns[8].Allied=false;visible=true;N.confirmTown(screen);check(S.capture().State.JobStatus=="failed" && inserted==0,"hostile pickup fails before insertion");
reset();accept();prepare(8);O.Epoch++;S.load();visible=true;N.confirmTown(screen);check(S.capture().State.EntryJob==0 && inserted==0,"pre-load shown callback cannot use cleared entry proof");
reset();accept();prepare(8);screen.m.JSHandle="replacement-handle";visible=true;N.confirmTown(screen);
check(S.capture().State.EntryJob==0 && inserted==0 && S.capture().State.Balance==3,"a reconnected screen cannot settle the old handle's shown proof");
foreach(stage in ["awaiting_pickup","carried"]) {
    reset();accept();if(stage=="carried")show(8);towns[7].Alive=false;N.tick();s=S.capture().State;
    check(s.JobStatus=="failed" && !s.CleanupPending && removed==(stage=="carried" ? 1:0),"missing original return town fails carry at either stage without rewriting destination");
    financial(s,3,1,"missing original town pays no partial reward");
}
reset();accept();show(8);F.Stash.getItems=function(){throw "case flags cannot be checked";};currentTown=towns[7];
prepare(7);visible=true;N.confirmTown(screen);check(S.capture().State.Blocked && removed==0,"failed exact-case scan at return is quarantined before removal");
reset();accept();F.Stash.add(bound());show(8);check(S.capture().State.Blocked && inserted==0,"pre-existing duplicate pickup binding cannot create another case");
reset();accept();show(8);local savedCase=B.find(F.Stash,S.capture().State)[0];
savedCase.getFlags=function(){throw "native flag read refused";};N.tick();check(S.capture().State.Blocked && removed==0,"unknown native case flags do not count as proved loss");
reset();accept();show(8);local finalFlags=::World.Flags,finalSet=finalFlags.set,commitThrows=0;
finalFlags.set=function(k,v) {
    finalSet.call(this,k,v);
    if(k==S.Key && S.decode(v).JobStatus=="won"){commitThrows++;throw "commit succeeded before callback error";}
};
show(7);s=S.capture().State;check(s.JobStatus=="won" && !s.Blocked && commitThrows==1 && removed==1,"verified committed-then-throw financial write remains a known success");financial(s,5,2,"known committed payment is neither erased nor repeated");
reset();local maximum=S.capture();maximum.State.AnchorName="";maximum.State.CollectName="";
for(local i=0;i<50;i++){maximum.State.AnchorName+="Æ";maximum.State.CollectName+="é";}
check(B.begin(maximum.State,F.Day,"carry") && maximum.State.Notice.len()<=512,"maximum valid UTF-8 accepted names fit the unchanged saved notice cap");S.save(maximum,maximum.State);
local bad=clone maximum.State;bad.CollectOffer="bonded_wayfinder";rejects(function(){S.encode(bad);},"same-meeting forged broker collection brief refuses");
bad=clone maximum.State;bad.CaseRev=2;rejects(function(){S.encode(bad);},"unknown case definition revision refuses without migration");
bad=clone maximum.State;bad.CollectIntent="returning";rejects(function(){S.encode(bad);},"inconsistent intent/stage refuses before native effects");
foreach(mode in ["remove_before","remove_after"]) {
    reset();accept();show(8);fault=mode;O.Service.abandon(F.request());s=S.capture().State;
    check(removed==1 && O.Busy==0 && (mode=="remove_after" ? s.JobStatus=="abandoned" && !s.CleanupPending:s.Blocked && s.CleanupPending && s.CollectIntent=="cleanup" && s.CollectReason=="abandoned"),"cleanup retains reason/binding until exact absence: "+mode);financial(s,3,1,"abandon never pays");
    fault="";S.load();N.tick();check(removed==1,"unknown cleanup is not retried on reload");
}
reset();accept();show(8);original=B.find(F.Stash,S.capture().State)[0];check(O.Service.abandon(F.request()).OK && S.capture().State.JobStatus=="abandoned","ordinary abandonment closes known cleanup");
F.Day=31;local c=S.capture();C.open(c.State,31,7,"Feld",100,8,"Hohen");c.State.CollectTown=8;c.State.CollectName="Hohen";S.save(c,c.State);accept();F.Stash.add(original);
check(!B.matches(original,S.capture().State),"retired job case cannot qualify for a later commission");

// Both members of all four finite pools are reachable; quotes never redraw on reads.
reset();local found={};for(local visit=1;visit<=4;visit++) {
    if(visit>1){F.Day=13+(visit-1)*18;local c=S.capture();check(C.open(c.State,F.Day,7,"Feld",100,8,"Hohen"),"later eligible broker meeting");S.save(c,c.State);}
    local c=S.capture(),s=c.State;found[s.RecoveryVariant] <- true;found[s.DispatchVariant] <- true;local raw=c.Raw;
    O.Service.view();O.Service.view();check(S.capture().Raw==raw,"view cannot reroll saved work variants");
}
check(found.len()==8,"all eight ordinary work variants are reachable within four meetings");

// Threads advance once per meeting, capture actual outcome, never alter finance/jobs.
foreach(broker in [0,1])foreach(finalChoice in broker==0 ? ["exception","unresolved"]:["publish","carry"]) {
    reset();if(broker==1){F.Day=31;local c=S.capture();C.open(c.State,31,7,"Feld",100,8,"Hohen");S.save(c,c.State);}
    local initial=S.capture().State,raw=S.capture().Raw;
    for(local i=0;i<4;i++)B.thread(S.capture().State);check(S.capture().Raw==raw,"thread rendering consumes no stage");
    local req=F.request();req.Choice <- "hear";check(O.Service.acknowledge(req).OK,"explicit opening acknowledgement advances once");
    check(!O.Service.acknowledge(req).OK,"stale duplicate acknowledgement cannot advance another stage");
    req=F.request();req.Choice <- "continue";O.Service.acknowledge(req);check(S.capture().State[broker==0 ? "FactorStage":"WayStage"]=="claim","fresh same-meeting ACK cannot advance a second stage");
    for(local step=0;step<2;step++) {
        for(local i=0;i<2;i++){F.Day+=18;local c=S.capture();C.open(c.State,F.Day,7,"Feld",100,8,"Hohen");S.save(c,c.State);}
        local c=S.capture();c.State.LastOutcome="failed";C.advance(c.State);S.save(c,c.State);
        req=F.request();req.Choice <- step==0 ? "continue":finalChoice;check(O.Service.acknowledge(req).OK,"later meeting accepts its one concrete choice");
    }
    local end=S.capture().State,prefix=broker==0 ? "Factor":"Way";
    check(end[prefix+"Stage"]=="closed" && end[prefix+"Choice"]==finalChoice && end[prefix+"Fact"]=="failed","final branch retains exact choice and a captured job fact");
    check(end.Balance==initial.Balance && end.Earned==initial.Earned && end.Spent==initial.Spent && end.ReceiptCount==initial.ReceiptCount && end.JobTakenVisit==initial.JobTakenVisit && end.Job==initial.Job,"thread cannot grant money or consume work opportunity");
    raw=S.capture().Raw;S.load();check(B.thread(S.capture().State).Closed && S.capture().Raw==raw,"closed conversation persists without replay");
}

// New account identity is allocated once; never from seed, epoch or native object ID.
reset();local token=S.capture().State.CaseToken;O.Epoch++;S.load();check(S.capture().State.CaseToken==token,"epoch changes do not invalidate saved case token");
local draws=0;::Math <- {rand=function(a,b){draws++;return draws;}};
local first=N.accountToken(),second=N.accountToken();check(first!=second && C.token(first,true) && C.token(second,true) && draws==4,"fresh native initialization requests independent bounded identities");
foreach(bad in ["c1","c1-","c01-2","c1--2","c2147483648-2","c1-2x"])check(!C.token(bad,true),"malformed/overflow token refuses: "+bad);

// Load screen hiding is asynchronous: Store.load can make the account ready
// while native isInLoadingScreen still reports visible or animating. Execute
// the real load/update hook factories and native loading predicate, not a
// detached call to reconcile. Engine deserialize/update/UI edges are explicit.
dofile(REFERENCE+"/vanilla/scripts/states/world_state.nut");
::WorldUpdateWrappers <- clone ::world_state;
O.MH <- {hook=function(path,callback){if(path=="scripts/states/world_state")callback(::WorldUpdateWrappers);}};
local uiUpdates=0,nativeUpdates=0,nativeLoads=0;
O.UI <- {reset=function(){},update=function(){uiUpdates++;}};
O.warn <- function(e){throw e;};
dofile(ROOT+"/mod/old_exchange/hooks.nut");
foreach(mode in ["healthy","missing","duplicate","expired","unreadable"]) {
    reset();check(accept().OK,"load regression accepts a real controller carry: "+mode);show(8);
    local carried=S.capture(),item=B.find(F.Stash,carried.State)[0],slot=F.Stash.m.Items.find(item);
    if(mode=="healthy") {
        local stream=R.writer();item.onSerialize(stream);
        local loaded=::new(script);loaded.onDeserialize(R.reader(stream.Data));
        F.Stash.m.Items[slot]=loaded;
        check(loaded!=item && loaded.getInstanceID()!=item.getInstanceID() && B.matches(loaded,carried.State),"actual native case/tag serialization changes instance without changing saved identity");
    }
    if(mode=="missing")F.Stash.m.Items[slot]=null; // Explicit positive absence, no removal callback.
    if(mode=="duplicate")F.Stash.add(bound()); // Explicit duplicate engine-edge fixture.
    if(mode=="expired")F.Day=carried.State.JobDeadline;
    if(mode=="unreadable")F.Stash.getItems=function(){throw "native stash temporarily unreadable";};
    w.LoadingScreen <- {Visible=true,Animating=false,isVisible=function(){return this.Visible;},isAnimating=function(){return this.Animating;}};
    w.isInLoadingScreen=::world_state.isInLoadingScreen;
    local beforeLoad=::WorldUpdateWrappers.onBeforeDeserialize(function(input){return input;}).bindenv(w);
    local afterLoad=::WorldUpdateWrappers.onDeserialize(function(input){nativeLoads++;return input;}).bindenv(w);
    local update=::WorldUpdateWrappers.onUpdate(function(){nativeUpdates++;return "native-update";}).bindenv(w);
    local raw=carried.Raw,epoch=O.Epoch;
    check(beforeLoad("native-stream")=="native-stream" && !O.Ready && O.Epoch>epoch,"actual before-load hook invalidates account admission");
    check(afterLoad("native-stream")=="native-stream" && O.Ready && ::World.Flags.get(S.Key)==raw && w.isInLoadingScreen(),"actual after-load hook restores unchanged account before loading screen settles");
    local originalCapture=S.capture,captures=0,originalItems=F.Stash.getItems.bindenv(F.Stash),stashReads=0;
    S.capture=function(){captures++;return originalCapture.call(this);};
    F.Stash.getItems=function(){stashReads++;return originalItems();};
    check(update()=="native-update" && O.Ready && captures==0 && stashReads==0 && ::World.Flags.get(S.Key)==raw,"visible loading frame delegates native/UI without observing or quarantining an account: "+mode);
    w.LoadingScreen.Visible=false;w.LoadingScreen.Animating=true;
    check(update()=="native-update" && O.Ready && captures==0 && stashReads==0 && ::World.Flags.get(S.Key)==raw,"loading hide animation also leaves the complete account untouched: "+mode);
    w.LoadingScreen.Animating=false;
    check(update()=="native-update" && O.Ready && captures>0 && stashReads>0,"first settled actual hooked update resumes case observation: "+mode);
    S.capture=originalCapture;F.Stash.getItems=originalItems;
    local result=S.capture().State;
    if(mode=="healthy")check(S.capture().Raw==raw && result.JobStatus=="active" && !result.Blocked && B.find(F.Stash,result).len()==1,"settled valid carried save stays byte-identical and payable");
    else if(mode=="missing")check(result.JobStatus=="failed" && !result.Blocked && !result.CleanupPending,"settled positive absence still closes unpaid");
    else if(mode=="duplicate")check(result.JobStatus=="blocked" && result.Blocked && B.find(F.Stash,result).len()==2 && removed==0,"settled duplicate still quarantines without arbitrary removal");
    else if(mode=="expired")check(result.JobStatus=="expired" && !result.Blocked && removed==1 && B.find(F.Stash,result).len()==0,"deadline remains first after load and removes only its exact case unpaid");
    else check(result.JobStatus=="blocked" && result.Blocked && removed==0,"settled failed stash read still quarantines rather than inventing case loss");
    financial(result,3,1,"loading and resumed observation never mint Tallies: "+mode);
}
check(nativeLoads==5 && nativeUpdates==15 && uiUpdates==15,"loading admission leaves every native update/load and UI continuation delegated once");
print("BONDED080 PASS "+::Checks+" checks; actual native item/stash/tag methods with disclosed engine edges; no native gameplay claimed\n");
