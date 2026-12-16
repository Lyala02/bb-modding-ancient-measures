::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/stock_fixture_05.nut");
local O=::OldExchangeRuntime,F=::Fixture,B=::RefitFixture,S=O.Stock,N=O.Native;
check(S.Definitions.len()==36,"all 24 owned designs and 12 native offers register through one API");
foreach(metadata in S.listDefinitions()) {
    local d=S.Definitions[metadata.ID],state=O.Store.capture().State;F.Day=90;
    local q=S.prepare(d,state,F),raw=S.bounded(q);
    check(raw.len()<=1536 && q.Items.len()==d.Items.len(),"bounded real native quote "+d.ID);
    foreach(spec in q.Items) {
        // Force an opposite native RNG outcome before restoring the quoted named roll.
        B.HighRoll=true;local item=F.stockCreate(spec.Script);B.HighRoll=false;
        F.stockRestore(item,spec,d.Adapter);check(F.stockMatches(item,spec,d.Adapter),"exact native reconstruction "+d.ID);
        local restored=B.unpack(B.pack(item));
        check(F.stockMatches(restored,spec,d.Adapter),"native serialized quoted identity/roll "+d.ID);
    }
}
local seen={},previous="";
for(local visit=1;visit<=30;visit++) {
    local c=O.Store.capture(),s=c.State;F.Day=13+(visit-1)*18;
    if(visit>1)O.Core.open(s,F.Day,7,"Feld",100,8,"Hohen");
    S.prepareVisit(s,F);O.Store.save(c,s);local ids={},affordable=0;
    for(local i=0;i<6;i++) {
        local q=S.quote(s["Goods"+i]);check(q!=null && !(q.ID in ids),"six distinct saved goods at visit "+visit);
        ids[q.ID] <- true;seen[q.ID] <- true;if(q.Price<=3)affordable++;
        if(i==0){check(q.ID!=previous && S.Definitions[q.ID].Group!="ranged","primary melee pattern changes between visits");previous=q.ID;}
    }
    check(affordable>=2,"two claims affordable from initial three Tallies");
}
check(seen.len()>=20,"rotation exercises varied patterns instead of a fixed six-item shop");

::Const.UI <- {Color={NegativeValue="red",PositiveValue="green",DamageValue="yellow"}};
foreach(row in [["close_cast_net","4 Action Points, 20 base Fatigue"],["quick_smoke_pot","5 Action Points, 15 base Fatigue"]]) {
    local tool=B.make("scripts/items/tools/oe_"+row[0]);
    tool.getValueString <- function(){return "Fixture excludes commerce UI.";};
    local details=N.stockDetails(tool);
    check(details.find(row[1])!=null && details.find("reduced by -15")==null,"Goods inspection retains action cost and unambiguous net wording "+row[0]);
}
F.reset(80);local c=O.Store.capture();F.Day=90;O.Core.open(c.State,90,7,"Feld",100,8,"Hohen");
local famed=S.Definitions["mod_old_exchange:famed_sword"],quote=S.prepare(famed,c.State,F);
c.State.Goods0=S.bounded(quote);O.Core.add(c.State,8);O.Store.save(c,c.State);
local r=F.request();r.Channel <- "goods";r.Index=0;check(S.purchase(r).OK,"real native famed delivery through guarded controller");
check(O.Store.capture().State.Balance==4 && F.Stash.m.Items[0].getName()==quote.Name,"named quote and exact seven-Tally payment settled together");

F.reset(80);
c=O.Store.capture();c.State.Goods0=S.bounded(S.prepare(S.Definitions["mod_old_exchange:couriers_supplies"],c.State,F));O.Store.save(c,c.State);
local insert=F.insert,duplicated=false,prior=O.Store.capture().State;
F.insert=function(delivery,item) {
    insert.call(this,delivery,item);
    if(!duplicated){duplicated=true;delivery.Stash.add(item);}
};
r=F.request();r.Channel <- "goods";r.Index=0;
check(!S.purchase(r).OK,"extra copy of exact delivered reference is not accepted as a completed delivery");
local blocked=O.Store.capture().State;
check(blocked.Blocked && S.quote(blocked.Goods0).Status=="blocked" && blocked.Balance==prior.Balance
    && blocked.ReceiptCount==prior.ReceiptCount && F.Stash.m.Items[0]==F.Stash.m.Items[1],
    "duplicate callback quarantines inventory without a fee, receipt or guessed rollback");
print("STOCK NATIVE05 PASS "+::Checks+" checks; native classes and serializers with explicit engine/RNG/tooltip stand-ins\n");
