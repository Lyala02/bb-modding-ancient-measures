::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
foreach(file in ["codec","stock","stock_market"])dofile(ROOT+"/mod/old_exchange/"+file+".nut");
local O=::OldExchangeRuntime,F=::Fixture,S=O.Stock,C=O.Codec;
::Checks <- 0;
function check(value,label){if(!value)throw "RELEASE05 FAIL: "+label;::Checks++;}
function rejects(fn,label){local caught=false;try{fn();}catch(e){caught=true;}check(caught,label);}
O.warn <- function(message){};
foreach(value in [null,true,false,0,-2147483647,2147483647,0.35,"caf\xc3\xa9",[1,"x",false],{z=3,a=["x",{b=false}]}])
    check(C.pack(C.unpack(C.pack(value)))==C.pack(value),"canonical typed roundtrip");
foreach(raw in ["", "s01:a", "i2:01", "b1:2", "a4:s2:a", "t16:s1:as1:bs1:as1:c", "n1:x", "f3:nan", "s0:extra"])
    rejects(function(){C.unpack(raw);},"malformed envelope");
rejects(function(){C.pack({Fn=function(){}});},"functions never serialize");
foreach(text in ["a"+format("%c",0)+"b","\xc0\x80","\xed\xa0\x80","\xf4\x90\x80\x80","\xe2\x82"])
    rejects(function(){C.pack(text);},"NUL/invalid UTF-8 cannot enter campaign strings");
check(S.registerProvider("mod_example",{Name="Example",Version="1.0"}).OK,"provider registration");
check(!S.registerProvider("mod_example",{Name="Replacement",Version="2"}).OK,"owner conflict refusal");
local definition={Category="weapon",Items=[{Script="scripts/items/weapons/example_sword",ID="weapon.example_sword",Count=1}]};
check(S.registerOffer("mod_example:sword",definition).OK,"simple rotating definition");
definition.Items[0].Count=8;check(S.Definitions["mod_example:sword"].Items[0].Count==1,"definition detached from caller");
check(!S.registerOffer("mod_example:sword",definition).OK,"definition conflict refusal");
check(!S.registerOffer("missing:sword",definition).OK,"unregistered owner refused");
local bad={Items=[{Script="scripts/items/../bad",ID="bad",Count=1}]};check(!S.registerOffer("mod_example:bad",bad).OK,"traversal refused");
foreach(k in ["Category","Price","Revision","Weight","DLC","Configure","Free","Limit"]) {
    local d={Items=[{Script="scripts/items/weapons/example_sword",ID="weapon.example_sword",Count=1}]};d[k] <- {};
    check(!S.registerOffer("mod_example:bad_"+k.tolower(),d).OK,"typed registration field "+k);
}
local order={Channel="order",Limit="company_once",Category="special",Price=0,Free=true,MinDay=0,
    Items=[{Script="scripts/items/weapons/example_sword",ID="weapon.example_sword",Count=1}],
    Configure=function(item,data){item.Config=::OldExchangeRuntime.Codec.copy(data);}};
