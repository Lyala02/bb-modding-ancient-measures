// Plain bounded campaign data. No world, UI, inventory, or framework access.
::OldExchangeRuntime.Core <- {
    Maximum = 2147483647,
    function defaults() {
        local s = {Schema=8, Revision=0, Seed=1, Balance=0, Earned=0, Spent=0,
            StockOrders="a0:",StockFulfilled="a0:",PreviousPrimary="",
            IntroPaid=false, IntroNext=10, BrokerDue=0, Unlocked=false,
            Visit=0, Anchor=0, AnchorName="", Opened=0, Expires=0, NextVisit=0,
            JobTakenVisit=0, Job=0, JobParty=0, JobDeadline=0, JobStatus="none",
            JobX=0, JobY=0, JobTier=0, RetiredJob=0, Broker=0, PreviousEquipment="",
            DispatchTarget=0, DispatchName="", JobKind="recovery", JobTown=0, JobTownName="", JobPlace="",
            RecoveryVariant="", DispatchVariant="", JobVariant="",
            VerificationTarget=0,VerificationName="",VerificationType="",VerificationX=0,VerificationY=0,VerificationPlace="",
            JobTarget=0,JobTargetName="",JobTargetType="",ProofDay=0,ProofResult="",CleanupPending=false,
            EntryJob=0, EntryTown=0, EntryDay=0, ReceiptCount=0, ReportCount=0,
            BattleJob=0, BattleParty=0, BattleDay=0, BattleWon=false, BattleResolved=false,
            Notice="", Blocked=false,
            CollectTown=0, CollectName="", CollectOffer="", CollectPlan="", CollectStage="", CollectIntent="", CollectReason="",
            CaseToken="", CaseRev=1, FactorStage="", FactorChoice="", FactorMeet=0, FactorFact="",
            WayStage="", WayChoice="", WayMeet=0, WayFact="", LastOutcome=""};
        for(local i=0;i<6;i++)s["Goods"+i] <- "";
        for(local i=0;i<3;i++) {
            local p="O"+i+"_";
            foreach(k,v in {Kind="item",Name="",Text="",Icon="",Price=0,Target=0,
                ScriptA="",CountA=0,ScriptB="",CountB=0,Variant=0,Details="",Category="",Status="open"}) s[p+k] <- v;
        }
        for(local i=0;i<8;i++)foreach(k,v in {Amount=0,Incoming=true,Day=0,Reason=""})s["R"+i+"_"+k] <- v;
        for(local i=0;i<4;i++)foreach(k,v in this.reportDefaults())s["P"+i+"_"+k] <- v;
        return s;
    },
    function integer(n, minimum=0) {
        return typeof n=="integer" && n>=minimum && n<=this.Maximum;
    },
    function validateEconomy(s) {
        if(s.Schema!=8 || s.Seed<1 || s.Seed>=65521 || s.Spent>s.Earned || s.Earned-s.Spent!=s.Balance)
            throw "Invalid Old Exchange economy";
    },
    function validateJob(s) {
        if(["none","active","won","failed","expired","abandoned","spawning","blocked"].find(s.JobStatus)==null)
            throw "Invalid Old Exchange job state";
        if(s.RetiredJob>s.Job || s.JobTakenVisit>s.Visit || s.BattleJob>s.Job)
            throw "Invalid Old Exchange sequence";
        if(s.Broker>1 || s.ReceiptCount>8 || ["recovery","dispatch","verification","collection"].find(s.JobKind)==null)
            throw "Invalid Old Exchange account";
        if(!this.quotedVariant(s,"recovery") || !this.quotedVariant(s,"dispatch"))throw "Invalid saved job quotes";
        if(s.Job==0) {
            if(s.JobVariant!="" || s.JobStatus!="none" || s.JobTakenVisit!=0)throw "Invalid accepted job brief";
        } else if(s.JobTakenVisit<1)throw "Invalid accepted job brief";
        else if(this.currentJob(s)) { if(s.JobVariant!=this.acceptedVariant(s))throw "Invalid accepted job brief"; }
        else if(!this.knownBrief(s))throw "Invalid accepted job brief";
    },
    function validateCollection(s) {
        if(s.CaseRev!=1 || (s.Visit==0 ? s.CollectOffer!="":s.CollectOffer!=(s.Broker==0 ? "bonded_factor":"bonded_wayfinder")))throw "Invalid collection quote";
        if(!this.token(s.CaseToken,s.Visit>0 || s.Job>0) || !this.shortId(s.CollectPlan,["","onward","carry"]) || !this.shortId(s.CollectStage,["","awaiting_pickup","collecting","carried","returning"])
            || !this.shortId(s.CollectIntent,["","collecting","returning","cleanup"]) || !this.shortId(s.CollectReason,["","failed","expired","abandoned"])
            || !this.shortId(s.FactorStage,["","claim","example","closed"]) || !this.shortId(s.FactorChoice,["","exception","unresolved"]) || !this.shortId(s.FactorFact,["","won","failed","none"])
            || !this.shortId(s.WayStage,["","claim","example","closed"]) || !this.shortId(s.WayChoice,["","publish","carry"]) || !this.shortId(s.WayFact,["","won","failed","none"])
            || !this.shortId(s.LastOutcome,["","won","failed","expired","abandoned"]))throw "Invalid collection or thread state";
        if(s.JobKind=="collection") {
            local live=["active","spawning","blocked"].find(s.JobStatus)!=null;
            if(s.CaseRev!=1 || (live && (s.CollectPlan=="" || s.CollectTown<1 || s.CollectTown==s.JobTown || s.JobTown<1 || s.JobTownName=="" || s.CollectName==""
                || !::OldExchangeRuntime.Codec.utf8(s.CollectName) || (s.JobTakenVisit==s.Visit && s.JobVariant!=s.CollectOffer))))throw "Invalid bonded return";
            if(!live && s.JobVariant!="bonded_factor" && s.JobVariant!="bonded_wayfinder")throw "Invalid bonded return";
            if(s.CollectIntent=="cleanup" ? !s.CleanupPending || s.CollectReason=="":s.CleanupPending || s.CollectReason!="")throw "Invalid collection cleanup";
            if(s.CollectIntent=="collecting" && (s.CollectStage!="collecting" || s.CollectPlan!="carry"))throw "Invalid collection insertion";
            if(s.CollectIntent=="returning" && (s.CollectStage!="returning" || s.CollectPlan!="carry"))throw "Invalid collection return";
            if(s.CollectIntent=="" && (s.CollectStage=="collecting" || s.CollectStage=="returning"))throw "Missing collection intent";
            if(s.JobStatus=="active" && s.CollectStage=="")throw "Missing collection stage";
            if(!live && (s.CollectStage!="" || s.CollectIntent!="" || s.CleanupPending))throw "Closed collection still has an effect";
            if(s.CollectPlan=="onward" && ["","awaiting_pickup"].find(s.CollectStage)==null)throw "Invalid onward stage";
        }
        foreach(prefix in ["Factor","Way"]) {
            local stage=s[prefix+"Stage"],choice=s[prefix+"Choice"],meet=s[prefix+"Meet"],fact=s[prefix+"Fact"];
            if(meet>s.Visit || (stage=="" ? meet!=0 || choice!="" || fact!="":meet<1))throw "Invalid thread meeting";
            if(stage!="closed" && choice!="")throw "Premature thread choice";
            if(stage=="closed" && choice=="")throw "Missing final thread choice";
            if((stage=="claim" && fact!="") || (["example","closed"].find(stage)!=null && fact==""))throw "Invalid thread fact";
        }
    },
    function validateFieldReport(s) {
        if(s.VerificationTarget==0 ? s.VerificationName!="" || s.VerificationType!="" || s.VerificationX!=0 || s.VerificationY!=0 || s.VerificationPlace!="":
            s.VerificationName=="" || s.VerificationName.len()>100 || s.VerificationType!="location.bandit_camp" || s.VerificationPlace=="" || s.VerificationPlace.len()>160
            || !::OldExchangeRuntime.Codec.utf8(s.VerificationName) || !::OldExchangeRuntime.Codec.utf8(s.VerificationPlace))throw "Invalid field report quote";
        if(s.JobKind=="verification") {
            if(s.Job<1 || s.JobTarget<1 || s.JobTargetName=="" || s.JobTargetName.len()>100 || s.JobTargetType!="location.bandit_camp"
                || s.JobTown<1 || s.JobTownName=="" || s.JobPlace=="" || s.JobPlace.len()>160 || s.JobParty!=0 || s.JobVariant!="dated_field_report"
                || !::OldExchangeRuntime.Codec.utf8(s.JobTargetName) || !::OldExchangeRuntime.Codec.utf8(s.JobPlace)
                || ["","occupied"].find(s.ProofResult)==null || (s.ProofResult=="" ? s.ProofDay!=0:s.ProofDay<1 || s.ProofDay<s.JobDeadline-7 || s.ProofDay>=s.JobDeadline)
                || (s.EntryJob!=0 && s.ProofResult!="occupied") || (s.JobStatus=="won" && s.ProofResult!="occupied")
                || (["active","spawning","blocked"].find(s.JobStatus)!=null && !s.CleanupPending))throw "Invalid accepted field report";
        }else if(s.JobKind!="collection" && (s.JobTarget!=0 || s.JobTargetName!="" || s.JobTargetType!="" || s.ProofDay!=0 || s.ProofResult!="" || s.CleanupPending))throw "Orphaned field report binding";
    },
    function validateReports(s) {
        if(s.ReportCount>4)throw "Invalid report count";
        for(local i=0;i<4;i++) {
            local report=this.reportAt(s,i);
            if(i<s.ReportCount) {
                this.validateReport(report);
                if(report.Visit>s.Visit || (i>0 && report.Visit>=s["P"+(i-1)+"_Visit"]))throw "Invalid report sequence";
            } else foreach(k,v in this.reportDefaults())if(report[k]!=v)throw "Orphaned report data";
        }
    },
    function validateOffers(s) {
        for(local i=0;i<3;i++) {
            local p="O"+i+"_";
            if(["open","pending","sold","blocked","unavailable"].find(s[p+"Status"])==null
                || ["item","survey","cache","refit"].find(s[p+"Kind"])==null || s[p+"CountA"]>4 || s[p+"CountB"]>4)
                throw "Invalid Old Exchange offer";
            if(s[p+"Kind"]=="cache") {
                if(i!=0 || !this.leadVisit(s.Visit) || !this.category(s[p+"Category"]) || s[p+"Target"]<1 || s[p+"Price"]!=3)
                    throw "Invalid cache lead";
            } else if(s[p+"Category"]!="")throw "Orphaned cache category";
            if(s[p+"Kind"]=="refit" && (i!=2 || s[p+"Price"]!=1 || s[p+"Target"]!=0 || s[p+"Variant"]!=0))
                throw "Invalid refitting appointment";
            if(s[p+"Kind"]!="item" && (s[p+"CountA"]!=0 || s[p+"CountB"]!=0 || s[p+"ScriptA"]!="" || s[p+"ScriptB"]!=""))throw "Information is not merchandise";
            if(s.Visit>0 && (s[p+"Price"]<1 || s[p+"Price"]>8 || s[p+"Name"]=="" || s[p+"Name"].len()>100))
                throw "Invalid Old Exchange offer price";
            if(s.Visit>0 && s[p+"Kind"]=="item") {
                local catalogue=::OldExchangeRuntime.Catalogue;
                if(s[p+"CountA"]<1 || !catalogue.allowed(s[p+"ScriptA"]) || !catalogue.validVariant(s[p+"ScriptA"],s[p+"Variant"])
                    || (s[p+"CountB"]>0 && !catalogue.allowed(s[p+"ScriptB"])))throw "Invalid saved merchandise";
            }
        }
    },
    function validate(s) {
        local d=this.defaults();
        if(typeof s!="table" || s.len()!=d.len())throw "Invalid Old Exchange state shape";
        foreach(k,v in d) {
            if(!(k in s) || typeof s[k]!=typeof v)throw "Invalid Old Exchange field: "+k;
            if(typeof v=="integer" && !this.integer(s[k]))throw "Invalid Old Exchange integer: "+k;
            if(typeof v=="string" && s[k].len()>this.fieldLimit(k))throw "Oversized Old Exchange field: "+k;
        }
        this.validateEconomy(s);
        this.validateJob(s);
        this.validateCollection(s);
        if(s.JobTownName.len()>100 || s.DispatchName.len()>100 || (s.DispatchTarget==0 && s.DispatchName!=""))throw "Invalid destination name";
        if(s.JobKind=="dispatch" && s.JobStatus=="active" && (s.JobTown<1 || s.JobTownName=="" || s.JobParty!=0))
            throw "Invalid Old Exchange dispatch";
        if(s.EntryJob!=0 && s.JobKind=="collection" && (["active","blocked"].find(s.JobStatus)==null || s.EntryJob!=s.Job
            || (s.EntryTown!=s.CollectTown && s.EntryTown!=s.JobTown) || s.EntryDay>=s.JobDeadline))throw "Invalid collection entry";
        if(s.EntryJob!=0 && s.JobKind!="collection" && (["dispatch","verification"].find(s.JobKind)==null || s.JobStatus!="active" || s.EntryJob!=s.Job
            || s.EntryTown!=s.JobTown || s.EntryDay>=s.JobDeadline))throw "Invalid Old Exchange entry proof";
        if(s.EntryJob==0 && (s.EntryTown!=0 || s.EntryDay!=0))throw "Orphaned Old Exchange entry proof";
        this.validateFieldReport(s);
        for(local i=0;i<s.ReceiptCount;i++)if(s["R"+i+"_Amount"]<1 || s["R"+i+"_Reason"]=="" || s["R"+i+"_Reason"].len()>160)throw "Invalid Old Exchange receipt";
        this.validateReports(s);
        this.validateOffers(s);
        if("Stock" in ::OldExchangeRuntime)::OldExchangeRuntime.Stock.validateState(s);
        return s;
    },
    function fieldLimit(k){
        if(k=="StockOrders")return 12350;if(k=="StockFulfilled")return 6500;
        if(k.len()==6 && k.slice(0,5)=="Goods")return 1536;if(k.find("_Details")!=null)return 2048;
        if(k=="CollectName")return 100;if(k=="CollectOffer" || k=="CollectStage")return 20;
        if(k=="CaseToken")return 22;
        if(k=="CollectPlan" || k=="CollectIntent" || k=="CollectReason" || k=="LastOutcome")return 12;
        if(k=="FactorStage" || k=="FactorChoice" || k=="FactorFact" || k=="WayStage" || k=="WayChoice" || k=="WayFact")return 12;
        return 512;
    },
    function token(value,required) {
        if(value=="")return !required;
        if(typeof value!="string" || value.len()<4 || value.len()>22 || value[0]!='c')return false;
        local parts=split(value.slice(1),"-");if(parts.len()!=2 || parts[0]=="" || parts[1]=="")return false;
        foreach(part in parts) {
            if(part.len()>10)return false;
            foreach(c in part)if(c<48 || c>57)return false;
            local n=part.tointeger();if(!this.integer(n) || n.tostring()!=part)return false;
        }
        return value=="c"+parts[0]+"-"+parts[1];
    },
    function shortId(value,allowed){return typeof value=="string" && allowed.find(value)!=null;},
    function variantPool(broker,kind){
        if(kind=="recovery")return broker==0 ? ["matched_halves","winter_counterfoils"]:["broken_route","empty_wagon"];
        return broker==0 ? ["second_receipt","one_mark_too_many"]:["closed_crossing","other_address"];
    },
    function pickVariant(s,kind) {
        local pool=this.variantPool(s.Broker,kind),salt=kind=="dispatch" ? 17:3;
        // Each broker visits every other meeting. Global visit parity would
        // otherwise quote the same member of a two-entry pool indefinitely.
        local meeting=(s.Visit-1)/2;
        return pool[(s.Seed+meeting%65521+salt)%pool.len()];
    },
    function quotedVariant(s,kind){
        local value=kind=="dispatch" ? s.DispatchVariant:s.RecoveryVariant;
        if(s.Visit==0)return value=="";
        return this.variantPool(s.Broker,kind).find(value)!=null;
    },
    function acceptedVariant(s){
        if(s.JobKind=="verification")return "dated_field_report";
        if(s.JobKind=="dispatch")return s.DispatchVariant;
        if(s.JobKind=="collection")return s.CollectOffer;
        return s.RecoveryVariant;
    },
    function knownBrief(s){
        if(s.JobKind=="verification")return s.JobVariant=="dated_field_report";
        if(s.JobKind=="collection")return s.JobVariant=="bonded_factor" || s.JobVariant=="bonded_wayfinder";
        local kind=s.JobKind=="dispatch" ? "dispatch":"recovery";
        return this.variantPool(0,kind).find(s.JobVariant)!=null || this.variantPool(1,kind).find(s.JobVariant)!=null;
    },
    function currentJob(s){return s.JobTakenVisit==s.Visit && ["active","spawning","blocked"].find(s.JobStatus)!=null;},
    function leadVisit(visit){return this.integer(visit,3) && visit%3==0;},
    function refitVisit(visit){return this.integer(visit,2) && (visit-2)%3==0;},
    function category(value){return ["weapon","shield","armor","helmet"].find(value)!=null;},
    function reportDefaults(){return {Visit=0,Target=0,Kind="",Category="",Name="",Day=0,Place=""};},
    function reportAt(s,index){local r={};foreach(k,v in this.reportDefaults())r[k] <- s["P"+index+"_"+k];return r;},
    function validateReport(r) {
        local d=this.reportDefaults(),bytes=0;
        if(typeof r!="table" || r.len()!=d.len())throw "Invalid report shape";
        foreach(k,v in d) {
            if(!(k in r) || typeof r[k]!=typeof v)throw "Invalid report field";
            if(typeof v=="integer" && !this.integer(r[k]))throw "Invalid report integer";
            local text=r[k].tostring();bytes+=text.len().tostring().len()+1+text.len();
        }
        if(r.Visit<1 || r.Target<1 || ["survey","cache"].find(r.Kind)==null
            || (r.Kind=="cache" ? !this.category(r.Category):r.Category!="")
            || r.Name=="" || r.Name.len()>100 || r.Place=="" || r.Place.len()>160 || bytes>512)throw "Invalid purchased report";
        return r;
    },
    function makeReport(s,index,info,day) {
        local p="O"+index+"_";
        return this.validateReport({Visit=s.Visit,Target=s[p+"Target"],Kind=s[p+"Kind"],Category=s[p+"Category"],Name=info.Name,Day=day,Place=info.Place});
    },
    function recordReport(s,r) {
        this.validateReport(r);
        if(r.Visit!=s.Visit || r.Target!=s.O0_Target || r.Kind!=s.O0_Kind || r.Category!=s.O0_Category
            || (s.ReportCount>0 && s.P0_Visit>=r.Visit))throw "Stale report delivery";
        for(local i=3;i>0;i--)foreach(k,v in this.reportDefaults())s["P"+i+"_"+k]=s["P"+(i-1)+"_"+k];
        foreach(k,v in r)s["P0_"+k]=v;if(s.ReportCount<4)s.ReportCount++;
    },
    function next(n) { if(!this.integer(n) || n==this.Maximum)throw "Old Exchange sequence exhausted"; return n+1; },
    // Same-build immutable story IDs. Quotes belong to the saved meeting, not UI RNG.
    JobText={
        matched_halves={Kind="recovery",Name="Stolen Pay Records",
            Brief="The Factor holds up half a pay slip. \"The men have these. The brigands have the book that says what they're owed. Until I get it back, I can't settle their wages.\" He sets the slip down. \"Find the thieves and get those papers back.\"",
            Won="The Factor has the payment records. He can check which workers are still owed wages.",
            Lost="The payment records are still missing. The workers must wait."},
        broken_route={Kind="recovery",Name="Stolen Cargo Papers",
            Brief="The Wayfinder has a yard full of wagons and a table covered in complaints. \"Every man says the cargo is his. The papers that would settle it went off with a band of brigands. Get them back before the drivers settle it with their fists.\"",
            Won="The cargo papers are back. The carters can collect their loads and leave.",
            Lost="The cargo papers are still missing. The carters must wait."},
        second_receipt={Kind="dispatch",Name="A Duplicate Receipt",
            Brief="The Factor taps two identical receipts on his desk. \"One delivery, two bills. Either my clerk has grown careless or someone thinks I have. Take him this letter before he pays the second one.\" He folds the letter and presses his seal into the wax.",
            Won="The contact has your warning. The second receipt will be checked before it is paid.",
            Lost="The warning was not delivered. No Tallies were paid."},
        closed_crossing={Kind="dispatch",Name="A Closed Crossing",
            Brief="\"The ford is washed out,\" the Wayfinder says, setting a muddy scrap of parchment aside. \"There are carters who don't know it yet. I need a letter taken to a man who can turn them back before they put a wagon in the river.\"",
            Won="The contact has your warning. The carters can take another road.",
            Lost="The warning was not delivered. No Tallies were paid."},
        winter_counterfoils={Kind="recovery",Name="The Missing Wage Book",
            Brief="A labourer waits by the Factor's table while the broker searches an empty chest. \"The winter wage book was in here. Brigands took it with the rest.\" He shuts the lid. \"I'd like to pay these men before they decide I'm the thief. Find the book and take it back.\"",
            Accepted="Recover the wage records from the marked escort. Other loot does not count. Reward: 2 Tallies.",
            Won="The wage records are back. The crew can now collect its winter pay.",
            Failed="The wage records were not recovered. No Tallies were paid.",
            Expired="The deadline passed before the wage records were recovered. No Tallies were paid.",
            Abandoned="You abandoned the search for the wage records. No Tallies were paid.",
            Lost="The wage records were not recovered. No Tallies were paid."},
        one_mark_too_many={Kind="dispatch",Name="A Double Charge",
            Brief="The Factor crosses out a line on a bill. \"One load of goods, charged twice. My clerk says it's an honest mistake. I'd like him to make one in my favour for a change.\" He seals a letter and hands it over. \"Take him this. He'll know what it means.\"",
            Accepted="Enter the named town to deliver the correction. Reward: 1 Tally.",
            Won="The contact has the correction. The extra charge can be removed.",
            Failed="The correction was not delivered. No Tallies were paid.",
            Expired="The deadline passed before the correction was delivered. No Tallies were paid.",
            Abandoned="You abandoned the delivery. No Tallies were paid.",
            Lost="The correction was not delivered. No Tallies were paid."},
        empty_wagon={Kind="recovery",Name="Proof of Delivery",
            Brief="\"They delivered the cargo,\" the Wayfinder says, nodding towards a pair of tired carters. \"Then brigands took the signed papers on the way back. The merchant won't pay without them.\" One of the men swears under his breath. \"Find the thieves and get those papers back.\"",
            Accepted="Recover the delivery papers from the marked escort. Reward: 2 Tallies.",
            Won="The delivery papers are back with the carters. They can prove that they delivered the cargo.",
            Failed="The delivery papers were not recovered. No Tallies were paid.",
            Expired="The deadline passed before the delivery papers were recovered. No Tallies were paid.",
            Abandoned="You abandoned the search for the delivery papers. No Tallies were paid.",
            Lost="The delivery papers were not recovered. No Tallies were paid."},
        other_address={Kind="dispatch",Name="A New Address",
            Brief="The Wayfinder has a letter on her table, returned unopened. \"The family's moved. The clerk keeps sending their letters to the same empty house.\" She writes an address on a fresh sheet. \"Take him this before he frightens the new tenant off as well.\"",
            Accepted="Enter the named town to deliver the new address. Reward: 1 Tally.",
            Won="The contact has the new address. Future letters can reach the family.",
            Failed="The new address was not delivered. No Tallies were paid.",
            Expired="The deadline passed before the new address was delivered. No Tallies were paid.",
            Abandoned="You abandoned the delivery. No Tallies were paid.",
            Lost="The new address was not delivered. No Tallies were paid."},
        bonded_factor={Kind="collection",Name="Collect the Shipment",
            Brief="The Factor lays a paid bill on the table. \"Iron fittings. I've paid for them, but they're still sitting in a storehouse. Find the man holding them and have my carrier bring them here. Or bring them yourself, if you'd rather keep an eye on the goods.\"",
            Accepted="Send it onward for 1 Tally at pickup, or carry the case back for 2 Tallies on return. Finish before the deadline day.",
            Won="Your part of the delivery is complete.",
            Failed="The shipment was not delivered as agreed. No Tallies were paid.",
            Expired="The delivery deadline passed. No Tallies were paid.",
            Abandoned="You abandoned the delivery. No Tallies were paid.",
            Lost="The shipment was not delivered as agreed. No Tallies were paid."},
        bonded_wayfinder={Kind="collection",Name="A Shipment Left Behind",
            Brief="\"A carter left a case behind and carried on without it,\" the Wayfinder says. \"Now everyone along that road is waiting for somebody else to fetch it. I've found the fellow keeping it. Send it on with a carrier or bring it back here. Just get it moving again.\"",
            Accepted="Send it onward for 1 Tally at pickup, or carry the case back for 2 Tallies on return. Finish before the deadline day.",
            Won="Your part of the delivery is complete.",
            Failed="The shipment was not delivered as agreed. No Tallies were paid.",
            Expired="The delivery deadline passed. No Tallies were paid.",
            Abandoned="You abandoned the delivery. No Tallies were paid.",
            Lost="The shipment was not delivered as agreed. No Tallies were paid."},
        dated_field_report={Kind="verification",Name="Check the Camp",
            Brief="The Wayfinder spreads a road map across the table. \"Brigands were camped here when my scout passed through. That was a while ago. If you see them there, come back and tell me the day you saw them. The carters won't use the road on a guess.\"",
            Won="The contact has your report and the date of your visit. The carters know when the camp was last seen occupied.",
            Lost="You did not bring back a confirmed report. No Tallies were paid."}
    },
    JobTerms={
        Tail="\n\nTerms:\n",
        Unpaid="No Tallies were paid.",
        CollectionNone="No reachable contact. This job is unavailable.",
        CollectionSome="Pickup town: ",
        CollectionBody=". Return: ",
        CollectionRest=". Send the goods onward for 1 Tally at pickup, or bring the case back for 2 Tallies on return. You have ten days from acceptance; finish before the deadline day. The town contacts remain after the broker leaves.",
        VerificationNone="No suitable camp. This job is unavailable.",
        VerificationScout="Scout ",
        VerificationBody=", ",
        VerificationRest=". Confirm that the camp is occupied, then return to ",
        VerificationEnd=" before the seven-day deadline. Reward: 2 Tallies, paid automatically when you enter the return town. Scouting alone pays nothing. The contact remains after the broker leaves.",
        Unquoted="A broker must quote this work at a meeting first.",
        DispatchName="Sealed Dispatch",
        RecoveryName="Claims Recovery",
        DispatchEnter="Enter ",
        DispatchRest=" to deliver the message automatically. Reward: 1 Tally, paid on delivery. No inventory slot is needed. You have seven days from acceptance; arrive before the deadline day. The job fails if the town is destroyed or becomes hostile.",
        Recovery="Defeat the marked escort before the seven-day deadline. Other battles do not count, and the job fails if any of the target troops escape. The papers are recovered automatically. Reward: 2 Tallies, paid after the battle."
    },
    function jobDefinition(id) {
        if(!(id in this.JobText))throw "Unknown Old Exchange job variant";
        return clone this.JobText[id];
    },
    function jobQuote(s,kind) {
        local T=this.JobTerms;
        if(kind=="collection") {
            local row=this.jobDefinition(s.CollectOffer=="" ? (s.Broker==0 ? "bonded_factor":"bonded_wayfinder"):s.CollectOffer);
            row.Terms <- row.Brief+T.Tail+(s.CollectTown>0 ? T.CollectionSome+s.CollectName+T.CollectionBody+s.AnchorName+T.CollectionRest:T.CollectionNone);
            return row;
        }
        if(kind=="verification") {
            local row=this.jobDefinition("dated_field_report");
            row.Terms <- row.Brief+T.Tail+(s.VerificationTarget>0 ? T.VerificationScout+s.VerificationName+T.VerificationBody+s.VerificationPlace+T.VerificationRest+s.AnchorName+T.VerificationEnd:T.VerificationNone);return row;
        }
        if(s.Visit==0)return {Kind=kind,Name=kind=="dispatch" ? T.DispatchName:T.RecoveryName,Brief="",Terms=T.Unquoted};
        local row=this.jobDefinition(kind=="dispatch" ? s.DispatchVariant:s.RecoveryVariant);
        row.Terms <- row.Brief+T.Tail+(kind=="dispatch" ? T.DispatchEnter+s.DispatchName+T.DispatchRest : T.Recovery);
        return row;
    },
    function jobName(s){return s.JobVariant=="" ? "No assignment":this.jobDefinition(s.JobVariant).Name;},
    function jobResult(s) {
        if(s.JobVariant=="" || ["won","failed","expired","abandoned"].find(s.JobStatus)==null)return "";
        local row=this.jobDefinition(s.JobVariant);
        if(s.JobStatus=="won")return row.Won;
        local key=s.JobStatus=="failed" ? "Failed":s.JobStatus=="expired" ? "Expired":"Abandoned";
        return key in row ? row[key]:row.Lost;
    },
    function advance(s) { s.Revision=this.next(s.Revision);return s; },
    function receipt(s,n,incoming,day,reason) {
        if(!this.integer(n,1) || !this.integer(day) || typeof reason!="string" || reason=="" || reason.len()>160)throw "Invalid receipt";
        for(local i=7;i>0;i--)foreach(k in ["Amount","Incoming","Day","Reason"])s["R"+i+"_"+k]=s["R"+(i-1)+"_"+k];
        s.R0_Amount=n;s.R0_Incoming=incoming;s.R0_Day=day;s.R0_Reason=reason;
        if(s.ReceiptCount<8)s.ReceiptCount++;
    },
    function add(s,n,day=null,reason="") {
        if(!this.integer(n,1) || s.Earned>this.Maximum-n)throw "Old Exchange reward overflow";
        if(day!=null)this.receipt(s,n,true,day,reason);
        s.Earned+=n;s.Balance+=n;
    },
    function pay(s,n,day=null,reason="") {
        if(!this.integer(n,1) || s.Balance<n)throw "Insufficient Tallies";
        if(day!=null)this.receipt(s,n,false,day,reason);
        s.Spent+=n;s.Balance-=n;
    },
    function seed(text) {
        local n=1;foreach(c in text)n=(n*173+c+37)%65521;
        return n==0 ? 1:n;
    },
    function visitSeed(s) { return (s.Seed+(s.Visit%65521)*101)%65521; },
    function intro(s,day,accept) {
        if(!this.integer(day) || day>this.Maximum-7 || s.IntroPaid || day<s.IntroNext || s.Blocked)return false;
        if(!accept){s.IntroNext=day+7;this.advance(s);return true;}
        this.add(s,3,day,"The Sealed Account");s.IntroPaid=true;s.BrokerDue=day+3;
        s.Notice="Three Tallies received for securing the courier's ledger.";
        this.advance(s);return true;
    },
    function canVisit(s,day) {
        return !this.isBlocked(s) && s.IntroPaid && day>=s.BrokerDue && (s.Visit==0 || day>=s.NextVisit);
    },
    function isBlocked(s) {
        if(s.Blocked || s.EntryJob!=0 || s.CollectIntent!="" || s.JobStatus=="spawning" || s.JobStatus=="blocked")return true;
        if("Stock" in ::OldExchangeRuntime && ::OldExchangeRuntime.Stock.hasPending(s))return true;
        for(local i=0;i<3;i++)if(s["O"+i+"_Status"]=="pending" || s["O"+i+"_Status"]=="blocked")return true;
        return false;
    },
    function active(s,day) { return !this.isBlocked(s) && s.Unlocked && s.Visit>0 && day<s.Expires; },
    function open(s,day,anchor,name,target,dispatch=0,dispatchName="") {
        if(!this.integer(day) || day>this.Maximum-18 || !this.canVisit(s,day) || !this.integer(anchor,1)
            || typeof name!="string" || name.len()>100 || !this.integer(dispatch) || dispatch==anchor
            || typeof dispatchName!="string" || dispatchName.len()>100 || (dispatch>0 && dispatchName=="") || (dispatch==0 && dispatchName!=""))return false;
        s.Visit=this.next(s.Visit);s.Anchor=anchor;s.AnchorName=name;s.Opened=day;s.Expires=day+5;
        s.NextVisit=day+18;s.Unlocked=true;
        s.Broker=(s.Visit-1)%2;s.PreviousEquipment=s.O1_ScriptA;
        s.RecoveryVariant=this.pickVariant(s,"recovery");
        s.DispatchVariant=this.pickVariant(s,"dispatch");
        s.CollectOffer=s.Broker==0 ? "bonded_factor":"bonded_wayfinder";
        if(!(s.JobKind=="collection" && ["active","spawning","blocked"].find(s.JobStatus)!=null)) {
            s.CollectTown=0;s.CollectName="";s.CollectPlan="";s.CollectStage="";s.CollectIntent="";s.CollectReason="";
        }
        s.DispatchTarget=dispatch;s.DispatchName=dispatchName;
        this.quoteVerification(s,null);
        ::OldExchangeRuntime.Catalogue.populate(s,target);
        s.Notice="The broker will remain near "+name+" for five days.";
        this.advance(s);return true;
    },
    function jobAvailable(s,day) {
        return this.active(s,day) && !s.CleanupPending && s.JobTakenVisit!=s.Visit
            && ["active","spawning","blocked"].find(s.JobStatus)==null;
    },
    function beginJob(s,day,kind="recovery") {
        if(!this.integer(day) || day>this.Maximum-7 || !this.jobAvailable(s,day) || ["recovery","dispatch","verification"].find(kind)==null
            || (kind=="dispatch" && (s.DispatchTarget<1 || s.DispatchName=="")) || (kind=="verification" && s.VerificationTarget<1))return false;
        s.Job=this.next(s.Job);s.JobTakenVisit=s.Visit;s.JobDeadline=day+7;
        s.JobVariant=kind=="verification" ? "dated_field_report":kind=="dispatch" ? s.DispatchVariant:s.RecoveryVariant;
        s.JobKind=kind;s.JobTown=kind=="verification" ? s.Anchor:kind=="dispatch" ? s.DispatchTarget:0;
        s.JobTownName=kind=="verification" ? s.AnchorName:kind=="dispatch" ? s.DispatchName:"";s.JobPlace="";
        s.JobTarget=kind=="verification" ? s.VerificationTarget:0;s.JobTargetName=kind=="verification" ? s.VerificationName:"";
        s.JobTargetType=kind=="verification" ? s.VerificationType:"";s.ProofDay=0;s.ProofResult="";s.CleanupPending=kind=="verification";
        if(kind=="verification"){s.JobX=s.VerificationX;s.JobY=s.VerificationY;s.JobPlace=s.VerificationPlace;}
        s.JobParty=0;s.JobStatus="spawning";s.BattleJob=0;s.BattleParty=0;
        s.BattleWon=false;s.BattleResolved=false;s.BattleDay=0;
        s.JobTier=day>=100 ? 2:day>=40 ? 1:0;
        this.advance(s);return true;
    },
    function bindDispatch(s) {
        if(s.JobKind!="dispatch" || s.JobStatus!="spawning" || s.JobTown<1)return false;
        s.JobStatus="active";s.JobPlace=s.JobTownName;
        s.Notice=this.jobName(s)+": enter "+s.JobTownName+" before day "+s.JobDeadline+". Reward: 1 Tally.";
        this.advance(s);return true;
    },
    function clearEntry(s){s.EntryJob=0;s.EntryTown=0;s.EntryDay=0;},
    function prepareEntry(s,job,town,day) {
        if(s.Blocked || ["dispatch","verification"].find(s.JobKind)==null || (s.JobKind=="verification" && s.ProofResult!="occupied") || s.JobStatus!="active" || job!=s.Job || job<=s.RetiredJob
            || town!=s.JobTown || day>=s.JobDeadline)return false;
        s.EntryJob=job;s.EntryTown=town;s.EntryDay=day;this.advance(s);return true;
    },
    function settleDispatch(s,job,town,day) {
        if(s.Blocked || s.JobKind!="dispatch" || s.JobStatus!="active" || job!=s.Job || job<=s.RetiredJob
            || s.EntryJob!=job || s.EntryTown!=town || town!=s.JobTown || day>=s.JobDeadline || day!=s.EntryDay)return false;
        this.add(s,1,day,this.jobName(s)+" to "+s.JobTownName);s.JobStatus="won";this.rememberOutcome(s,"won");s.RetiredJob=s.Job;this.clearEntry(s);
        s.Notice=this.jobResult(s)+" Delivered in "+s.JobTownName+". You receive 1 Tally.";
        this.advance(s);return true;
    },
    function bindJob(s,party,x,y) {
        if(s.JobKind!="recovery" || s.JobStatus!="spawning" || !this.integer(party,1) || !this.integer(x) || !this.integer(y))return false;
        s.JobParty=party;s.JobX=x;s.JobY=y;s.JobStatus="active";
        s.Notice=this.jobName(s)+": defeat the marked escort and recover the stolen papers before day "+s.JobDeadline+". Reward: 2 Tallies.";
        this.advance(s);return true;
    },
    function rememberOutcome(s,status) {
        if(["won","failed","expired","abandoned"].find(status)!=null)s.LastOutcome=status;
    },
    function closeJob(s,status) {
        if(["active","spawning","blocked"].find(s.JobStatus)==null)return false;
        if(["failed","expired","abandoned"].find(status)==null)throw "Invalid job closure";
        s.JobStatus=status;this.rememberOutcome(s,status);s.RetiredJob=s.Job;s.BattleJob=0;this.clearEntry(s);
        local result=this.jobResult(s),unpaid=this.JobTerms.Unpaid;
        s.Notice=this.jobName(s)+": "+status+". "+result+(s.JobKind=="verification" || result.find(unpaid)!=null ? "":" "+unpaid);
        this.advance(s);return true;
    },
    function quoteVerification(s,q) {
        s.VerificationTarget=q==null ? 0:q.ID;s.VerificationName=q==null ? "":q.Name;s.VerificationType=q==null ? "":q.Type;
        s.VerificationX=q==null ? 0:q.X;s.VerificationY=q==null ? 0:q.Y;s.VerificationPlace=q==null ? "":q.Place;
    },
    function proveVerification(s,day) {
        if(s.Blocked || s.JobKind!="verification" || s.JobStatus!="active" || s.Job<=s.RetiredJob || s.ProofResult!=""
            || !this.integer(day,1) || day>=s.JobDeadline || day<s.JobDeadline-7)return false;
        s.ProofDay=day;s.ProofResult="occupied";s.Notice="You saw "+s.JobTargetName+" occupied on day "+day+". Return to "+s.JobTownName+" before day "+s.JobDeadline+". Enter the town to hand in the report and receive 2 Tallies automatically.";
        this.advance(s);return true;
    },
    function settleVerification(s,job,town,day) {
        if(s.Blocked || s.JobKind!="verification" || s.JobStatus!="active" || s.ProofResult!="occupied" || job!=s.Job || job<=s.RetiredJob
            || s.EntryJob!=job || s.EntryTown!=town || town!=s.JobTown || day>=s.JobDeadline || day!=s.EntryDay)return false;
        this.add(s,2,day,this.jobName(s)+" at "+s.JobTownName);s.JobStatus="won";this.rememberOutcome(s,"won");s.RetiredJob=s.Job;this.clearEntry(s);
        s.Notice=this.jobResult(s)+" You receive 2 Tallies.";this.advance(s);return true;
    },
    function evidence(s,job,party,day,won,resolved) {
        if(s.Blocked || s.JobKind!="recovery" || s.JobStatus!="active" || job!=s.Job || job<=s.RetiredJob
            || party!=s.JobParty || day>=s.JobDeadline)return false;
        s.BattleJob=job;s.BattleParty=party;s.BattleDay=day;
        s.BattleWon=won;s.BattleResolved=resolved;
        this.advance(s);return true;
    },
    function settle(s) {
        if(s.Blocked || s.JobKind!="recovery" || s.JobStatus!="active" || s.BattleJob!=s.Job || s.BattleParty!=s.JobParty
            || s.Job<=s.RetiredJob || !s.BattleWon || !s.BattleResolved || s.BattleDay>=s.JobDeadline)return false;
        this.add(s,2,s.BattleDay,this.jobName(s));s.JobStatus="won";this.rememberOutcome(s,"won");s.RetiredJob=s.Job;
        s.Notice=this.jobResult(s)+" You receive 2 Tallies.";
        this.advance(s);return true;
    }
};
