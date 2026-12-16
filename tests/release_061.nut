// Production controller/store with real scalar flag serialization; no game.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;
function check(value,label){if(!value)throw "RELEASE061 FAIL: "+label;::Checks++;}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store,originalSpawn=F.spawn;
function meeting(visit,wallet=3) {
    local O=::OldExchangeRuntime,F=::Fixture;F.reset(0);
    if(visit==2){local c=O.Store.capture();F.Day=31;O.Core.open(c.State,31,7,"Feld",100,8,"Hohen");O.Store.save(c,c.State);}
    if(wallet==0){local c=O.Store.capture();O.Core.pay(c.State,3);O.Store.save(c,c.State);}
}
function unrelatedUnchanged(before,after,bound=false) {
    local changed=["Revision","Job","JobTakenVisit","JobDeadline","JobStatus","JobX","JobY","JobTier",
        "JobKind","JobTown","JobTownName","JobPlace","JobVariant","RetiredJob","Notice","LastOutcome"];
    if(bound)changed.push("JobParty");
    foreach(key,value in before)if(changed.find(key)==null && after[key]!=value)return false;
    return true;
}
foreach(visit in [1,2])foreach(wallet in [0,3])foreach(failure in ["throw","null","invalid_binding"]) {
    meeting(visit,wallet);local before=S.capture().State,id=before.RecoveryVariant,definition=C.jobDefinition(id),request=F.request();
    request.Kind <- "recovery";
    switch(failure) {
        case "throw":F.spawn=function(s,plan){this.SpawnCount++;throw "fixture spawn failure";};break;
        case "null":F.spawn=function(s,plan){this.SpawnCount++;return null;};break;
        case "invalid_binding":F.spawn=function(s,plan){this.SpawnCount++;return {ID=0,X=11,Y=12};};break;
    }
    local result=null;
    try{result=O.Service.acceptJob(request);}catch(error){F.spawn=originalSpawn;throw error;}
    F.spawn=originalSpawn;
    local state=S.capture().State,failedRaw=S.capture().Raw;
    check(!result.OK && F.SpawnCount==1 && O.Busy==0,"one failed placement releases the operation guard");
    check(state.JobStatus=="failed" && state.JobVariant==id && state.JobTakenVisit==state.Visit && state.RetiredJob==state.Job && state.LastOutcome=="failed",
        "failed placement closes the actual accepted brief and opportunity");
    check(state.Notice.find(definition.Name)!=null && state.Notice.find(definition.Lost)!=null,"notice preserves accepted variant and unpaid outcome");
    check(state.Notice.find("recovery assignment could not be completed")!=null && state.Notice.find("No Tallies were paid.")!=null
        && state.Notice.find("courier assignment")==null,"notice names failed recovery and states no payment");
    check(state.Notice.find("offer work")==null,"failed placement promises no new work before orphan cleanup is known");
    check(state.Balance==wallet && state.Earned==before.Earned && state.Spent==before.Spent && state.ReceiptCount==before.ReceiptCount,
        "no reward charge or financial receipt on placement failure");
    check(unrelatedUnchanged(before,state),"all unrelated wallet receipt stock quote and report fields stay exact");
    local view=O.Service.view();
    check(view.JobName==definition.Name && view.JobResult==definition.Lost && view.Notice==state.Notice && !view.JobAvailable,
        "banner and account agree on the failed accepted recovery");
    check(!O.Service.acceptJob(request).OK && S.capture().Raw==failedRaw && F.SpawnCount==1,"stale acceptance cannot spawn or rewrite the outcome");
    check(!O.Service.acceptJob(F.request()).OK && S.capture().Raw==failedRaw && F.SpawnCount==1,"new callback cannot reuse this consumed opportunity");
    local late=clone state;
    check(!C.evidence(late,late.Job,901,F.Day,true,true) && !C.settle(late) && S.encode(late)==failedRaw,"late victory cannot pay a placement that already failed");
    O.Epoch++;S.load();
    check(S.capture().Raw==failedRaw && O.Service.view().JobName==definition.Name && O.Service.view().JobResult==definition.Lost,
        "same-build reload keeps the exact unpaid banner and account");
    local c=S.capture();F.Day=c.State.NextVisit;
    check(C.open(c.State,F.Day,7,"Feld",100,8,"Hohen"),"a later meeting can offer recovery work");S.save(c,c.State);
    view=O.Service.view();
    check(view.JobName==definition.Name && view.JobResult==definition.Lost && view.JobAvailable && view.Balance==wallet,
        "later broker preserves the earlier unpaid attribution without a reward");
}
// Native placement can succeed before the durable binding fails. A write that
// commits and then throws is the positive control for exact native readback.
foreach(visit in [1,2])foreach(wallet in [0,3])foreach(afterWrite in [false,true]) {
    meeting(visit,wallet);local before=S.capture().State,flags=::World.Flags,write=flags.set,faults=0;
    flags.set=function(key,value) {
        if(key!=S.Key || faults>0 || S.decode(value).JobStatus!="active"){write.call(this,key,value);return;}
        faults++;if(afterWrite)write.call(this,key,value);throw "fixture binding commit interruption";
    };
    local result=null,error=null;try{result=O.Service.acceptJob(F.request());}catch(e){error=e;}flags.set=write;
    if(error!=null)throw error;
    local state=S.capture().State,raw=S.capture().Raw,definition=C.jobDefinition(before.RecoveryVariant);
    check(faults==1 && F.SpawnCount==1 && O.Busy==0 && state.JobParty==900+state.Job,"actual valid placement precedes one binding write fault");
    check(state.Balance==wallet && state.Earned==before.Earned && state.Spent==before.Spent && state.ReceiptCount==before.ReceiptCount,
        "binding interruption never grants a reward or changes a financial receipt");
    check(unrelatedUnchanged(before,state,true),"binding interruption preserves unrelated account data");
    if(afterWrite) {
        check(result.OK && state.JobStatus=="active" && state.RetiredJob<state.Job,"readback confirms write-then-throw binding and keeps it active");
        check(state.Notice.find("Reward: 2 Tallies.")!=null && C.jobResult(state)=="","confirmed binding never claims failure or payment");
    } else {
        check(!result.OK && state.JobStatus=="failed" && state.RetiredJob==state.Job,"rejected binding closes the created escort unpaid");
        check(state.Notice.find(definition.Name)!=null && state.Notice.find(definition.Lost)!=null
            && state.Notice.find("recovery assignment could not be completed")!=null && state.Notice.find("failed to form")==null
            && state.Notice.find("No Tallies were paid.")!=null,"catch-wide notice is accurate after a valid escort already formed");
        local late=clone state;
        check(!C.evidence(late,state.Job,state.JobParty,F.Day,true,true) && !C.settle(late) && S.encode(late)==raw,
            "late success cannot reward a retired binding failure");
    }
    O.Epoch++;S.load();
    check(S.capture().Raw==raw && O.Service.view().JobName==definition.Name,"exact accepted binding outcome survives reload");
    check(!O.Service.acceptJob(F.request()).OK && S.capture().Raw==raw && F.SpawnCount==1,"reloaded opportunity cannot place or pay twice");
}
// A foreign callback must not apply this old recovery notice to a new account.
foreach(visit in [1,2]) {
    meeting(visit);local foreignRaw=null;
    F.spawn=function(s,plan){
        this.SpawnCount++;local O=::OldExchangeRuntime;
        O.Epoch++;::World.Flags=this.flags();O.Ready=false;O.Store.initialize("different disposable world","c3-7");
        ::ForeignRaw061 <- O.Store.capture().Raw;throw "fixture changed company";
    };
    local result=null;try{result=O.Service.acceptJob(F.request());}catch(error){F.spawn=originalSpawn;throw error;}
    F.spawn=originalSpawn;local state=S.capture().State;
    check(!result.OK && O.Busy==0 && S.capture().Raw==::ForeignRaw061,"changed campaign keeps its exact fresh account");
    check(state.Balance==0 && state.Earned==0 && state.Spent==0 && state.ReceiptCount==0 && state.Job==0 && state.Notice=="",
        "failed old spawn cannot leak a job notice or payment into another campaign");
}
print("RELEASE061 PASS "+::Checks+" checks; both failed recovery variants, unpaid atomicity, callbacks and saved attribution\n");
