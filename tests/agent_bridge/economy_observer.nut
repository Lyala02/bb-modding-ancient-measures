// Read-only developer export, outside the normal ZIP. Never opens a meeting,
// creates stock, changes time, supplies currency or certifies natural provenance.
local runtime=::OldExchangeRuntime,expectedVersion=runtime.Version,expectedSchema=runtime.Core.defaults().Schema;
if(expectedSchema!=8)throw "Economy observer supports schema8 only";
::AgentBridge.register("audit.economy_snapshot",function(args){
    if(typeof args!="table" || args.len()!=0)throw "Economy snapshot takes no arguments";
    local O=::OldExchangeRuntime;
    if(O!=runtime || O.Version!=expectedVersion || !O.Ready || O.Busy!=0)throw "Expected the same settled Old Exchange runtime";
    local world=::World,worldState=world.State;
    local c=O.Store.capture(),s=c.State,day=::World.getTime().Days;
    if(s.Schema!=expectedSchema)throw "Unexpected Old Exchange save schema";
    if(::World!=world || world.State!=worldState || worldState==null || worldState.getCombatStartTime()!=0)throw "Observe the same world outside combat";
    local offers=[],receipts=[];
    if(s.Visit>0){
        for(local i=0;i<3;i++){local p="O"+i+"_";offers.push({key="service:"+i,channel="service",kind=s[p+"Kind"],price=s[p+"Price"],status=s[p+"Status"]});}
        for(local i=0;i<6;i++){local q=O.Stock.quote(s["Goods"+i]);if(q!=null)offers.push({key=q.ID,channel="goods",kind=q.Category,price=q.Price,status=q.Status});}
    }
    for(local i=0;i<s.ReceiptCount;i++){local p="R"+i+"_";receipts.push({amount=s[p+"Amount"],incoming=s[p+"Incoming"],day=s[p+"Day"]});}
    if(!O.Ready || !O.Store.current(c) || c.Flags.get(O.Store.Key)!=c.Raw || !O.Store.current(c)
        || !O.Ready || O.Busy!=0 || ::OldExchangeRuntime!=runtime || O.Version!=expectedVersion || s.Schema!=expectedSchema
        || ::World!=world || world.State!=worldState)throw "Economy snapshot changed campaign/account";
    return {schema=1,version=O.Version,save_schema=s.Schema,day=day,revision=s.Revision,intro_paid=s.IntroPaid,
        visit=s.Visit,opened=s.Opened,expires=s.Expires,next_visit=s.NextVisit,broker_due=s.BrokerDue,
        balance=s.Balance,earned=s.Earned,spent=s.Spent,broker=s.Visit==0 ? "none":s.Broker==0 ? "factor":"wayfinder",
        job={id=s.Job,kind=s.JobKind,status=s.JobStatus,taken_visit=s.JobTakenVisit,deadline=s.JobDeadline,
            target=s.JobTarget,proof_day=s.ProofDay,proof_result=s.ProofResult,cleanup_pending=s.CleanupPending,
            collection=s.JobKind=="collection" ? {plan=s.CollectPlan,stage=s.CollectStage,pickup=s.CollectTown,return_town=s.JobTown,intent=s.CollectIntent,reason=s.CollectReason}
                :{plan="",stage="",pickup=0,return_town=0,intent="",reason=""}},
        offers=offers,receipts=receipts};
});
