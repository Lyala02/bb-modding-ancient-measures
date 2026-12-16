// Conservative simultaneous maximum of the final schema, actual production encoder
// and actual native scalar tag serialization. This is not a natural balance claim.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];dofile(ROOT+"/tests/fixture.nut");
foreach(name in ["stock","stock_market"])dofile(ROOT+"/mod/old_exchange/"+name+".nut");
::Checks <- 0;function check(v,n){if(!v)throw "STORAGE07 FAIL: "+n;::Checks++;}
function rejects(f,n){local yes=false;try{f();}catch(e){yes=true;}check(yes,n);}
function repeat(text,count){local out="";for(local i=0;i<count;i++)out+=text;return out;}
local O=::OldExchangeRuntime,C=O.Core,K=O.Codec,Stock=O.Stock;::Fixture.reset();local state=O.Store.capture().State,max=C.Maximum;
foreach(k,v in state)if(typeof v=="integer")state[k]=max;
state.Schema=8;state.Seed=65520;state.Broker=1;state.RecoveryVariant="broken_route";state.DispatchVariant="closed_crossing";
state.CaseToken="c2147483647-2147483647";state.CaseRev=1;state.CollectTown=max-1;state.CollectName=repeat("C",100);state.CollectOffer="bonded_wayfinder";
state.FactorStage="closed";state.FactorChoice="unresolved";state.FactorFact="failed";state.WayStage="closed";state.WayChoice="publish";state.WayFact="failed";state.LastOutcome="abandoned";
state.Visit=max;state.Anchor=max;state.AnchorName=repeat("A",512);state.DispatchTarget=max-1;state.DispatchName=repeat("D",100);
state.PreviousPrimary=repeat("x",512);state.PreviousEquipment=repeat("x",512);state.EntryJob=0;state.EntryTown=0;state.EntryDay=0;
state.Earned=max;state.Spent=0;state.Balance=max;state.Opened=max-18;state.Expires=max-13;state.NextVisit=max;state.BrokerDue=max-18;
state.Notice=repeat("n",512);
foreach(i in [0,1,2]){state["O"+i+"_Details"]=repeat("d",2048);state["O"+i+"_Text"]=repeat("t",512);state["O"+i+"_Icon"]=repeat("i",512);state["O"+i+"_Name"]=repeat("N",100);}
local longest="";foreach(e in O.Catalogue.Equipment)if(e.Script.len()>longest.len())longest=e.Script;
foreach(script in ["scripts/items/tools/throwing_net","scripts/items/accessory/bandage_item"])if(script.len()>longest.len())longest=script;
for(local i=0;i<3;i++){local p="O"+i+"_";state[p+"Kind"]="item";state[p+"Category"]="";state[p+"ScriptA"]=longest;state[p+"ScriptB"]=longest;state[p+"CountA"]=4;state[p+"CountB"]=4;state[p+"Variant"]=0;state[p+"Price"]=8;state[p+"Status"]="unavailable";}
state.ReportCount=4;for(local i=0;i<4;i++)foreach(k,v in {Visit=max-i,Target=max,Kind="cache",Category="helmet",Name=repeat("r",100),Day=max,Place=repeat("p",160)})state["P"+i+"_"+k]=v;
state.ReceiptCount=8;for(local i=0;i<8;i++){state["R"+i+"_Amount"]=max;state["R"+i+"_Day"]=max;state["R"+i+"_Reason"]=repeat("r",160);}
local orders=[],retired=[],owner=repeat("a",48),template={ID=owner+":"+repeat("b",48),Owner=owner,Revision=1,Price=1,Status="open",Category="special",
 Data={Secret=repeat("z",400)},Source=repeat("s",97),Items=[{Script="scripts/items/weapons/example_sword",ID="weapon.example_sword",Count=1,Variant=0,Roll={}}],Name=repeat("N",100),Icon=repeat("i",160),Details=""};
