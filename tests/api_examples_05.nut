if(!("ROOT" in getroottable()))::ROOT <- vargv[0];
if(!("REFERENCE" in getroottable()))::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/stock_fixture_05.nut");
local O=::OldExchangeRuntime,F=::Fixture,B=::RefitFixture,S=O.Stock;
::Checks=0;
::Const.UI <- {Color={NegativeValue="red",PositiveValue="green",DamageValue="yellow"}};
::Hooks <- {register=function(id,version,name){return {
    require=function(...){check(vargv.len()==2 && vargv[0]=="mod_modern_hooks >= 0.6.0" && vargv[1]=="mod_msu >= 1.9.0","examples have frameworks-only dependencies");},
    queue=function(order,callback){check(order==">mod_old_exchange","normal optional relative queue edge");callback();}
};}};
local mods=[
    "armory/scripts/!mods_preload/mod_exchange_armory_example.nut",
    "orders/scripts/!mods_preload/mod_exchange_order_example.nut",
    "handaxe/scripts/!mods_preload/mod_tallies_handaxe_example.nut"
];
local definitions=S.Definitions.len(),constructed=B.ConstructCalls,world=::World;
::World={};
foreach(path in mods)dofile(ROOT+"/modder/examples/"+path);
check(S.Definitions.len()==definitions && B.ConstructCalls==constructed
    && !("TalliesHandaxeExample" in ::getroottable()),"optional examples load with no Exchange facade, no World, no constructors");
::OldExchange <- {Stock={APIVersion=1}};
foreach(method in ["registerProvider","registerOffer","getCapabilities","listDefinitions","publishOrder","getOrderStatus","getAccessState"])
    ::OldExchange.Stock[method] <- S[method].bindenv(S);
foreach(path in mods)dofile(ROOT+"/modder/examples/"+path);
check(S.Definitions.len()==definitions+3 && B.ConstructCalls==constructed,"real example registration uses facade only before World exists");
::World=world;
foreach(row in [["native","scripts/items/weapons/hand_axe"],["armory","scripts/items/weapons/oe_example_field_axe"],["orders","scripts/items/misc/oe_example_sealed_compass"]]) {
    local path=row[1];dofile(row[0]=="native" ? REFERENCE+"/vanilla/"+path+".nut":ROOT+"/modder/examples/"+row[0]+"/"+path+".nut");
    B.Prototypes[path] <- getroottable()[split(path,"/").top()];local hash=++B.NextHash;B.Scripts[hash] <- path;B.Hashes[path] <- hash;
}
local facade=::OldExchange.Stock;
local future={Channel="order",Limit="company_once",Category="special",Price=0,Free=true,MinDay=31,
    Items=[{Script="scripts/items/misc/oe_example_sealed_compass",ID="misc.oe_example_sealed_compass",Count=1}],
    Configure=function(item,data){item.configure(data);}};
check(facade.registerOffer("mod_exchange_order_example:future",future).OK,"future free configured order registered");
::ReentryRefused <- false;local fault=clone future;fault.MinDay=0;
fault.Configure=function(item,data){::ReentryRefused=::OldExchange.Stock.publishOrder("mod_exchange_order_example:future","nested",{Chapter=1}).Code=="busy";item.configure(data);};
check(facade.registerOffer("mod_exchange_order_example:reentry",fault).OK,"reentrant callback fixture registered");
F.reset(80);F.stockDetails=O.Native.stockDetails.bindenv(O.Native);
check(facade.publishOrder("mod_exchange_order_example:sealed_compass","chapter_three",{Chapter=3,Hidden="private source \xc3\xa9"}).OK,"public configured story order prepared");
local state=O.Store.capture().State,view=S.view(state,F);
check(O.Codec.pack(view).find("private source")==null,"real provider tooltip/projection conceals private flags/payload");
local r=F.request();r.Channel <- "order";r.Index="mod_exchange_order_example:sealed_compass";
check(O.Service.purchase(r).OK && facade.getOrderStatus(r.Index).Status=="purchased","public order uses same production service controller");
local item=F.Stash.m.Items[0],restored=B.unpack(B.pack(item));
check(restored.getFlags().get("mod_exchange_order_example.Chapter")==3 && restored.getFlags().get("mod_exchange_order_example.Hidden")=="private source \xc3\xa9","provider owns real native flag serialization, including UTF-8");
check(O.Store.capture().State.Balance==1 && !O.Service.purchase(r).OK,"paid provider collection charges once");
F.reset(80);
local handaxe="mod_tallies_handaxe_example:handaxe",delivery=::TalliesHandaxeExample;
check(facade.getOrderStatus(handaxe).Status=="locked" && F.slots()==80,"handaxe registration does not publish or deliver");
local publication=delivery.recordCompletedDelivery();
check(publication.Code=="published","handaxe reserves after delivery: "+publication.Code+" "+publication.Field);
check(delivery.recordCompletedDelivery().Code=="already_published","handaxe reserves once");
check(O.Store.capture().State.Balance==3 && F.slots()==80,"handaxe reservation neither charges nor delivers");
r=F.request();r.Channel <- "order";r.Index=handaxe;
check(O.Service.purchase(r).OK && O.Store.capture().State.Balance==2 && F.slots()==79
    && F.Stash.m.Items[0].getID()=="weapon.hand_axe","one Tally collects exactly one vanilla Handaxe");
check(delivery.recordCompletedDelivery().Code=="purchased" && !O.Service.purchase(r).OK
    && O.Store.capture().State.Balance==2 && F.slots()==79,"handaxe remains fulfilled after a repeated delivery call");
F.reset(80);check(facade.publishOrder("mod_exchange_order_example:future","early",{Chapter=2}).OK,"future claim can wait for its day gate");
r=F.request();r.Channel <- "order";r.Index="mod_exchange_order_example:future";
local raw=O.Store.capture().Raw;
check(facade.getOrderStatus(r.Index).Status=="locked" && !O.Service.purchase(r).OK && O.Store.capture().Raw==raw,"early attempt preserves reserved quote and account");
local c=O.Store.capture();F.Day=31;O.Core.open(c.State,31,7,"Feld",100,8,"Hohen");O.Store.save(c,c.State);r=F.request();r.Channel <- "order";r.Index="mod_exchange_order_example:future";
check(O.Service.purchase(r).OK && O.Store.capture().State.Balance==3,"future free claim becomes collectable without a wallet receipt");
F.reset(80);check(facade.publishOrder("mod_exchange_order_example:reentry","outer",{Chapter=1}).OK && ::ReentryRefused,"configuration cannot reenter public publishing");
local id="mod_exchange_order_example:reentry",before=O.Store.capture().State.Balance;
S.Definitions[id].Revision++;
check(facade.getOrderStatus(id).Status=="provider_unavailable" && !S.view(O.Store.capture().State,F).Orders[0].CanBuy && O.Store.capture().State.Balance==before,"revision mismatch preserves and disables the quoted order");
print("API EXAMPLES05 PASS "+::Checks+" checks; actual standalone example files, public facade, native item flags with explicit engine stand-ins\n");
