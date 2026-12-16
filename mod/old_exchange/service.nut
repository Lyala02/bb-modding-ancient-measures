// The same purchase controller is exercised by offline and browser bridge tests.
::OldExchangeRuntime.Service <- {
    Port=null,
    function message(text){return {OK=false,Message=text};},
    function unavailable(c,index,message) {
        local O=::OldExchangeRuntime,p="O"+index+"_",s=c.State;
        if(O.Store.current(c) && s[p+"Kind"]=="cache" && s[p+"Status"]=="open") {
            s[p+"Status"]="unavailable";O.Core.advance(s);O.Store.save(c,s);
        }
        return this.message(message);
    },
    function request(r,c,index=false) {
        if(typeof r!="table")return false;
        foreach(k in ["Epoch","Visit","Revision"])if(!(k in r) || typeof r[k]!="integer")return false;
        return r.Epoch==c.Epoch && r.Visit==c.State.Visit && r.Revision==c.State.Revision
            && (!index || ("Index" in r && typeof r.Index=="integer" && r.Index>=0 && r.Index<3));
    },
    function admission(r,c,index=false) {
        return this.request(r,c,index) && ::OldExchangeRuntime.Core.active(c.State,this.Port.day())
            && this.Port.idle(true) && this.Port.near(c.State);
    },
    function viewRefit(c,s,day) {
        local O=::OldExchangeRuntime;
        if(s.O2_Kind=="refit" && s.O2_Status=="open" && O.Core.active(s,day) && this.Port.near(s))return O.Refit.view(c,this.Port);
        O.Refit.clear();return null;
    },
    function viewOffers(s,day,blocked,refit) {
        local O=::OldExchangeRuntime,offers=[];
        for(local i=0;i<3;i++) {
            local p="O"+i+"_",reason="",status=s[p+"Status"];
            if(status=="sold")reason="Purchased";
            else if(status=="unavailable")reason="This information is no longer available";
            else if(status!="open" || blocked)reason="This transaction requires review";
            else if(s.Revision>O.Core.Maximum-2)reason="This visit's transaction sequence is exhausted";
            else if(!O.Core.active(s,day))reason="This broker visit has ended";
            else if(!this.Port.near(s))reason="Meet the broker near "+s.AnchorName;
            else if(s[p+"Kind"]=="refit" && refit!=null && refit.Reason!="")reason=refit.Reason;
            else if((s[p+"Kind"]=="survey" || s[p+"Kind"]=="cache") && !this.Port.informationAdmission())reason="Finish the active contract before buying information";
            else if((s[p+"Kind"]=="survey" || s[p+"Kind"]=="cache") && !this.Port.validInformation(s,i))reason="This information is no longer available";
            else if(s.Balance<s[p+"Price"])reason="Insufficient Tallies";
            else if(s[p+"Kind"]=="item" && this.Port.slots()<s[p+"CountA"]+s[p+"CountB"])reason="Not enough free inventory slots";
            offers.push({Index=i,Kind=s[p+"Kind"],Name=s[p+"Name"],Text=s[p+"Text"],Icon=s[p+"Icon"],Price=s[p+"Price"],
                Status=status,Reason=reason,CanBuy=reason=="",Slots=s[p+"CountA"]+s[p+"CountB"],Details=s[p+"Details"]});
        }
        return offers;
    },
    function viewReports(s) {
        local reports=[];
        for(local i=0;i<s.ReportCount;i++)reports.push(::OldExchangeRuntime.Core.reportAt(s,i));
        return reports;
    },
    function viewReceipts(s) {
        local receipts=[];
        for(local i=0;i<s.ReceiptCount;i++)receipts.push({Day=s["R"+i+"_Day"],Amount=s["R"+i+"_Amount"],Incoming=s["R"+i+"_Incoming"],Reason=s["R"+i+"_Reason"]});
        return receipts;
    },
    function viewJobs(s,day,trade) {
        local O=::OldExchangeRuntime;
        local dispatchValid=s.DispatchTarget>0 && this.Port.dispatchValid(s.DispatchTarget),available=O.Core.jobAvailable(s,day) && trade && s.Revision<=O.Core.Maximum-2;
        local recovery=O.Core.jobQuote(s,"recovery"),dispatch=O.Core.jobQuote(s,"dispatch"),verification=O.Core.jobQuote(s,"verification");
        local jobs=[{Kind="recovery",Name=recovery.Name,Reward=2,Available=available,Terms=recovery.Terms},
            {Kind="dispatch",Name=dispatch.Name,Reward=1,Available=available && dispatchValid,
            Terms=dispatchValid ? dispatch.Terms:"There is no reachable town for this delivery. You cannot take this job."},
            {Kind="verification",Name=verification.Name,Reward=2,Available=available && s.VerificationTarget>0 && this.Port.verificationAvailable(s),Terms=verification.Terms}];
        if(s.CollectTown>0) {
            local bonded=O.Core.jobQuote(s,"collection");
            jobs.push({Kind="collection",Name=bonded.Name,Reward=2,Available=available && this.Port.dispatchValid(s.CollectTown),Terms=bonded.Terms,
                Plans=[{ID="onward",Reward=1,Name="Send it onward",Terms=O.Bonded.planTerms(s,"onward",day)},
                    {ID="carry",Reward=2,Name="Bring it back yourself",Terms=O.Bonded.planTerms(s,"carry",day)}]});
        }
        return {Jobs=jobs,Available=available};
    },
    function viewStock(s) {
        if(!("Stock" in ::OldExchangeRuntime))return null;
        return ::OldExchangeRuntime.Stock.view(s,this.Port);
    },
    function view() {
        local O=::OldExchangeRuntime;
        if(!O.Ready){O.Refit.clear();return {Available=false,Visible=false,Message="Old Exchange is unavailable for this campaign. See the log for details."};}
        local c=O.Store.capture(),s=c.State,day=this.Port.day(),blocked=O.Core.isBlocked(s);
        local refit=this.viewRefit(c,s,day),offers=this.viewOffers(s,day,blocked,refit);
        local near=this.Port.near(s),trade=s.Unlocked && s.Visit>0 && day<s.Expires && near,broker=O.Catalogue.broker(s);
        foreach(offer in offers)offer.CanInspect <- trade;
        local reports=this.viewReports(s),receipts=this.viewReceipts(s),built=this.viewJobs(s,day,trade);
        if(!O.Store.current(c))throw "Campaign changed while displaying the Exchange";
        local data={Available=true,Visible=s.Unlocked,Epoch=c.Epoch,Revision=s.Revision,Visit=s.Visit,
            Balance=s.Balance,Earned=s.Earned,Spent=s.Spent,Receipts=receipts,Reports=reports,Meeting=s.AnchorName,
            ActiveVisit=s.Unlocked && day<s.Expires,Trade=trade,Day=day,Expires=s.Expires,NextVisit=s.NextVisit,
            Broker=broker.Name,Portrait=broker.Portrait,Voice=broker.Voice,DaysLeft=s.Expires>day ? s.Expires-day:0,
            Notice=s.Notice,Offers=offers,Refit=refit,Near=near,Blocked=blocked,Jobs=built.Jobs,
            JobStatus=s.JobStatus,JobAvailable=built.Available,JobKind=s.JobKind,JobName=O.Core.jobName(s),JobResult=O.Core.jobResult(s),
            JobPlace=s.JobPlace=="" ? "near "+s.AnchorName:s.JobPlace,JobReward=s.JobKind=="collection" ? (s.CollectPlan=="onward" ? 1:2):s.JobKind=="dispatch" ? 1:2,JobDeadline=s.JobDeadline,
            JobTargetName=s.JobTargetName,JobReturnTown=s.JobTownName,JobProofDay=s.ProofDay,JobStage=s.JobKind=="verification" ? (s.ProofResult=="occupied" ? "return":"observe"):"",
            JobCleanupPending=s.CleanupPending,Thread="Bonded" in O ? O.Bonded.thread(s):null,
            JobTerms=s.JobKind=="collection" ? O.Bonded.instructions(s):"",CollectStage=s.CollectStage,CollectPlan=s.CollectPlan,CollectTownName=s.CollectName,
            JobDays=s.JobDeadline>day ? s.JobDeadline-day:0};
        local stock=this.viewStock(s);
        if(stock!=null){data.Goods <- stock.Goods;data.Orders <- stock.Orders;}
        if(!O.Store.current(c))throw "Campaign changed while displaying the Exchange";
        return data;
    },
    function writeAhead(c,s,mark) {
        mark();
        ::OldExchangeRuntime.Core.advance(s);
        ::OldExchangeRuntime.Store.save(c,s);
    },
    function guardBusy(work) {
        local O=::OldExchangeRuntime;
        O.Busy++;
        local result=null;
        try{result=work();}catch(e){O.Busy--;throw e;}
        O.Busy--;
        return result;
    },
    function settleBody(c,s,step) {
        local O=::OldExchangeRuntime,failure=null;
        local attempt=step.insert,held=step.current,verified=step.complete,pay=step.pay,quarantine=step.quarantine,again=null;
        if("again" in step)again=step.again;
        try{attempt();}catch(e){failure=e;}
        if(!held())return this.message("The loaded company changed. No new company was charged.");
        local complete=verified();
        if(again!=null && !again())return this.message("The loaded company changed. No new company was charged.");
        if(complete) {
            pay(failure);
            O.Core.advance(s);O.Store.save(c,s);
            return {OK=true,Message=s.Notice};
        }
        local halted=quarantine();
        if(halted!=null)return halted;
        O.Core.advance(s);O.Store.save(c,s);
        return this.message(s.Notice);
    },
    function purchase(r) {
        local O=::OldExchangeRuntime;
        if(typeof r=="table" && "Channel" in r && "Stock" in O)return O.Stock.purchase(r);
        if(!O.Ready || O.Busy>0)return this.message("The Exchange is not ready for a purchase.");
        local c=O.Store.capture(),s=c.State;
        if(!this.admission(r,c,true))return this.message("This offer has changed. Review the current visit.");
        local p="O"+r.Index+"_";
        if(s[p+"Status"]!="open" || s.Balance<s[p+"Price"])return this.message("This offer cannot be purchased.");
        // Both write-ahead admission and final settlement need a revision.
        // Refuse before any native item/reveal/spawn callback can run.
        if(s.Revision>O.Core.Maximum-2)return this.message("This visit's transaction sequence is exhausted.");
        if(s[p+"Kind"]=="refit")return this.purchaseRefit(r,c);
        local items=[],specs=[],delivery=null,isInformation=s[p+"Kind"]!="item",info=null,report=null;
        if(isInformation) {
            if(!this.Port.informationAdmission())return this.message("Finish the active contract before buying information. Nothing was charged.");
            if(!this.Port.validInformation(s,r.Index))return this.unavailable(c,r.Index,"This information is no longer available. Nothing was charged.");
            try{info=this.Port.reportInfo(s,r.Index);report=O.Core.makeReport(s,r.Index,info,this.Port.day());}
            catch(e){return this.unavailable(c,r.Index,"The report cannot be verified. Nothing was charged.");}
        } else {
            if(this.Port.slots()<s[p+"CountA"]+s[p+"CountB"])return this.message("Make room in the inventory before buying this parcel.");
            delivery=this.Port.delivery();
            foreach(suffix in ["A","B"])for(local n=0;n<s[p+"Count"+suffix];n++) {
                local variant=suffix=="A" ? s[p+"Variant"]:0,script=s[p+"Script"+suffix];
                items.push(this.Port.createItem(script,variant));specs.push({Script=script,Variant=variant});
                if(!O.Store.current(c) || !this.Port.sameDelivery(delivery))return this.message("The company changed before payment.");
            }
            if(this.Port.slots()<items.len())return this.message("The inventory changed. Nothing was charged.");
        }
        if(!O.Store.current(c) || !this.admission(r,c,true))return this.message("The visit changed before payment.");
        if(isInformation && !this.Port.informationAdmission())return this.message("Finish the active contract before buying information. Nothing was charged.");
        if(isInformation && !this.Port.validInformation(s,r.Index,info))return this.unavailable(c,r.Index,"The report changed before payment. Nothing was charged.");
        this.writeAhead(c,s,function(){s[p+"Status"]="pending";}.bindenv(this));
        local revealProof={Started=false};
        return this.guardBusy(function(){
            return this.settleBody(c,s,{
                insert=function(){
                    if(isInformation) {
                        if(!O.Store.current(c) || !this.Port.validInformation(s,r.Index,info))throw "Report evidence changed";
                        if("Entity" in info)revealProof.Entity <- info.Entity;
                        this.Port.reveal(s[p+"Target"],revealProof);
                    }
                    else foreach(item in items) {
                        if(!O.Store.current(c) || !this.Port.sameDelivery(delivery))throw "Delivery owner changed";
                        this.Port.insert(delivery,item);
                        if(!O.Store.current(c) || !this.Port.contains(delivery,item))throw "Item delivery was not accepted";
                    }
                }.bindenv(this),
                current=function(){return O.Store.current(c);}.bindenv(this),
                complete=function(){
                    local ok=isInformation ? this.Port.validInformation(s,r.Index,info,true) && this.Port.day()==report.Day:this.Port.sameDelivery(delivery);
                    if(!isInformation)foreach(i,item in items)if(!this.Port.contains(delivery,item)
                        || !this.Port.itemMatches(item,specs[i].Script,specs[i].Variant))ok=false;
                    return ok;
                }.bindenv(this),
                pay=function(failure){
                    if(isInformation)O.Core.recordReport(s,report);
                    O.Core.pay(s,s[p+"Price"],this.Port.day(),s[p+"Name"]);s[p+"Status"]="sold";
                    s.Notice=s[p+"Name"]+" purchased for "+s[p+"Price"]+" Tall"+(s[p+"Price"]==1 ? "y.":"ies.");
                    if(failure!=null)s.Notice+=" Delivery was confirmed after an interrupted native callback.";
                }.bindenv(this),
                quarantine=function(){
                    local clean=!isInformation && this.Port.sameDelivery(delivery);
                    if(clean)foreach(item in items) {
                        if(this.Port.contains(delivery,item))try{this.Port.remove(delivery,item);}catch(e){}
                        if(!O.Store.current(c))return this.message("The company changed during delivery recovery.");
                        if(this.Port.contains(delivery,item))clean=false;
                    }
                    // A later removal callback may reinsert an earlier parcel item.
                    if(!isInformation) {
                        if(!this.Port.sameDelivery(delivery))clean=false;
                        foreach(item in items)if(this.Port.contains(delivery,item))clean=false;
                    }
                    // Fog is itself an irreversible effect. An uncertain reveal is never retried.
                    if(isInformation && !this.Port.discovered(s[p+"Target"]) && !revealProof.Started)clean=true;
                    s[p+"Status"]=clean ? "open":"blocked";
                    if(!clean)s.Blocked=true;
                    s.Notice=clean ? "The purchase did not complete. No Tallies were charged.":"An incomplete delivery needs review. Further payments are disabled.";
                    return null;
                }.bindenv(this)
            });
        }.bindenv(this));
    },
    function purchaseRefit(r,c) {
        local O=::OldExchangeRuntime,R=O.Refit,s=c.State,p=null;
        if(s.Revision>O.Core.Maximum-2)return this.message("This visit's transaction sequence is exhausted.");
        try{p=R.plan(c,this.Port,r);}catch(e){return this.message("The selected armor or attachment changed. Review the current appointment and choose again.");}
        if(!this.admission(r,c,true) || !R.current(p))return this.message("The meeting or company changed before refitting.");
        s.O2_Status="pending";O.Core.advance(s);
        local run=function() {
            O.Store.save(c,s);
            local failure=null,complete=false,clean=false;
            try{R.apply(p);}catch(e){failure=e;}
            if(!R.current(p))return this.message("The company or account changed during refitting. No new company was charged.");
            try{complete=R.complete(p);}catch(e){failure=e;}
            if(complete) {
                local name=R.text(p.Upgrade.Fields.Name),donor=R.text(p.Donor.Fields.Name),recipient=R.text(p.Recipient.Fields.Name);
                O.Core.pay(s,s.O2_Price,p.Day,"Transfer: "+R.text(p.Upgrade.Fields.Name,40)+" from "+R.text(p.Donor.Fields.Name,50)+" to "+R.text(p.Recipient.Fields.Name,50));s.O2_Status="sold";
                s.Notice=name+" moved from "+donor+" to "+recipient+" for 1 Tally. Both armors remain yours.";
                if(failure!=null)s.Notice+=" Completed after an interrupted native callback.";
            } else {
                try{clean=R.restore(p);}catch(e){clean=false;}
                if(!R.current(p))return this.message("The company or account changed during recovery. No new company was charged.");
                s.O2_Status=clean ? "open":"blocked";if(!clean)s.Blocked=true;
                s.Notice=clean ? "Refitting did not complete. Both armors were restored; no Tallies were charged.":
                    "Refitting was interrupted and its outcome needs review. No Tallies were charged; further transactions are disabled.";
            }
            O.Core.advance(s);O.Store.save(c,s);return {OK=complete,Message=s.Notice};
        }.bindenv(this);
        local result=null;
        try{result=this.guardBusy(run);}catch(e){R.clear();throw e;}
        R.clear();return result;
    },
    function acceptJob(r) {
        local O=::OldExchangeRuntime;
        if(!O.Ready || O.Busy>0)return this.message("The broker is occupied.");
        local c=O.Store.capture(),s=c.State;
        if(!this.admission(r,c) || !O.Core.jobAvailable(s,this.Port.day()))return this.message("No new job is available in this visit.");
        if(s.Revision>O.Core.Maximum-2)return this.message("This visit's transaction sequence is exhausted.");
        local kind="Kind" in r ? r.Kind:"recovery";
        if(["recovery","dispatch","verification","collection"].find(kind)==null)return this.message("Unknown assignment.");
        if(kind=="collection") {
            local plan="Plan" in r ? r.Plan:"";
            if((plan!="onward" && plan!="carry") || s.CollectTown<1 || !this.Port.collectionPlan(s)
                || !O.Store.current(c) || !this.admission(r,c) || !O.Bonded.begin(s,this.Port.day(),plan))
                return this.message("This shipment job is no longer available. You did not accept it.");
            O.Store.save(c,s);return {OK=true,Message=s.Notice};
        }
        if(kind=="verification") {
            if(s.VerificationTarget<1)return this.message("There is no suitable known camp to scout during this visit.");
            return this.Port.acceptVerification(c,s);
        }
        if(kind=="dispatch") {
            if(!this.Port.dispatchPlan(s) || !O.Store.current(c) || !this.admission(r,c)
                || !O.Core.beginJob(s,this.Port.day(),kind) || !O.Core.bindDispatch(s))
                return this.message("The delivery town is no longer reachable. You did not accept the job.");
            O.Store.save(c,s);return {OK=true,Message=s.Notice};
        }
        local plan=this.Port.jobPlan(s);
        if(plan==null || !O.Store.current(c) || !this.admission(r,c)
            || !O.Core.beginJob(s,this.Port.day()))return this.message("The broker has no reachable assignment just now. Nothing was accepted.");
        s.JobX=plan.X;s.JobY=plan.Y;s.JobPlace="Place" in plan ? plan.Place:"near "+s.AnchorName;O.Store.save(c,s);
        local party=null;
        O.Busy++;
        local run=function() {
        try {
            party=this.Port.spawn(s,plan);
            if(!O.Store.current(c))return this.message("The company changed during assignment.");
            if(party==null)throw "No marked party was created";
            if(!O.Core.bindJob(s,party.ID,party.X,party.Y))throw "Invalid job binding";
            O.Store.save(c,s);return {OK=true,Message=s.Notice};
        } catch(e) {
            if(O.Store.current(c)) {
                // The owned marker lets world reconciliation remove an orphan safely.
                O.Core.closeJob(s,"failed");s.Notice=O.Core.jobName(s)+": the recovery assignment could not be completed. "+O.Core.jobResult(s)+(O.Core.jobResult(s).find("No Tallies were paid.")!=null ? "":" No Tallies were paid.");
                O.Store.save(c,s);
            }
            return this.message("The assignment could not be completed.");
        }
        }.bindenv(this);
        local result=null;
        try{result=run();}catch(e){O.Busy--;throw e;}
        O.Busy--;return result;
    },
    function acknowledge(r) {
        local O=::OldExchangeRuntime;
        if(!("Bonded" in O) || !O.Ready || O.Busy>0)return this.message("The broker is occupied.");
        local c=O.Store.capture(),s=c.State,choice="Choice" in r ? r.Choice:"";
        if(!this.admission(r,c) || !O.Bonded.acknowledge(s,this.Port.day(),choice))return this.message("That part of the conversation is not available.");
        O.Store.save(c,s);return {OK=true,Message="You have finished this part of the conversation for this visit."};
    },
    function abandon(r) {
        local O=::OldExchangeRuntime;
        if(!O.Ready || O.Busy>0)return this.message("The broker is occupied.");
        local c=O.Store.capture(),s=c.State;
        if(!this.admission(r,c) || s.JobStatus!="active")return this.message("No active job can be abandoned here.");
        if(s.JobKind=="collection"){local closed=O.Bonded.finishCleanup(c,s,this.Port,"abandoned");return {OK=closed && s.JobStatus=="abandoned",Message=s.Notice};}
        O.Core.closeJob(s,"abandoned");O.Store.save(c,s);
        if(s.JobKind=="verification")O.FieldReport.cleanup(c,s);
        return {OK=true,Message=s.Notice};
    }
};