check(S.registerOffer("mod_example:free_claim",order).OK,"explicit free finite order");
order.Price=2;order.Free=false;check(S.registerOffer("mod_example:paid_claim",order).OK,"paid finite order");
local metadata=S.listDefinitions();metadata[0].Price=999;check(S.Definitions["mod_example:sword"].Price==1,"metadata detached");
F.stockDLC <- function(){return {Unhold=true,Wildmen=true,Desert=true,Lindwurm=true};};F.stockRenown <- function(){return 0;};
F.stockText <- function(text,limit){return text;};F.stockDetails <- function(item){return "A fixed item.";};
F.stockCreate <- function(script) {
    local item=this.createItem(script);item.Config <- {};item.getID <- function(){return "weapon.example_sword";};
    item.getName <- function(){return "Example sword";};item.getIcon <- function(){return "weapons/melee/sword_02_70x70.png";};
    item.getVariant <- function(){return 0;};item.isConsumed <- function(){return false;};return item;
};
F.stockRoll <- function(item,adapter){return {};};
F.stockRestore <- function(item,spec,adapter){if(item.getID()!=spec.ID)throw "Mismatch";};
F.stockMatches <- function(item,spec,adapter){return item.getID()==spec.ID && item.Condition==1;};
F.reset();
check(S.publishOrder("mod_example:free_claim","chapter",{Chapter=3,Hidden="secret"}).OK,"free order prepared");
check(S.publishOrder("mod_example:free_claim","chapter",{Hidden="secret",Chapter=3}).Code=="already_published","canonical publication idempotent");
check(!S.publishOrder("mod_example:free_claim","other",{Chapter=3}).OK,"conflicting pending order refused");
local state=O.Store.capture().State,view=S.view(state,F);
check(view.Orders.len()==1 && !("Data" in view.Orders[0]) && !("Source" in view.Orders[0]) && C.pack(view).find("secret")==null,"provider payload hidden from frontend");
check(view.Orders[0].Text=="" && view.Orders[0].Details.len()>0,"item inspection keeps authored details without generic reservation prose");
local checkpoint=::World.Flags.get(O.Store.Key),r=F.request();r.Channel <- "order";r.Index="mod_example:free_claim";
check(S.purchase(r).OK,"free order uses guarded settlement");
state=O.Store.capture().State;check(state.Balance==3 && state.Spent==0 && state.ReceiptCount==1 && S.getOrderStatus(r.Index).Status=="purchased","free claim has no financial receipt");
check(F.slots()==9 && F.Stash.m.Items[0].Config.Hidden=="secret","configured exact item delivered");
check(!S.purchase(r).OK && S.publishOrder(r.Index,"again",{}).Code=="purchased" && F.slots()==9,"finite claim cannot duplicate");
O.Epoch++;::World.Flags.set(O.Store.Key,checkpoint);O.Store.load();
check(S.getOrderStatus(r.Index).Status=="available" && O.Store.capture().State.StockFulfilled=="a0:","rollback restores claim timeline");
F.reset(0);check(S.publishOrder("mod_example:paid_claim","story",{}).OK,"full stash permits reservation");
r=F.request();r.Channel <- "order";r.Index="mod_example:paid_claim";
check(!S.purchase(r).OK && O.Store.capture().State.Balance==3,"full stash refuses payment");
F.reset();S.publishOrder("mod_example:paid_claim","story",{});r=F.request();r.Channel <- "order";r.Index="mod_example:paid_claim";
F.BeforeInsert=true;F.InsertFailure=1;check(!S.purchase(r).OK && O.Store.capture().State.Balance==3 && F.slots()==10,"pre-insert fault restores exact wallet and stash");
r=F.request();r.Channel <- "order";r.Index="mod_example:paid_claim";F.BeforeInsert=false;F.InsertFailure=2;
check(S.purchase(r).OK && O.Store.capture().State.Balance==1,"post-insert callback commits verified delivery once");
check(S.Frozen && !S.registerProvider("late",{Name="Late",Version="1"}).OK,"registry frozen before world preparation");
// Measure the simultaneously allowed account, not just an empty campaign.
function repeated(text,count){local out="";for(local i=0;i<count;i++)out+=text;return out;}
F.reset();state=O.Store.capture().State;state.Visit=8;state.Notice=repeated("n",512);state.JobPlace=repeated("p",512);
foreach(i in [0,1,2]) {state["O"+i+"_Details"]=repeated("d",2048);state["O"+i+"_Text"]=repeated("t",512);state["O"+i+"_Icon"]=repeated("i",512);state["O"+i+"_Name"]=repeated("N",100);}
state.ReportCount=4;for(local i=0;i<4;i++)foreach(k,v in {Visit=8-i,Target=100,Kind="survey",Category="",Name=repeated("r",100),Day=100,Place=repeated("p",160)})state["P"+i+"_"+k]=v;
state.ReceiptCount=8;for(local i=0;i<8;i++){state["R"+i+"_Amount"]=1;state["R"+i+"_Reason"]=repeated("r",160);}
local largeOrders=[],retired=[],owner=repeated("a",48);
local template={ID=owner+":"+repeated("b",48),Owner=owner,Revision=1,Price=1,Status="open",Category="special",Data={Secret=repeated("z",400)},Source=repeated("s",97),Items=[{Script="scripts/items/weapons/example_sword",ID="weapon.example_sword",Count=1,Variant=0,Roll={}}],Name=repeated("N",100),Icon=repeated("i",160),Details=""};
while(C.pack(template).len()<1536)template.Details+="d";
check(C.pack(template).len()==1536,"exact descriptor cap has reachable valid shape");
for(local i=0;i<6;i++){local q=C.copy(template);q.ID=owner+":"+repeated("b",46)+"g"+i;state["Goods"+i]=S.bounded(q);}
for(local i=0;i<8;i++){local q=C.copy(template);q.ID=owner+":"+repeated("b",46)+"o"+i;largeOrders.push(q);}
for(local i=0;i<56;i++)retired.push(owner+":"+repeated("b",44)+format("%04d",i));
state.StockOrders=C.pack(largeOrders);state.StockFulfilled=C.pack(retired);
local envelope=O.Store.encode(state);
check(envelope.len()>32768 && envelope.len()<O.Store.MaximumBytes,"48 KiB envelope covers all allowed quotes/retirements and legacy report/receipt bounds");
check(O.Store.encode(O.Store.decode(envelope))==envelope,"full account canonical same-build roundtrip");
largeOrders.push(C.copy(template));state.StockOrders=C.pack(largeOrders);rejects(function(){O.Store.encode(state);},"ninth order refused before save");
// A missing provider/revision disables its old quote without destroying the wallet or data.
state=O.Store.decode(envelope);view=S.view(state,F);check(!view.Goods[0].CanBuy && view.Goods[0].Reason.find("provider")!=null,"missing provider unsold data preserved");
print("RELEASE05 PASS "+::Checks+" checks; maximum admitted envelope "+envelope.len()+" bytes; typed registry/quotes/orders against production controller and native tag/stash scripts\n");
