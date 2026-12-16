// Production saved quotes/controllers, real scalar flag serialization; no game process.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;
function check(value,label){if(!value)throw "RELEASE06 FAIL: "+label;::Checks++;}
function rejects(fn,label){local caught=false;try{fn();}catch(e){caught=true;}check(caught,label);}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store;
function meeting(visit) {
    local O=::OldExchangeRuntime,F=::Fixture;F.reset(0);
    for(local i=2;i<=visit;i++){local c=O.Store.capture();F.Day=c.State.NextVisit;O.Core.open(c.State,F.Day,7,"Feld",100,8,"Hohen");O.Store.save(c,c.State);}
}
local admitted={};
foreach(visit in [1,2,3,4])foreach(kind in ["recovery","dispatch"]) {
    meeting(visit);local c=S.capture(),s=c.State;
    local id=kind=="dispatch" ? s.DispatchVariant:s.RecoveryVariant;
    admitted[id] <- true;local quote=C.jobQuote(s,kind),raw=c.Raw;
    check(quote.Kind==kind && quote.Brief.len()>=40 && quote.Brief.len()<400,"bounded quote retains its distinct story");
    check(quote.Terms.find(kind=="dispatch" ? "Hohen":"marked escort")!=null,"quote names saved target/context");
    check(quote.Terms.find(kind=="dispatch" ? "Reward: 1 Tally":"Reward: 2 Tallies")!=null,"quote has exact unchanged reward");
    for(local n=0;n<3;n++)check(O.Service.view().Jobs[kind=="dispatch" ? 1:0].Terms==quote.Terms,"refresh cannot reroll brief");
    check(S.capture().Raw==raw,"rendering is read-only");
    local stale=F.request();O.Epoch++;S.load();
    check(C.jobQuote(S.capture().State,kind).Terms==quote.Terms,"same-build reload preserves quote");
    stale.Kind <- kind;check(!O.Service.acceptJob(stale).OK,"pre-load callback cannot accept restored quote");
    c=S.capture();C.pay(c.State,3);S.save(c,c.State);
    local r=F.request();r.Kind <- kind;r.Variant <- "forged";
    check(O.Service.acceptJob(r).OK,"zero-wallet full-stash job uses saved quote");
    s=S.capture().State;check(s.JobVariant==id && s.JobDeadline==F.Day+7,"accepted ID and deadline are saved");
    local activeRaw=S.capture().Raw,job=s.Job,party=s.JobParty,day=F.Day+1;
    check(!O.Service.acceptJob(r).OK,"duplicate callback cannot create a second job");
    O.Epoch++;S.load();s=S.capture().State;
    check(s.JobVariant==id && C.jobName(s)==quote.Name && s.JobStatus=="active","accepted quote survives reload");
    if(kind=="dispatch") {
        check(!C.prepareEntry(s,job,7,day) && !C.settleDispatch(s,job,8,day),"dispatch needs real destination entry proof");
        check(!C.prepareEntry(s,job,8,s.JobDeadline),"dispatch exact deadline refused");
        check(C.prepareEntry(s,job,8,day) && C.settleDispatch(s,job,8,day),"saved dispatch settles from correct entry");
        check(!C.settleDispatch(s,job,8,day) && s.Balance==1,"dispatch reward exactly once");
    } else {
        check(!C.evidence(s,job,party+1,day,true,true),"unrelated target cannot fulfill brief");
        check(!C.evidence(s,job,party,s.JobDeadline,true,true),"recovery exact deadline refused");
        check(C.evidence(s,job,party,day,true,false) && !C.settle(s),"unresolved or escaped targets cannot pay");
        check(C.evidence(s,job,party,day,true,true) && C.settle(s),"saved recovery settles from verified target");
        check(!C.settle(s) && s.Balance==2,"recovery reward exactly once");
    }
    c=S.capture();S.save(c,s);
    check(s.Notice.find(C.jobDefinition(id).Won)!=null && s.R0_Reason.find(quote.Name)!=null,"outcome and receipt match accepted brief");
    local wonResult=O.Service.view().JobResult;
    check(wonResult==C.jobDefinition(id).Won,"account exposes earned result");
    c=S.capture();F.Day=c.State.NextVisit;C.open(c.State,F.Day,7,"Feld",100,8,"Hohen");S.save(c,c.State);
    check(S.capture().State.JobVariant==id && O.Service.view().JobName==quote.Name && O.Service.view().JobResult==wonResult,"later broker preserves original job attribution");
    O.Epoch++;::World.Flags.set(S.Key,activeRaw);S.load();s=S.capture().State;
    check(s.JobStatus=="active" && s.JobVariant==id && s.Balance==0 && C.jobResult(s)=="","rollback removes future outcome and reward");
    foreach(status in ["abandoned","failed","expired"]) {
        local closed=clone s;check(C.closeJob(closed,status),"variant can close without payment");
        local row=C.jobDefinition(id),key=status=="failed" ? "Failed":status=="expired" ? "Expired":"Abandoned";
        check(closed.Balance==0 && C.jobResult(closed)==(key in row ? row[key]:row.Lost),"closure keeps the unpaid result for "+status);
        check(!C.settle(closed) && !C.settleDispatch(closed,job,8,day),"closed assignment ignores late success callbacks");
        check(S.decode(S.encode(closed)).JobVariant==id,"closed outcome survives save");
    }
    local wrong=clone s;wrong.JobVariant=C.variantPool(1-s.Broker,kind)[0];
    rejects(function(){S.encode(wrong);},"same-mechanic wrong-broker accepted ID refused");
    wrong=clone s;wrong.JobVariant="unknown";rejects(function(){S.encode(wrong);},"unknown saved variant refused");
    wrong=clone s;wrong.JobTakenVisit=0;rejects(function(){S.encode(wrong);},"accepted ID needs real visit");
}
check(admitted.len()==8,"all eight substantive variants across two mechanics");
meeting(1);local s=S.capture().State,wrong=clone s;wrong.RecoveryVariant="broken_route";
rejects(function(){S.encode(wrong);},"meeting cannot quote another broker's recovery");
wrong=clone s;wrong.DispatchVariant="closed_crossing";rejects(function(){S.encode(wrong);},"meeting cannot quote another broker's dispatch");
rejects(function(){S.decode("OE5:"+S.encode(s).slice(4));},"legacy envelope refused without migration");
check(C.defaults().Schema==8 && S.encode(C.defaults()).slice(0,4)=="OE8:","new-save schema is explicit");
// UI view before the first meeting must remain a safe empty account.
O.Epoch++;::World.Flags=F.flags();O.Ready=false;S.initialize("uncontacted","c3-7");
check(!O.Service.view().Visible && O.Service.view().JobName=="No assignment","uncontacted company has no fabricated job");
print("RELEASE06 PASS "+::Checks+" checks; eight context quotes, exact outcomes, save/load/rollback and refusal\n");