while(K.pack(template).len()<1536)template.Details+="d";check(K.pack(template).len()==1536,"six maximum descriptors and eight maximum orders are exact");
for(local i=0;i<6;i++){local q=K.copy(template);q.ID=owner+":"+repeat("b",46)+"g"+i;state["Goods"+i]=Stock.bounded(q);}
for(local i=0;i<8;i++){local q=K.copy(template);q.ID=owner+":"+repeat("b",46)+"o"+i;orders.push(q);}
for(local i=0;i<56;i++)retired.push(owner+":"+repeat("b",44)+format("%04d",i));state.StockOrders=K.pack(orders);state.StockFulfilled=K.pack(retired);
C.quoteVerification(state,{ID=max,Name=repeat("Æ",50),Type="location.bandit_camp",X=max,Y=max,Place=repeat("é",80)});
state.Job=max;state.JobTakenVisit=max;state.JobDeadline=max;state.JobKind="verification";state.JobVariant="dated_field_report";
state.JobTarget=max;state.JobTargetName=repeat("Æ",50);state.JobTargetType="location.bandit_camp";state.JobX=max;state.JobY=max;
state.JobTown=max;state.JobTownName=repeat("T",100);state.JobPlace=repeat("é",80);state.JobParty=0;state.RetiredJob=max-1;state.CleanupPending=true;state.BattleJob=0;state.BattleParty=0;state.BattleDay=0;state.ProofDay=0;
local sizes={},maximum=0,largestInstance=null;
foreach(stage in ["spawning","active","proved","entry","won_pending","won_clean","expired_pending","abandoned_pending"]) {
 local s=clone state;s.JobStatus=stage=="spawning" ? "spawning":stage=="won_pending" || stage=="won_clean" ? "won":stage=="expired_pending" ? "expired":stage=="abandoned_pending" ? "abandoned":"active";
 s.ProofResult=["proved","entry","won_pending","won_clean"].find(stage)!=null ? "occupied":"";s.ProofDay=s.ProofResult=="" ? 0:max-1;
 if(stage=="entry"){s.EntryJob=s.Job;s.EntryTown=s.JobTown;s.EntryDay=max-1;}
 if(["won_pending","won_clean","expired_pending","abandoned_pending"].find(stage)!=null)s.RetiredJob=s.Job;
 s.CleanupPending=stage!="won_clean";local encoded=O.Store.encode(s);sizes[stage] <- encoded.len();if(encoded.len()>maximum){maximum=encoded.len();largestInstance=clone s;}
 check(encoded.slice(0,4)=="OE8:" && encoded.len()<=49152,"actual schema8 maximum fits unchanged 48KiB: "+stage);
 check(O.Store.encode(O.Store.decode(encoded))==encoded,"canonical complete roundtrip: "+stage);
 local source=::Fixture.flags(),dest=::Fixture.flags(),stream={Values=[],At=0,
  writeU16=function(v){this.Values.push(v);},writeU8=function(v){this.Values.push(v);},writeI32=function(v){this.Values.push(v);},writeString=function(v){this.Values.push(v);},writeBool=function(v){this.Values.push(v);},
  readU16=function(){return this.Values[this.At++];},readU8=function(){return this.Values[this.At++];},readI32=function(){return this.Values[this.At++];},readString=function(){return this.Values[this.At++];},readBool=function(){return this.Values[this.At++];}};
 source.set("unrelated",7);source.set(O.Store.Key,encoded);source.onSerialize(stream);dest.onDeserialize(stream);
 check(dest.get("unrelated")==7 && O.Store.encode(O.Store.decode(dest.get(O.Store.Key)))==encoded,"actual native tag serialization preserves complete account/unrelated flag: "+stage);
}
foreach(stage in ["awaiting_pickup","collecting","carried","returning","cleanup","blocked","won","abandoned"]) {
 local s=clone state;s.JobKind="collection";s.JobVariant="bonded_wayfinder";s.JobStatus=stage=="blocked" ? "blocked":stage=="won" ? "won":stage=="abandoned" ? "abandoned":"active";
 s.JobTarget=0;s.JobTargetName="";s.JobTargetType="";s.ProofResult="";s.ProofDay=0;s.CollectPlan="carry";
 s.CollectStage=stage=="cleanup" ? "carried":stage=="blocked" ? "returning":stage=="won" || stage=="abandoned" ? "":stage;
 s.CollectIntent=stage=="collecting" ? "collecting":stage=="returning" || stage=="blocked" ? "returning":stage=="cleanup" ? "cleanup":"";
 s.CollectReason=stage=="cleanup" ? "abandoned":"";s.CleanupPending=stage=="cleanup";s.Blocked=stage=="blocked";
 if(stage=="won" || stage=="abandoned")s.RetiredJob=s.Job;
 if(stage=="collecting" || stage=="returning" || stage=="blocked"){s.EntryJob=s.Job;s.EntryTown=stage=="collecting" ? s.CollectTown:s.JobTown;s.EntryDay=max-1;}
 local encoded=O.Store.encode(s);sizes["collection_"+stage] <- encoded.len();if(encoded.len()>maximum){maximum=encoded.len();largestInstance=clone s;}
 check(encoded.len()<=49152 && O.Store.encode(O.Store.decode(encoded))==encoded,"simultaneous schema8 collection/thread/order/report bounds roundtrip: "+stage);
}
local bad=clone state;bad.JobStatus="active";bad.VerificationName=repeat("x",101);rejects(function(){O.Store.encode(bad);},"quote name max+1 refused before native I/O");
bad=clone state;bad.JobStatus="active";bad.VerificationPlace=repeat("x",161);rejects(function(){O.Store.encode(bad);},"quote place max+1 refused");
bad=clone state;bad.JobStatus="active";bad.JobTargetName="\xc0\x80";rejects(function(){O.Store.encode(bad);},"noncanonical UTF8 target identity refused");
bad=clone state;bad.JobStatus="active";bad.ProofDay=1;rejects(function(){O.Store.encode(bad);},"orphan occupied proof refused");
local oldLimit=O.Store.MaximumBytes;O.Store.MaximumBytes=maximum-1;rejects(function(){O.Store.encode(largestInstance);},"production encoder refuses complete envelope beyond its actual byte cap");O.Store.MaximumBytes=oldLimit;
check(oldLimit==49152 && Stock.Limits.Orders==8 && Stock.Limits.Fulfilled==64 && state.ReceiptCount==8 && state.ReportCount==4,"all final production caps unchanged");
// Independent loose upper bound from every final default field and its actual
// validator/enum/catalogue bound; combinations need not be reachable together.
local upper=4;
foreach(k,v in C.defaults()) {
 local n=typeof v=="bool" ? 1:typeof v=="integer" ? 10:C.fieldLimit(k);
 if(typeof v=="string") {
  if(k=="JobKind")n=12;else if(k=="JobStatus")n=9;else if(k=="RecoveryVariant")n=18;else if(k=="DispatchVariant")n=16;else if(k=="JobVariant")n=18;
  else if(k=="ProofResult")n=8;else if(k=="VerificationType" || k=="JobTargetType")n=20;
  else if(k=="VerificationName" || k=="JobTargetName" || k=="JobTownName" || k=="DispatchName")n=100;else if(k=="VerificationPlace")n=160;
  else if(k.find("O")==0 && k.find("_")!=null) {local suffix=k.slice(k.find("_")+1);if(suffix=="Kind")n=6;else if(suffix=="Status")n=11;else if(suffix=="Category")n=6;else if(suffix=="Name")n=100;else if(suffix=="ScriptA" || suffix=="ScriptB")n=longest.len();}
  else if(k.find("R")==0 && k.find("_Reason")!=null)n=160;
  else if(k.find("P")==0 && k.find("_")!=null) {local suffix=k.slice(k.find("_")+1);if(suffix=="Kind")n=6;else if(suffix=="Category")n=6;else if(suffix=="Name")n=100;else if(suffix=="Place")n=160;}
 }
 upper+=n.tostring().len()+1+n;
}
check(upper<=49152 && maximum<=upper,"all final field bounds fit unchanged account cap independently of measured fixtures");
foreach(stage,size in sizes)print("STORAGE07_BYTES "+stage+" "+size+"\n");
print("STORAGE07_LOOSE_UPPER "+upper+" / "+oldLimit+"\n");
print("STORAGE07 PASS "+::Checks+" checks; maximum final schema8 admitted conservative envelope "+maximum+" / "+oldLimit+" bytes; native typed-stream framing is an explicit engine edge\n");
