// Bonded Returns. One sealed case, two fixed plans, no second job system.
::OldExchangeRuntime.Bonded <- {
    Revision=1,
    function quote(s,anchor) {
        if(s.JobKind=="collection" && ["active","spawning","blocked"].find(s.JobStatus)!=null)return;
        local N=::OldExchangeRuntime.Native,chosen=null;
        try {chosen=N.selectCollection(anchor);}catch(e){chosen=null;}
        s.CollectTown=chosen==null ? 0:chosen.ID;s.CollectName=chosen==null ? "":chosen.Name;
    },
    function begin(s,day,plan) {
        local C=::OldExchangeRuntime.Core;
        if(!C.integer(day,1) || day>C.Maximum-10 || !C.jobAvailable(s,day) || (plan!="onward" && plan!="carry") || s.CollectTown<1 || s.CollectTown==s.Anchor || s.CollectOffer=="")return false;
        s.Job=C.next(s.Job);s.JobTakenVisit=s.Visit;s.JobDeadline=day+10;s.JobKind="collection";s.JobVariant=s.CollectOffer;
        s.JobTown=s.Anchor;s.JobTownName=s.AnchorName;s.JobPlace=s.CollectName;s.CollectPlan=plan;s.CollectStage="awaiting_pickup";
        s.CollectIntent="";s.CollectReason="";s.JobParty=0;s.JobStatus="active";s.CleanupPending=false;
        s.JobTarget=0;s.JobTargetName="";s.JobTargetType="";s.ProofDay=0;s.ProofResult="";
        C.clearEntry(s);s.BattleJob=0;s.BattleParty=0;s.BattleDay=0;s.BattleWon=false;s.BattleResolved=false;
        s.Notice=this.instructions(s);
        C.advance(s);return true;
    },
    PlanText={
        Head="\n\nTerms:\nJob offered in: ",
        AfterTown=". ",
        OnwardEnter="Enter ",
        OnwardRest=". The contact sends the shipment onward and pays you 1 Tally automatically. You carry no case and need no free inventory slot.",
        CarryEnter="Enter ",
        CarryMid=" with one free inventory slot. You receive a sealed case automatically. Bring that same case back to ",
        CarryRest=": 2 Tallies, paid automatically when you enter the town. You are paid on return, not at pickup.",
        DeadlineLead=" Finish before day ",
        DeadlineTail=" (ten days from acceptance).",
        DeadlineOpen=" You have ten days from acceptance. Finish before the deadline day.",
        Tail=" The town contacts remain after the broker leaves. Payment is in Tallies, not crowns.",
        InstructOnwardEnter="Enter ",
        InstructOnwardRest=". The contact sends the shipment onward and pays you 1 Tally automatically. No free inventory slot is needed.",
        InstructCarried="Return the sealed case to ",
        InstructCarriedRest=". Enter the town to hand it over and receive 2 Tallies automatically.",
        InstructCarry="Collect the sealed case in ",
        InstructCarryMid=" with one free inventory slot. Bring it back to ",
        InstructCarryRest=": 2 Tallies, paid automatically when you enter the town. You are paid on return, not at pickup.",
        InstructTail=" Finish before day ",
        InstructEnd=". The town contacts remain after the broker leaves."
    },
    function planTerms(s,plan,day=null) {
        local row=::OldExchangeRuntime.Core.jobDefinition(s.CollectOffer),T=this.PlanText;
        return row.Brief+T.Head+s.AnchorName+T.AfterTown+(plan=="onward"
            ? T.OnwardEnter+s.CollectName+T.OnwardRest
            : T.CarryEnter+s.CollectName+T.CarryMid+s.AnchorName+T.CarryRest)
            +(day!=null ? T.DeadlineLead+(day+10)+T.DeadlineTail
                : T.DeadlineOpen)
            +T.Tail;
    },
    function instructions(s) {
        local T=this.PlanText;
        local terms=s.CollectPlan=="onward" ? T.InstructOnwardEnter+s.CollectName+T.InstructOnwardRest
            :s.CollectStage=="carried" ? T.InstructCarried+s.JobTownName+T.InstructCarriedRest
            :T.InstructCarry+s.CollectName+T.InstructCarryMid+s.JobTownName+T.InstructCarryRest;
        return terms+T.InstructTail+s.JobDeadline+T.InstructEnd;
    },
    function prepare(s,town,day) {
        local C=::OldExchangeRuntime.Core;
        if(s.Blocked || s.JobKind!="collection" || s.JobStatus!="active" || s.Job<=s.RetiredJob || !C.integer(day,1) || day>=s.JobDeadline || s.CollectIntent!="")return false;
        if(s.Revision>C.Maximum-(s.CollectPlan=="carry" ? 3:2))return false;
        local pickup=town==s.CollectTown && s.CollectStage=="awaiting_pickup";
        local back=town==s.JobTown && s.CollectPlan=="carry" && s.CollectStage=="carried";
        if(!pickup && !back)return false;
        s.EntryJob=s.Job;s.EntryTown=town;s.EntryDay=day;C.advance(s);return true;
    },
    function onward(s,town,day) {
        local C=::OldExchangeRuntime.Core;
        if(s.Blocked || s.JobKind!="collection" || s.JobStatus!="active" || s.Job<=s.RetiredJob || s.CollectPlan!="onward" || s.CollectStage!="awaiting_pickup" || s.EntryJob!=s.Job || s.EntryTown!=town || town!=s.CollectTown || day!=s.EntryDay || day>=s.JobDeadline)return false;
        C.add(s,1,day,C.jobName(s)+" onward");s.CollectStage="";s.JobStatus="won";C.rememberOutcome(s,"won");s.RetiredJob=s.Job;C.clearEntry(s);
        s.Notice=C.jobResult(s)+" You receive 1 Tally.";C.advance(s);return true;
    },
    function armCarry(s) {
        if(s.Blocked || s.JobKind!="collection" || s.JobStatus!="active" || s.Job<=s.RetiredJob || s.CollectPlan!="carry" || s.CollectStage!="awaiting_pickup" || s.EntryJob!=s.Job || s.EntryTown!=s.CollectTown)return false;
        s.CollectIntent="collecting";s.CollectStage="collecting";::OldExchangeRuntime.Core.advance(s);return true;
    },
    function carried(s,item) {
        local C=::OldExchangeRuntime.Core;
        if(s.Blocked || s.JobStatus!="active" || s.JobKind!="collection" || s.Job<=s.RetiredJob || s.CollectIntent!="collecting" || s.CollectStage!="collecting" || !this.matches(item,s))return false;
        s.CollectIntent="";s.CollectStage="carried";C.clearEntry(s);
        s.Notice=this.instructions(s);
        C.advance(s);return true;
    },
    function armReturn(s) {
        if(s.Blocked || s.JobKind!="collection" || s.JobStatus!="active" || s.Job<=s.RetiredJob || s.CollectPlan!="carry" || s.CollectStage!="carried" || s.EntryJob!=s.Job || s.EntryTown!=s.JobTown)return false;
        s.CollectIntent="returning";s.CollectStage="returning";::OldExchangeRuntime.Core.advance(s);return true;
    },
    function returned(s) {
        local C=::OldExchangeRuntime.Core;
        if(s.Blocked || s.JobStatus!="active" || s.JobKind!="collection" || s.Job<=s.RetiredJob || s.CollectIntent!="returning" || s.CollectStage!="returning" || s.EntryJob!=s.Job || s.EntryTown!=s.JobTown)return false;
        C.add(s,2,s.EntryDay,C.jobName(s)+" returned");s.CollectIntent="";s.CollectStage="";s.JobStatus="won";C.rememberOutcome(s,"won");s.RetiredJob=s.Job;C.clearEntry(s);
        s.Notice=C.jobResult(s)+" You receive 2 Tallies.";C.advance(s);return true;
    },
    function armCleanup(s,reason) {
        local C=::OldExchangeRuntime.Core;
        if(s.Blocked || s.CollectIntent!="" || ["failed","expired","abandoned"].find(reason)==null || s.JobStatus!="active")return false;
        s.CollectIntent="cleanup";s.CollectReason=reason;s.CleanupPending=true;C.advance(s);return true;
    },
    function closed(s) {
        local C=::OldExchangeRuntime.Core;
        if(s.CollectIntent!="cleanup")return false;
        local reason=s.CollectReason;s.CollectIntent="";s.CollectReason="";s.CollectStage="";s.CleanupPending=false;s.JobStatus=reason;C.rememberOutcome(s,reason);s.RetiredJob=s.Job;C.clearEntry(s);
        s.Notice=C.jobName(s)+": "+reason+". "+C.jobResult(s);C.advance(s);return true;
    },
    function stamp(item) {
        local flags=item.getFlags();
        foreach(key in ["OE.Token","OE.Job","OE.Plan","OE.Rev"])if(!flags.has(key))return null;
        return {Token=flags.get("OE.Token"),Job=flags.get("OE.Job"),Plan=flags.get("OE.Plan"),Rev=flags.get("OE.Rev")};
    },
    function matches(item,s) {
        if(item==null)return false;
        if(item.getID()!="misc.oe_bonded_case")return false;
        local mark=this.stamp(item);
        return mark!=null && typeof mark.Token=="string" && typeof mark.Job=="integer" && typeof mark.Plan=="string" && typeof mark.Rev=="integer"
            && mark.Token==s.CaseToken && mark.Job==s.Job && mark.Plan==s.CollectPlan && mark.Rev==this.Revision;
    },
    function noteRemoved(item,stashID) {
        // Swap inside the stash does not call this. A real removal from the player
        // stash is positive absence: close the carry unpaid and do not recreate the case.
        if(stashID!="player")return;
        local O=::OldExchangeRuntime;
        if(!O.Ready || O.Busy>0)return;
        local c=null;try{c=O.Store.capture();}catch(e){return;}
        local s=c.State;
        if(s.CollectIntent=="collecting" || s.CollectIntent=="returning" || s.CollectIntent=="cleanup")return;
        if(s.Blocked || s.JobKind!="collection" || s.CollectPlan!="carry" || s.CollectStage!="carried" || s.JobStatus!="active")return;
        if(!this.matches(item,s))return;
        local owner=null;
        try {
            owner=this.owner(c,O.Native);
            local remaining=this.find(owner.Stash,s);
            if(!this.current(c,owner,O.Native))return;
            if(remaining.len()>0){this.quarantine(c,s,"Another case for this job is still in your inventory. The Exchange left it there. No Tallies were paid. The job is on hold.",owner);return;}
            this.finishCleanup(c,s,O.Native,"failed");
        }catch(e){this.quarantine(c,s,"The game could not confirm that the case was removed. No payment was made. This job is on hold; do not repeat the handover.",owner);}
    },
    function find(stash,s) {
        if(stash==null)throw "The company stash is unavailable";
        local found=[],items=stash.getItems();if(typeof items!="array")throw "The company stash could not be read";
        foreach(item in items)if(this.matches(item,s))found.push(item);
        return found;
    },
    function owner(c,port) {
        local O=::OldExchangeRuntime,w=O.State,assets=::World.Assets;
        if(!O.Store.campaignCurrent(c) || w==null || O.Native.unwrap(::World.State)!=w || w.isInLoadingScreen() || w.getCombatStartTime()!=0)throw "Collection company changed";
        local d=port.delivery();
        if(d==null || d.Assets!=assets || !port.sameDelivery(d) || !O.Store.current(c) || O.State!=w || O.Native.unwrap(::World.State)!=w || c.Flags.get(O.Store.Key)!=c.Raw)throw "Collection stores changed";
        return {World=w,Assets=d.Assets,Stash=d.Stash};
    },
    function current(c,owner,port) {
        local O=::OldExchangeRuntime;
        if(!O.Store.campaignCurrent(c) || O.State!=owner.World || O.Native.unwrap(::World.State)!=owner.World
            || owner.World.isInLoadingScreen() || owner.World.getCombatStartTime()!=0 || !port.sameDelivery(owner))return false;
        return O.Store.campaignCurrent(c) && O.State==owner.World && O.Native.unwrap(::World.State)==owner.World && ::World.Assets==owner.Assets;
    },
    function quarantine(c,s,text,owner=null) {
        local O=::OldExchangeRuntime;
        if(!O.Store.campaignCurrent(c) || (owner!=null && (O.State!=owner.World || O.Native.unwrap(::World.State)!=owner.World)))return false;
        // A failed final commit must not accidentally save its tentative reward
        // while recording quarantine. Recover only our last committed intent.
        local pending=O.Store.decode(c.Raw);
        if(pending.Job!=s.Job || pending.JobKind!="collection" || ["active","blocked"].find(pending.JobStatus)==null)return false;
        foreach(k,v in pending)s[k]=v;
        s.Blocked=true;s.JobStatus="blocked";s.Notice=text;O.Core.advance(s);O.Store.save(c,s);return false;
    },
    function finishCleanup(c,s,port,reason) {
        local O=::OldExchangeRuntime;
        if(O.Busy>0 || s.Revision>O.Core.Maximum-3 || s.JobKind!="collection" || !this.armCleanup(s,reason))return false;
        local run=function() {
            // Persist the reason and nonpaying cleanup obligation before any
            // native stash read/removal. Unknown outcomes are never retried.
            O.Store.save(c,s);
            local owner=null;
            try {
                owner=this.owner(c,port);
                local found=this.find(owner.Stash,s);
                if(!this.current(c,owner,port))throw "Cleanup company changed";
                if(found.len()>1)return this.quarantine(c,s,"The Exchange found more than one case for this job and left them in your inventory. No Tallies were paid. The job is on hold.",owner);
                if(found.len()==1) {
                    local item=found[0];
                    if(!this.current(c,owner,port) || !port.contains(owner,item) || !this.matches(item,s))throw "Cleanup case changed";
                    try{port.remove(owner,item);}catch(e){} // Positive readback owns the result, including throw-after-write.
                    if(!this.current(c,owner,port) || port.contains(owner,item) || this.find(owner.Stash,s).len()!=0)throw "Case removal is uncertain";
                }
                if(!this.current(c,owner,port) || !this.closed(s))throw "Cleanup changed before closure";
                O.Store.save(c,s);return true;
            } catch(e) {
                return this.quarantine(c,s,"The game could not confirm that the case was removed. No payment was made. This job is on hold and will not retry automatically.",owner);
            }
        }.bindenv(this);
        O.Busy++;try{local result=run();O.Busy--;return result;}catch(e){O.Busy--;throw e;}
    },
    function settleTown(c,s,town,day,port,proof) {
        local O=::OldExchangeRuntime;
        if(O.Busy>0 || s.Blocked || s.JobKind!="collection" || s.JobStatus!="active" || s.Job<=s.RetiredJob || s.EntryJob!=s.Job || s.EntryTown!=town || s.EntryDay!=day || day>=s.JobDeadline || !port.townCurrent(proof))return false;
        if(s.Earned>O.Core.Maximum-(s.CollectPlan=="onward" ? 1:2) || s.Revision>O.Core.Maximum-2)return false;
        if(s.CollectPlan=="onward" && town==s.CollectTown && s.CollectStage=="awaiting_pickup") {
            // No stash read or free-slot requirement belongs to this plan.
            if(!O.Store.current(c) || c.Flags.get(O.Store.Key)!=c.Raw || !port.townCurrent(proof) || !this.onward(s,town,day))return false;
            O.Busy++;try{O.Store.save(c,s);O.Busy--;return true;}catch(e){O.Busy--;throw e;}
        }
        local pickup=s.CollectPlan=="carry" && town==s.CollectTown && s.CollectStage=="awaiting_pickup";
        local back=s.CollectPlan=="carry" && town==s.JobTown && s.CollectStage=="carried";
        if(!pickup && !back)return false;
        local run=function() {
            local owner=null;
            try {
                owner=this.owner(c,port);
                local found=this.find(owner.Stash,s);
                if(!this.current(c,owner,port) || !port.townCurrent(proof))throw "Town or stores changed";
                if(found.len()>1 || (pickup && found.len()!=0))return this.quarantine(c,s,"The Exchange found a case in your inventory that should not be there. It stayed in your inventory. No Tallies were paid. The job is on hold.",owner);
                if(back && found.len()==0) {
                    // Exact known company stores were read successfully. This
                    // is positive absence, not a failed/unknown stash probe.
                    if(!this.armCleanup(s,"failed"))return false;
                    O.Store.save(c,s);
                    if(!this.current(c,owner,port) || !this.closed(s))throw "Lost-case closure changed";
                    O.Store.save(c,s);return false;
                }
                if(pickup && port.slots()<1) {
                    if(!this.current(c,owner,port) || !port.townCurrent(proof))throw "Full-stash owner changed";
                    O.Core.clearEntry(s);O.Core.advance(s);s.Notice="Your inventory is full. You did not collect the case or receive payment. Enter the pickup town again with one free slot before the deadline.";
                    O.Store.save(c,s);return false;
                }
                if(pickup ? !this.armCarry(s):!this.armReturn(s))return false;
                O.Store.save(c,s);
                if(!this.current(c,owner,port) || !port.townCurrent(proof))throw "Saved town intent changed";
                if(pickup) {
                    local item=port.createCase(s);
                    if(!this.current(c,owner,port) || !port.townCurrent(proof) || !this.matches(item,s) || this.find(owner.Stash,s).len()!=0 || port.slots()<1)throw "Case or stores changed before insertion";
                    try{port.insert(owner,item);}catch(e){}
                    local after=this.find(owner.Stash,s);
                    if(!this.current(c,owner,port) || !port.townCurrent(proof) || !port.contains(owner,item) || after.len()!=1 || after[0]!=item || !this.carried(s,item))throw "Case insertion could not be verified";
                } else {
                    local item=found[0],before=this.find(owner.Stash,s);
                    if(!this.current(c,owner,port) || !port.townCurrent(proof) || before.len()!=1 || before[0]!=item || !port.contains(owner,item) || !this.matches(item,s))throw "Case changed before return";
                    try{port.remove(owner,item);}catch(e){}
                    if(!this.current(c,owner,port) || !port.townCurrent(proof) || port.contains(owner,item) || this.find(owner.Stash,s).len()!=0 || !this.returned(s))throw "Case return could not be verified";
                }
                O.Store.save(c,s);return true;
            }catch(e) {
                return this.quarantine(c,s,"The game could not confirm the case handover. No payment was made. This job is on hold and will not retry automatically.",owner);
            }
        }.bindenv(this);
        O.Busy++;try{local result=run();O.Busy--;return result;}catch(e){O.Busy--;throw e;}
    },
    function reconcile(c,s,port) {
        local O=::OldExchangeRuntime;
        if(O.Busy>0 || s.Blocked || s.JobKind!="collection" || s.JobStatus!="active" || s.CollectStage!="carried" || s.CollectIntent!="")return false;
        local owner=null,found=null;
        try{owner=this.owner(c,port);found=this.find(owner.Stash,s);if(!this.current(c,owner,port))throw "Lost-case owner changed";}
        catch(e){return this.quarantine(c,s,"The game could not check the case in your inventory. No payment was made. This job is on hold.",owner);}
        if(found.len()>1)return this.quarantine(c,s,"The Exchange found more than one case for this job and left them in your inventory. No Tallies were paid. The job is on hold.",owner);
        return found.len()==0 ? this.finishCleanup(c,s,port,"failed"):false;
    },
    ThreadText={
        TitleFactor="Unpaid Wages",
        TitleWay="The Old Ford",
        FactorIntro="A labourer stands at the Factor's table, his coat still white with lime. He and his crew unloaded three wagons. Their foreman promised to pay them the next morning, then disappeared.\n\n\"They got their cargo,\" he says. \"We got nothing.\"\n\nThe merchant's books show a payment for unloading, but not who received it. The Factor will not pay the same bill twice without proof.\n\n\"Ask the other men. They were there.\"\n\nThe Factor agrees to look for witnesses. The man stays beside the table until the broker tells him where to come back.",
        WayIntro="A carter drops a muddy map on the Wayfinder's table.\n\n\"You told me the ford was safe.\"\n\nThe report said it had been passable when a scout last checked it. By the time the carter arrived, the crossing was no use to his wagons. He had to turn back. His crew still expects its wages.\n\nThe Wayfinder points to the report's date. The carter says he thought she had checked it before selling it.\n\nFor a moment she says nothing. Then she clears a space for the map and asks him to show her exactly where he went.",
        Listen="Listen",
        FactorClaim="The Factor has found two witnesses. One helped unload the wagons. The other heard the work from a room above the yard. Both confirm the crew worked that night. Neither saw the foreman pay them.\n\nThe merchant insists he has already paid. The labourer insists he has never seen a coin. Both may be telling the truth.\n\n\"If the foreman took it, find him,\" the man says.\n\nThe Factor has tried. The foreman is gone, and his signature is missing from the book. The broker knows the men worked, but not what happened to their wages.",
        WayClaim="The Wayfinder has checked the dates. The report was already old when she sold it. The carter took it as up-to-date directions, and nobody corrected him.\n\n\"I should have told you when it was last checked,\" she says.\n\nHe asks whether she can recover the time and wages he lost. She cannot.\n\nShe has told her contacts to state the date whenever they sell a report. The carter wants to know what she will do about the old copies still in use. He has passed his directions to other drivers, and they may be heading for the same ford.",
        GoOn="Go on",
        FactorExampleWon="The Factor opens the Exchange ledger at the entry for your last paid job.\n\n\"We know what the Exchange paid you for. These men are still waiting.\"\n\nThe labourer shifts from one foot to the other. He has heard the explanation before. His family still needs to eat.\n\n\"Would you put your name beside theirs?\" the Factor asks. \"I can take that to the merchant. He may listen to a captain where he will not listen to a carter.\"\n\n\"What would you have me do, captain?\"",
        FactorExampleFailed="The Factor recalls the assignment your company failed to complete.\n\n\"The Exchange pays for work that is done,\" he says. \"But these men have witnesses. Their work is not in doubt.\"\n\nThe labourer looks up. The merchant's payment still has no named recipient, and the foreman is still missing.\n\n\"Would you vouch for them?\" the Factor asks. \"I can ask the merchant to pay the crew directly. But I will want your name on the request.\"",
        FactorExampleOpen="The labourer has come back to ask when he will be paid. The Factor has no new evidence. The crew's work is confirmed, but nobody can say who received the merchant's money.\n\n\"I can write down why I think they should be paid,\" the Factor tells you. \"I can take that argument to the merchant. I cannot pretend the missing signature is here.\"\n\n\"Will you put your name to it?\" he asks. The labourer stops turning his cap in his hands and looks at you.",
        WayExampleNone="The carter names the drivers he gave the old directions to. The Wayfinder writes them down. Some may have passed the report on again.\n\nShe can send a dated correction through her contacts, which may reach more people. Or she can go herself and warn the drivers she knows are using the route.\n\n\"Will either of those pay my men?\" the carter asks.\n\n\"No,\" she says. \"But it may keep another crew from wasting the journey.\"\n\nShe lays a clean sheet beside the old report. \"What would you do, captain?\"",
        WayExampleOther="The Wayfinder starts to mention a job from the Exchange ledger. The carter cuts her off.\n\n\"Did that get my wagons across?\"\n\n\"No. It did not.\"\n\nShe returns to the names of the drivers using the old report. She can send a dated correction through her contacts or carry the warning to them herself. Neither will repay the carter's losses.\n\nThe carter looks from her to you. The Wayfinder leaves the list on the table and waits for your answer.",
        BackClaim="Back their claim",
        LeaveOpen="Leave it open",
        SendCorrection="Send a correction",
        HaveHerGo="Have her go",
        FactorClosedException="The Factor writes down the witnesses' names and your support for paying the crew. He will take their claim back to the merchant and ask for an exception despite the missing signature.\n\n\"So we get our wages?\" the labourer asks.\n\n\"Not yet. I am asking for them,\" the Factor says. \"I will send for you when I have an answer.\"\n\nThe man does not look pleased, but he has somewhere to return and someone who has put his name to the claim. He takes his cap and goes.",
        FactorClosedOpen="The Factor leaves the claim open. He will keep looking for the foreman or a record showing who received the money, but he will not recommend another payment yet.\n\nThe labourer asks him to read the entry aloud. When the broker finishes, the man says, \"Then I tell the others to wait again.\"\n\nThe Factor has no better answer. He makes sure the witnesses' names are still recorded before closing the book.\n\nThe crew remains unpaid.",
        WayClosedPublish="The Wayfinder writes a correction stating when the ford was last checked and why the old report should no longer be trusted. She will send copies through her contacts.\n\nThe carter makes her read the dates aloud before he is satisfied. Then he asks for his muddy map back. He will need it when he explains the delay to the men paying for his cargo.\n\nAt the door, he asks her to leave a copy at the coaching inn. \"That is where the others will ask,\" he says.",
        WayClosedCarry="The Wayfinder packs the warning with her own maps. She will visit the drivers the carter named and tell them the old directions are out of date.\n\nHe corrects one of the names as she reads the list back, then asks when she intends to leave. This time she gives him a day instead of pointing at the road.\n\nHe gathers up his muddy map. Before he leaves, he asks when the next road report was checked. The Wayfinder gives him the date."
    },
    function thread(s) {
        local T=this.ThreadText,factor=s.Broker==0,stage=factor ? s.FactorStage:s.WayStage,choice=factor ? s.FactorChoice:s.WayChoice,fact=factor ? s.FactorFact:s.WayFact;
        local title=factor ? T.TitleFactor:T.TitleWay;
        local prompt=null,options=[];
        if(stage=="") {
            prompt=factor ? T.FactorIntro
                :T.WayIntro;
            options.push({ID="hear",Label=factor ? T.Listen:T.Listen});
        } else if(stage=="claim") {
            prompt=factor ? T.FactorClaim
                :T.WayClaim;
            options.push({ID="continue",Label=T.GoOn});
        } else if(stage=="example") {
            prompt=factor ? (fact=="won" ? T.FactorExampleWon
                    :fact=="failed" ? T.FactorExampleFailed
                    :T.FactorExampleOpen)
                :(fact=="none" ? T.WayExampleNone
                    :T.WayExampleOther);
            options=factor ? [{ID="exception",Label=T.BackClaim},{ID="unresolved",Label=T.LeaveOpen}]:[{ID="publish",Label=T.SendCorrection},{ID="carry",Label=T.HaveHerGo}];
        } else {
            prompt=factor ? (choice=="exception" ? T.FactorClosedException
                    :T.FactorClosedOpen)
                :(choice=="publish" ? T.WayClosedPublish
                    :T.WayClosedCarry);
        }
        local meet=factor ? s.FactorMeet:s.WayMeet;
        return {Broker=factor ? "factor":"wayfinder",Title=title,Stage=stage=="" ? "intro":stage,Choice=choice,Fact=fact,Prompt=prompt,Options=options,Closed=stage=="closed",CanAdvance=!::OldExchangeRuntime.Core.isBlocked(s) && stage!="closed" && meet!=s.Visit};
    },
    function acknowledge(s,day,choice) {
        local C=::OldExchangeRuntime.Core,factor=s.Broker==0;
        local stage=factor ? s.FactorStage:s.WayStage,meet=factor ? s.FactorMeet:s.WayMeet;
        if(!C.active(s,day))return false;
        if(meet==s.Visit)return true;
        local next=null;
        if(stage=="" && choice=="hear")next="claim";
        else if(stage=="claim" && choice=="continue")next="example";
        else if(stage=="example" && factor && (choice=="exception" || choice=="unresolved"))next="closed";
        else if(stage=="example" && !factor && (choice=="publish" || choice=="carry"))next="closed";
        else return false;
        local fact=factor ? s.FactorFact:s.WayFact;
        if(next=="example") {
            local outcome="none";
            if(s.Job>0 && (s.JobStatus=="won" || s.JobStatus=="failed"))outcome=s.JobStatus;
            else if(s.LastOutcome=="won" || s.LastOutcome=="failed")outcome=s.LastOutcome;
            fact=outcome;
        }
        if(factor){s.FactorStage=next;s.FactorMeet=s.Visit;s.FactorFact=fact;if(next=="closed")s.FactorChoice=choice;}
        else {s.WayStage=next;s.WayMeet=s.Visit;s.WayFact=fact;if(next=="closed")s.WayChoice=choice;}
        C.advance(s);return true;
    }
};
