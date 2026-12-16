// Production access projection; synchronous owner replacements are deliberate
// service-getter stand-ins, not a claim of ordinary native campaign switching.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];dofile(ROOT+"/tests/fixture.nut");
dofile(ROOT+"/mod/old_exchange/stock.nut");
::Checks <- 0;function check(v,n){if(!v)throw "RELEASE POLISH0109 FAIL: "+n;::Checks++;}
local O=::OldExchangeRuntime,F=::Fixture,S=O.Store,stock=O.Stock,core=O.Core,service=O.Service,world=::World;
local day=F.day,near=F.near,idle=F.idle;
function restore(){
    ::OldExchangeRuntime=O;::World=world;O.Store=S;O.Stock=stock;O.Core=core;O.Service=service;service.Port=F;
    F.day=day;F.near=near;F.idle=idle;O.State=null;
}
local access=stock.getAccessState.bindenv(stock);
restore();F.reset();local initial=S.capture(),ready=access();
check(ready.OK && ready.Code=="ready" && ready.Unlocked && ready.ValidMeeting && ready.NextOpportunity==initial.State.NextVisit,"stable meeting retains public shape");
ready.Unlocked=false;check(access().Unlocked && S.capture().Raw==initial.Raw,"projection detached and read-only");
F.Near=false;check(access().Code=="ready" && !access().ValidMeeting,"stable remote campaign remains ready");
F.Near=true;F.Idle=false;check(!access().ValidMeeting,"stable busy meeting unavailable");
O.Ready=false;local absent=access();check(absent.OK && absent.Code=="no_campaign" && !absent.Unlocked && !absent.ValidMeeting && absent.NextOpportunity==null,"absent campaign is conservative");
foreach(site in ["day","near","idle"])foreach(axis in ["epoch","flags","ready","native","runtime","world","store","service","port","stock","core","refresh"])foreach(throws in [false,true]) {
    restore();F.reset();O.State={};
    local old=S.capture(),oldFlags=::World.Flags,replacementFlags=F.flags(),replacementRaw=null,calls=0,sequence="";
    F.day=function(){sequence+="day";return F.Day;};
    F.near=function(s){sequence+="near";return true;};
    F.idle=function(own=false){sequence+="idle";return true;};
    // A replacement payload sentinel proves that refusal never commits either account.
    replacementFlags.set(S.Key,old.Raw);replacementRaw=old.Raw;
    F[site]=function(s=null){
        calls++;sequence+=site;
        switch(axis) {
            case "epoch":O.Epoch++;break;
            case "flags":world.Flags=replacementFlags;break;
            case "ready":O.Ready=false;break;
            case "native":O.State={};break;
            case "runtime": ::OldExchangeRuntime=clone O;break;
            case "world": ::World=clone world;break;
            case "store":O.Store=clone S;break;
            case "service":O.Service=clone service;break;
            case "port":service.Port=clone F;break;
            case "stock":O.Stock=clone stock;break;
            case "core":O.Core=clone core;break;
            case "refresh":
                // Complete fresh account, rather than only an invalid/unready shell.
                F.reset();replacementFlags=world.Flags;replacementRaw=replacementFlags.get(S.Key);break;
        }
        if(throws)throw "getter threw after owner replacement";
        return site=="day" ? F.Day:true;
    };
    local result=access(),label=site+"/"+axis+"/"+throws;
    check(result.OK && result.Code=="no_campaign" && !result.Unlocked && !result.ValidMeeting && result.NextOpportunity==null,"stale read refuses "+label);
    check(oldFlags.get(S.Key)==old.Raw && replacementFlags.get(S.Key)==replacementRaw && F.Inserted==0 && F.NextItem==0,"neither account nor inventory constructed/mutated "+label);
    check(calls==1 && sequence==(site=="day" ? "day":site=="near" ? "daynear":"daynearidle"),"no later getter continues after invalidation "+label);
}
foreach(site in ["day","near","idle"]) {
    restore();F.reset();local before=S.capture(),failed=false;
    F[site]=function(s=null){throw "same-owner getter failure";};
    try{access();}catch(e){failed=e=="same-owner getter failure";}
    check(failed && S.capture().Raw==before.Raw,"same-owner failure still propagates without writes: "+site);
}
restore();F.reset();
// All authored Factor fact variants offer support, and both closures remain unpaid.
local meeting=S.capture();foreach(next in [31,49]){F.Day=next;O.Core.open(meeting.State,next,7,"Feld",100,8,"Hohen");}S.save(meeting,meeting.State);
foreach(fact in ["won","failed","none"]) {
    local state=S.capture().State;state.FactorStage="example";state.FactorFact=fact;state.FactorMeet=1;
    local thread=O.Bonded.thread(state);
    check(thread.Options[0].ID=="exception" && thread.Options[0].Label=="Back their claim","truthful support choice "+fact);
    foreach(choice in ["exception","unresolved"]) {
        local raw=S.encode(state),before=clone state;
        check(O.Bonded.acknowledge(state,F.Day,choice),"existing terminal choice admitted "+fact+"/"+choice);
        local end=O.Bonded.thread(state);
        check(end.Closed && state.FactorChoice==choice && state.Balance==before.Balance && state.Earned==before.Earned
            && state.Spent==before.Spent && state.ReceiptCount==before.ReceiptCount && state.Job==before.Job && state.JobTakenVisit==before.JobTakenVisit,"closed choice preserves money/job "+fact+"/"+choice);
        check(end.Prompt.find("Your company receives")==null && end.Prompt.find("There is no reward")==null,"narrative closure contains no player payment metadata "+fact+"/"+choice);
        if(choice=="exception")check(end.Prompt.find("Not yet. I am asking for them")!=null,"no NPC payment asserted "+fact);
        state=S.decode(raw);
    }
}
print("RELEASE POLISH0109 PASS "+::Checks+" checks; production read/story methods, explicit reentrant service fixtures; no native gameplay\n");
