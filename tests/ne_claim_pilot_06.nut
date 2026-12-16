// Exchange-side contract pilot only. No NE producer, story, or reward is shipped here.
if(!("ROOT" in getroottable()))::ROOT <- vargv[0];
if(!("REFERENCE" in getroottable()))::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/stock_fixture_05.nut");
local O=::OldExchangeRuntime,F=::Fixture,B=::RefitFixture,S=O.Stock,C=O.Core;
::Checks=0;
function check(value,label){if(!value)throw "NE CLAIM PILOT06 FAIL: "+label;::Checks++;}
local script="scripts/items/misc/oe_example_sealed_compass";
dofile(ROOT+"/modder/examples/orders/"+script+".nut");
B.Prototypes[script] <- ::oe_example_sealed_compass;
local hash=++B.NextHash;B.Scripts[hash] <- script;B.Hashes[script] <- hash;
check(S.registerProvider("mod_ne_claim_fixture",{Name="NE claim contract fixture",Version="0.6.0"}).OK,"separate fixture provider");
local id="mod_ne_claim_fixture:survey_ledger",source="accepted_survey_recovery";
check(S.registerOffer(id,{Channel="order",Limit="company_once",Category="special",Price=0,Free=true,MinDay=0,
    Items=[{Script=script,ID="misc.oe_example_sealed_compass",Count=1}],Configure=function(item,data){item.configure(data);}}).OK,"earned entitlement is free and finite");
local restricted="mod_ne_claim_fixture:wayfinder_only";
check(S.registerOffer(restricted,{Channel="order",Limit="company_once",Category="tool",Price=1,MinDay=0,Brokers=["wayfinder"],DLC=["Unhold"],
    Items=[{Script="scripts/items/accessory/bandage_item",ID="accessory.bandage",Count=1}]}).OK,"fixture order may restrict broker and DLC");
// Before first contact, the company can own a reservation without seeing a broker.
O.Epoch++;O.Ready=false;::World.Flags=F.flags();O.Store.initialize("pilot new company","c3-7");
check(S.publishOrder(id,source,{Chapter=1,Hidden="accepted outcome proof"}).OK,"publication works before first contact");
check(S.getOrderStatus(id).Status=="waiting_for_contact" && !C.active(O.Store.capture().State,F.Day),"reservation waits for contact rather than supplying a meeting");
local before=O.Store.capture().Raw,r=F.request();r.Channel <- "order";r.Index=id;
check(!O.Service.purchase(r).OK && O.Store.capture().Raw==before && F.slots()==80,"uncontacted company cannot collect");
check(S.publishOrder(id,source,{Hidden="accepted outcome proof",Chapter=1}).Code=="already_published","same accepted outcome is idempotent");
check(!S.publishOrder(id,"other branch",{Chapter=2}).OK,"another branch cannot replace entitlement");
local c=O.Store.capture();C.intro(c.State,10,true);C.open(c.State,13,7,"Feld",100,8,"Hohen");O.Store.save(c,c.State);
check(S.view(O.Store.capture().State,F).Orders[0].CanBuy,"first later valid meeting exposes exact reservation");
check(O.Codec.pack(S.view(O.Store.capture().State,F)).find("accepted outcome proof")==null,"private outcome proof is absent from UI");
F.Near=false;r=F.request();r.Channel <- "order";r.Index=id;before=O.Store.capture().Raw;
check(!O.Service.purchase(r).OK && O.Store.capture().Raw==before,"account view away from broker cannot deliver");
F.Near=true;F.Stash=F.stash(0);r=F.request();r.Channel <- "order";r.Index=id;
check(!O.Service.purchase(r).OK && S.getOrderStatus(id).Status=="available","full stash preserves entitlement");
F.Stash=F.stash(80);local checkpoint=O.Store.capture().Raw,balance=O.Store.capture().State.Balance,receipts=O.Store.capture().State.ReceiptCount;
r=F.request();r.Channel <- "order";r.Index=id;
check(O.Service.purchase(r).OK && S.getOrderStatus(id).Status=="purchased","broker collects entitlement through production service");
check(O.Store.capture().State.Balance==balance && O.Store.capture().State.ReceiptCount==receipts,"earned collection charges no Tallies or zero receipt");
check(F.slots()==79 && F.Stash.m.Items[0].getFlags().get("mod_exchange_order_example.Chapter")==1,"configured fixture object delivered exactly once");
check(!O.Service.purchase(r).OK && S.publishOrder(id,source,{Chapter=1}).Code=="purchased","collection cannot repeat by callback or publication");
O.Epoch++;::World.Flags.set(O.Store.Key,checkpoint);F.Stash=F.stash(80);O.Store.load();
check(S.getOrderStatus(id).Status=="available" && F.slots()==80,"rollback restores precollection account and fixture stash");
S.Definitions[id].Revision++;
check(S.getOrderStatus(id).Status=="provider_unavailable" && !S.view(O.Store.capture().State,F).Orders[0].CanBuy,"revised provider cannot substitute quoted goods");
delete S.Definitions[id];
check(S.getOrderStatus(id).Status=="provider_unavailable" && O.Store.capture().State.Balance==balance,"absent provider retains unpaid reservation");
check(S.getCapabilities().APIVersion==1 && S.getCapabilities().SaveSchema==8,"public stock API remains one with fresh schema eight");

F.reset(80);check(S.publishOrder(restricted,"test").OK,"publish a restricted order");
local row=O.Service.view().Orders[0],refused=F.request();
refused.Channel <- "order";refused.Index=restricted;
check(!row.CanBuy && row.Reason.find("Wayfinder")!=null && O.Service.purchase(refused).Message==row.Reason,"wrong broker matches display refusal");
c=O.Store.capture();F.Day=31;C.open(c.State,31,7,"Feld",100,8,"Hohen");O.Store.save(c,c.State);
::Const.DLC.Unhold=false;row=O.Service.view().Orders[0];refused=F.request();refused.Channel <- "order";refused.Index=restricted;
check(!row.CanBuy && row.Reason.find("downloadable content")!=null && O.Service.purchase(refused).Message==row.Reason,"missing DLC matches display refusal");
::Const.DLC.Unhold=true;
local day=F.day;
F.day=function(){F.reset(80);return 31;};
local stale=S.getOrderStatus(restricted);
F.day=day;
check(stale.Code=="no_campaign" && stale.Status=="locked" && S.getOrderStatus(restricted).Status=="locked","day callback cannot return a previous campaign's order");
print("NE CLAIM PILOT06 PASS "+::Checks+" checks; Exchange-side synthetic contract only, actual NE producer not certified\n");
