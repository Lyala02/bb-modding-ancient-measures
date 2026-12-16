// Production state/controller and native getters; engine geometry and callbacks are explicit fakes.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;
function check(v,name){::Checks++;if(!v)throw "0.3 FAIL: "+name;}
function rejects(fn,name){local bad=false;try{fn();}catch(e){bad=true;}check(bad,name);}
function readText(path){local f=file(path,"rb"),b=f.readblob(f.len()),s="";f.close();for(local i=0;i<b.len();i++)s+=format("%c",b[i]);return s;}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store;
function cacheVisit() {
    local O=::OldExchangeRuntime,F=::Fixture;F.reset();local c=O.Store.capture();
    foreach(day in [31,49]){F.Day=day;O.Core.open(c.State,day,7,"Feld",100,8,"Hohen");}
    O.Catalogue.cache(c.State,100,"shield");O.Store.save(c,c.State);return c.State;
}
cacheVisit();local c=S.capture(),s=c.State,raw=S.encode(s);
foreach(prefix in ["OE1:","OE2:","OE3:"]) {
    ::World.Flags.set(S.Key,prefix+raw.slice(4));
    rejects(function(){S.load();},"old schema rejected");
    check(!O.Ready && ::World.Flags.get(S.Key)==prefix+raw.slice(4),"unsupported wallet preserved and disabled");
}
::World.Flags.set(S.Key,raw);S.load();
check(s.Schema==8 && s.O0_Kind=="cache" && s.O0_Price==3,"schema and frozen cache price");
local view=O.Service.view();check(view.Offers[0].Name=="Verified Cache Lead" && view.Reports.len()==0,"unpaid lead has no report");
foreach(k in ["Target","Place","Entity","Category"])check(!(k in view.Offers[0]),"private target metadata absent from offer");
F.Stash=F.stash(0);local beforeJob=s.Job,request=F.request();
check(O.Service.purchase(request).OK,"three-Tally cache purchase with full stash");
s=S.capture().State;
check(s.Balance==0 && s.Spent==3 && s.O0_Status=="sold" && s.ReportCount==1 && F.RevealCount==1,"report, payment and discovery once");
check(s.P0_Kind=="cache" && s.P0_Category=="shield" && s.P0_Target==100 && s.P0_Day==49,"dated report owns declared source/category");
check(s.Job==beforeJob && s.JobTakenVisit==0 && F.slots()==0,"information consumes no job or inventory");
check(!O.Service.purchase(request).OK && S.capture().State.ReportCount==1,"duplicate cannot append or charge");
F.Near=false;F.Day=54;view=O.Service.view();view.Reports[0].Name="changed";
check(view.Visible && !view.Trade && S.capture().State.P0_Name=="Robbers' Hollow","detached reports survive travel and expiry");
local record=S.capture().State.P0_Name;F.Targets.clear();view=O.Service.view();
check(view.Reports[0].Name==record,"archive reads no current camp");
O.Epoch++;S.load();check(S.capture().State.P0_Target==100,"committed report reloads with wallet");
::World.Flags.set(S.Key,raw);O.Epoch++;S.load();F.Targets[100] <- false;F.Day=49;F.Near=true;
check(S.capture().State.ReportCount==0 && S.capture().State.Balance==3 && O.Service.purchase(F.request()).OK,"old checkpoint restores unpaid timeline together");

// Ordinary surveys share the same archive; eviction is display cleanup only.
F.reset();check(O.Service.purchase(F.request()).OK && S.capture().State.P0_Category=="","ordinary survey report has no named claim");
for(local i=0;i<30;i++) {
    c=S.capture();F.Day=c.State.NextVisit;C.open(c.State,F.Day,7,"Feld",100,8,"Hohen");
    C.add(c.State,3,F.Day,"fixture work");S.save(c,c.State);F.Targets[100]=false;
    check(O.Service.purchase(F.request()).OK,"recurring report purchase");
}
s=S.capture().State;
check(s.ReportCount==4 && s.P0_Visit==31 && s.P3_Visit==28 && s.ReceiptCount==8,"four ordered reports and eight independent receipts");
rejects(function(){C.recordReport(s,C.reportAt(s,0));},"eviction never reopens current report identity");
local bad=clone s;bad.P0_Category="myth";rejects(function(){S.encode(bad);},"unknown category rejected");
bad=clone s;bad.P0_Visit=0;rejects(function(){S.encode(bad);},"invalid report source rejected");
bad=clone s;bad.ReportCount=3;rejects(function(){S.encode(bad);},"unused archive slots cannot carry orphan data");
bad=clone s;bad.O0_Category="shield";rejects(function(){S.encode(bad);},"survey cannot claim named loot");
bad=clone s;bad.P0_Name="";for(local i=0;i<101;i++)bad.P0_Name+="n";rejects(function(){S.encode(bad);},"report name bounded");
bad=clone s;bad.P0_Place="";for(local i=0;i<161;i++)bad.P0_Place+="p";rejects(function(){S.encode(bad);},"report place bounded");
bad=clone s;
for(local i=0;i<3;i++){bad["O"+i+"_Details"]="";for(local j=0;j<2048;j++)bad["O"+i+"_Details"]+="x";}
for(local i=0;i<4;i++){bad["P"+i+"_Name"]="";bad["P"+i+"_Place"]="";for(local j=0;j<100;j++)bad["P"+i+"_Name"]+="n";for(local j=0;j<160;j++)bad["P"+i+"_Place"]+="p";}
local largest=S.encode(bad).len();check(largest<S.MaximumBytes && S.decode(S.encode(bad)).ReportCount==4,"maximum details, reports and receipts roundtrip below 16 KiB");

// Changes before native effects leave the row unpaid; changes after reveal block replay.
local originalValid=F.validInformation,originalReveal=F.reveal,originalInfo=F.reportInfo;
cacheVisit();local calls=0;
F.validInformation=function(s,i,info=null,delivered=false){calls++;return calls<2;};
check(!O.Service.purchase(F.request()).OK && S.capture().State.Balance==3 && F.RevealCount==0,"revalidate after report snapshot before pending");F.validInformation=originalValid;
check(S.capture().State.O0_Status=="unavailable" && !O.Service.purchase(F.request()).OK,"withdrawn lead cannot reopen when evidence returns");
cacheVisit();F.reportInfo=function(s,i){return {Name="",Place="invalid report"};};
check(!O.Service.purchase(F.request()).OK && S.capture().State.O0_Status=="unavailable" && S.capture().State.Balance==3,"invalid native text fails before effects with an unavailable reason");F.reportInfo=originalInfo;
cacheVisit();F.reportInfo=function(s,i){::Fixture.Day=54;return originalInfo.call(this,s,i);};
check(!O.Service.purchase(F.request()).OK && S.capture().State.O0_Status=="open","expired snapshot creates no pending purchase");F.reportInfo=originalInfo;
cacheVisit();F.validInformation=function(s,i,info=null,delivered=false){return !delivered && originalValid.call(this,s,i,info,delivered);};
check(!O.Service.purchase(F.request()).OK && S.capture().State.Blocked && S.capture().State.Balance==3 && S.capture().State.ReportCount==0,"ambiguous post-reveal evidence blocks without charge or report");F.validInformation=originalValid;
cacheVisit();F.RevealFailure=true;F.RevealAfter=true;
check(O.Service.purchase(F.request()).OK && S.capture().State.ReportCount==1,"verified delivery after callback throw commits once");
cacheVisit();F.RevealPartial=true;
check(!O.Service.purchase(F.request()).OK && S.capture().State.Blocked && S.capture().State.ReportCount==0,"partial fog cannot produce a purchased report");
cacheVisit();F.reportInfo=function(s,i){local info=originalInfo.call(this,s,i);O.Epoch++;::World.Flags=F.flags();O.Ready=false;S.initialize("other company","c3-7");return info;};
check(!O.Service.purchase(F.request()).OK && S.capture().State.Balance==0 && S.capture().State.ReportCount==0 && F.RevealCount==0,"company switch during snapshot cannot reveal or charge another company");F.reportInfo=originalInfo;
cacheVisit();F.reveal=function(id,proof=null){originalReveal.call(this,id,proof);O.Epoch++;::World.Flags=F.flags();O.Ready=false;S.initialize("other company","c3-7");};
check(!O.Service.purchase(F.request()).OK && S.capture().State.Balance==0 && S.capture().State.ReportCount==0 && O.Busy==0,"company switch inside reveal never transfers old report or charge");F.reveal=originalReveal;
cacheVisit();c=S.capture();c.State.O0_Status="pending";S.save(c,c.State);O.Epoch++;S.load();
check(S.capture().State.Blocked && S.capture().State.ReportCount==0 && F.RevealCount==0,"pending reload never grants a report or replays reveal");

// Native configuration and getters with side-effect traps on the engine/generation edges.
function inherit(path,body){return body;}
function createVec(x,y){return {X=x,Y=y};}
::Const <- {ItemSlot={Bag=3,None=0},Strings={Direction8=["northeast"]},World={LocationType={Unique=1},TerrainType={Ocean=0,Mountains=9},TerrainTypeNavCost=[],MovementSettings={RoadMult=1}}};
dofile(REFERENCE+"/vanilla/scripts/config/items.nut");dofile(REFERENCE+"/vanilla/scripts/items/item.nut");
dofile(REFERENCE+"/vanilla/scripts/entity/world/location.nut");
local nativeConfig=readText(REFERENCE+"/vanilla/scripts/config/items.nut"),namedCount=0;
foreach(category,ids in O.Catalogue.NamedIDs)foreach(id in ids) {
    namedCount++;local matched=false;
    // Resolve pool scripts from the config, then verify the constructor identity directly.
    local start=0;
    while(true) {
        local at=nativeConfig.find("\"",start);if(at==null)break;local end=nativeConfig.find("\"",at+1);if(end==null)break;
        local script=nativeConfig.slice(at+1,end);start=end+1;if(script.find("/named/")==null || script.find(" ")!=null)continue;
        local text=readText(REFERENCE+"/vanilla/scripts/items/"+script+".nut");
        if(text.find("this.m.ID = \""+id+"\"")!=null){matched=true;break;}
    }
    check(matched,"allowlisted constructor identity in native pool");
}
check(namedCount==41,"bounded verified native item allowlist");
::World.Contracts <- {getActiveContract=function(){return null;}};
::Camps <- [];::World.EntityManager <- {getLocations=function(){return ::Camps;}};
::World.getEntityByID <- function(id){if(id==7)return ::Anchor;foreach(camp in ::Camps)if(camp.ID==id)return camp;return null;};
::World.getTime <- function(){return {Days=::Fixture.Day};};
::RouteCalls <- 0;::RouteOK <- true;::Nodes <- [];
::World.getTile <- function(coords){return coords;};
::World.getNavigator <- function(){return {createSettings=function(){return {ActionPointCosts=null,RoadMult=1};},findPath=function(a,b,settings,unused){
    ::RouteCalls++;return {Nodes=::RouteOK ? [b]:[],Index=0,isEmpty=function(){return this.Index>=this.Nodes.len();},getCurrent=function(){return this.Nodes[this.Index];},pop=function(){this.Index++;}};}};};
::World.uncoverFogOfWar <- function(pos,radius){};
O.warn <- function(e){};O.PendingOpen <- false;::Time <- {getRealTimeF=function(){return 10.0;}};
dofile(ROOT+"/mod/old_exchange/native.nut");local N=O.Native;
function tile(id,x,type=1){return {ID=id,X=x,Pos=x,Type=type,getDistanceTo=function(t){return abs(this.X-t.X);},getDirection8To=function(t){return 0;}};}
function loot(id,category) {
    local types=::Const.Items.ItemType,bit=category=="weapon" ? types.Weapon:category=="shield" ? types.Shield:category=="armor" ? types.Armor:types.Helmet;
    return {m={ID=id,ItemType=types.Named|bit},getID=::item.getID,isItemType=::item.isItemType};
}
function camp(id,x=10) {
    local stash=::Fixture.stash(1);stash.m.Items[0]=loot("weapon.named_sword","weapon");
    return {ID=id,Tile=tile(id,x),Discovered=false,Alive=true,Allied=false,Unique=false,Flags=::Fixture.flags(),
        m={Loot=stash,OnDiscovered=null,OnEnter=null,OnDestroyed=null,OnEnterCallback=null,OnCombatWithPlayerCallback=null,IsDroppingLoot=true},
        getID=function(){return this.ID;},getName=function(){return "Secret Camp "+this.ID;},getLoot=::location.getLoot,
        getFlags=function(){return this.Flags;},getTile=function(){return this.Tile;},getOwner=function(){return null;},
        isAlive=function(){return this.Alive;},isAlliedWithPlayer=function(){return this.Allied;},isDiscovered=function(){return this.Discovered;},
        isLocation=function(){return true;},isLocationType=function(t){return this.Unique;},getTypeID=function(){return "location.bandit_camp";},getTroops=function(){return [1];},
        setDiscovered=function(v){this.Discovered=v;},getTooltip=function(){throw "must not probe tooltip";},createDefenders=function(){throw "must not create defenders";},onSpawned=function(){throw "must not generate loot";}};
}
::new <- function(path){throw "lead probe must not construct";};::Math <- {rand=function(a,b){throw "lead probe must not roll";}};
::Camps=[camp(100)];::Anchor <- {getID=function(){return 7;},getName=function(){return "Feld";},getTile=function(){return tile(7,0);}};local anchor=::Anchor;
local inheritedCampFields=::Camps[0].m;::Camps[0].m={};::Camps[0].m.setdelegate(inheritedCampFields);
check(N.cacheCategories(100).len()==1,"native delegated location fields retain eligible existing named loot");
inheritedCampFields.OnEnterCallback="foreign_fixture";check(N.cacheCategories(100).len()==0,"inherited foreign story callback still excludes a native cache");inheritedCampFields.OnEnterCallback=null;
inheritedCampFields.IsDroppingLoot=false;check(N.cacheCategories(100).len()==0,"inherited loot-disabled state still excludes a native cache");inheritedCampFields.IsDroppingLoot=true;::Camps[0].m=inheritedCampFields;
s=C.defaults();s.CaseToken="c4-3";C.intro(s,10,true);
for(local visit=1;visit<=9;visit++) {
    C.open(s,13+(visit-1)*18,7,"Feld",100,8,"Hohen");local selected=N.selectLead(s,anchor);
    check((selected!=null)==(visit%3==0),"exact saved lead cadence");
    if(selected!=null){O.Catalogue.cache(s,selected.ID,selected.Category);check(s.O0_Kind=="cache" && s.O0_Category=="weapon","selected private category saved");}
    check(S.encode(S.decode(S.encode(s)))==S.encode(s),"lead/fallback survives reload without search");
}
foreach(category,ids in O.Catalogue.NamedIDs) {
    local item=loot(ids[0],category);check(N.namedCategory(item)==category,"all four native categories qualify");
    local inherited=loot(ids[0],category),methods={getID=inherited.getID,isItemType=inherited.isItemType};inherited.rawdelete("getID");inherited.rawdelete("isItemType");inherited.setdelegate(methods);
    check(!("getID" in inherited) && N.namedCategory(inherited)==category,"all four native categories accept inherited item getter methods");
    item.m.ItemType=item.m.ItemType|::Const.Items.ItemType.Legendary;check(N.namedCategory(item)=="","legendary excluded");
}
check(N.namedCategory(loot("weapon.foreign_named","weapon"))=="" && N.namedCategory(null)=="","custom and null loot excluded");
local ordinary=loot("weapon.named_sword","weapon");ordinary.m.ItemType=::Const.Items.ItemType.Weapon;
check(N.namedCategory(ordinary)=="","a familiar ID without the native Named flag is insufficient");
local target=::Camps[0];
foreach(k in ["OnDiscovered","OnEnter","OnDestroyed","OnEnterCallback","OnCombatWithPlayerCallback"]) {
    target.m[k]="story";check(N.cacheCategories(100).len()==0,"protected callback excluded");target.m[k]=null;
}
foreach(k in ["IsEventLocation","IsContractLocation"]){target.Flags.set(k,true);check(N.cacheCategories(100).len()==0,"protected flag excluded");target.Flags.set(k,false);}
target.Unique=true;check(N.cacheCategories(100).len()==0,"unique site excluded");target.Unique=false;
target.Allied=true;check(N.cacheCategories(100).len()==0,"allied site excluded");target.Allied=false;
target.m.IsDroppingLoot=false;check(N.cacheCategories(100).len()==0,"no-drop camp excluded");target.m.IsDroppingLoot=true;
target.Discovered=true;check(N.cacheCategories(100).len()==0,"independent discovery invalidates lead");target.Discovered=false;
::World.Contracts.getActiveContract=function(){return {};};check(N.cacheCategories(100).len()==0,"active contract excluded");::World.Contracts.getActiveContract=function(){return null;};
target.m.Loot.m.Items.clear();check(N.cacheCategories(100).len()==0,"spawn lists and resources cannot replace real loot");target.m.Loot.m.Items.push(loot("weapon.named_sword","weapon"));
s.O0_Category="weapon";local info=N.reportInfo(s,0);check(info.Name=="Secret Camp 100" && info.Place=="northeast of Feld","private native report snapshot");
check(N.validInformation(s,0,info),"same declared native category validates");
target.m.Loot.m.Items[0]=loot("weapon.named_axe","weapon");check(N.validInformation(s,0,info),"same-category replacement remains truthful");
target.m.Loot.m.Items[0]=loot("shield.named_bandit_heater","shield");check(!N.validInformation(s,0,info),"wrong-category replacement invalidates lead");
target.m.Loot.m.Items[0]=loot("weapon.named_sword","weapon");local oldTarget=target;::Camps=[camp(100)];check(!N.validInformation(s,0,info),"reused entity ID cannot substitute exact native object");
::Camps=[];for(local i=0;i<12;i++)::Camps.push(camp(100+i));::RouteOK=false;::RouteCalls=0;
check(N.selectLead(s,anchor)==null && ::RouteCalls==8,"at most eight routes per visit then fallback");
::RouteOK=true;::Camps=[camp(100,21)];check(N.selectLead(s,anchor)==null,"distance band bounded");
check(!N.route(tile(7,0),tile(8,30)) && N.route(tile(7,0),tile(8,30),40,128),"lead budget never loosens default dispatch route");
check(!N.route(tile(7,0),tile(8,10,0),40,128),"lead ocean route rejected");
check(!N.route(tile(7,0),tile(8,41),40,128),"lead detour ceiling enforced");
local noTroops=::Camps[0].getTroops;::Camps[0].getTroops=function(){return [];};
check(N.selectLead(s,anchor)==null,"empty defenders cannot qualify through loot alone");::Camps[0].getTroops=noTroops;

// Execute the complete controller with the native read/reveal adapters.
N.near=function(s){return ::Fixture.Near;};N.idle=function(allow=false){return ::Fixture.Idle;};
cacheVisit();::Camps=[camp(100)];::Camps[0].m.Loot.m.Items[0]=loot("shield.named_bandit_heater","shield");O.Service.Port=N;
check(O.Service.purchase(F.request()).OK && S.capture().State.P0_Name=="Secret Camp 100" && S.capture().State.P0_Category=="shield","native existing loot, exact reveal and saved report complete together");
cacheVisit();::Camps=[camp(100)];::Camps[0].m.Loot.m.Items[0]=loot("shield.named_bandit_heater","shield");O.Service.Port=N;
::World.uncoverFogOfWar=function(pos,radius){::Camps[0].m.Loot.m.Items.clear();};
check(!O.Service.purchase(F.request()).OK && S.capture().State.Blocked && S.capture().State.ReportCount==0 && S.capture().State.Balance==3,"loot lost inside native discovery cannot charge or create a report");
::World.uncoverFogOfWar=function(pos,radius){};
cacheVisit();::Camps=[camp(100)];O.Service.Port=N;O.State={getCombatStartTime=function(){return 0;},isInLoadingScreen=function(){return false;}};
N.tick();check(S.capture().State.O0_Status=="unavailable","world reconciliation withdraws wrong-category lead");
::Camps[0].m.Loot.m.Items[0]=loot("shield.named_bandit_heater","shield");
check(!O.Service.purchase(F.request()).OK && !C.isBlocked(S.capture().State),"withdrawal persists without blocking unrelated goods or work");

// Unrelated contract activity is temporary admission, not evidence that the camp changed.
cacheVisit();::Camps=[camp(100)];::Camps[0].m.Loot.m.Items[0]=loot("shield.named_bandit_heater","shield");O.Service.Port=N;
::World.Contracts.getActiveContract=function(){return {};};N.tick();
check(S.capture().State.O0_Status=="open" && !O.Service.view().Offers[0].CanBuy,"unrelated contract disables buying without permanently withdrawing the lead");
check(!O.Service.purchase(F.request()).OK && S.capture().State.O0_Status=="open" && S.capture().State.Balance==3,"contract admission rejection preserves the lead and wallet");
::Camps[0].m.Loot.m.Items.clear();N.tick();
check(S.capture().State.O0_Status=="unavailable","genuine category loss still withdraws the lead during an unrelated contract");
cacheVisit();::Camps=[camp(100)];::Camps[0].m.Loot.m.Items[0]=loot("shield.named_bandit_heater","shield");O.Service.Port=N;
::World.Contracts.getActiveContract=function(){return null;};
check(O.Service.purchase(F.request()).OK,"unchanged saved lead can be purchased after unrelated contract ends");

// Actual event preparation wires the selector once, before advertising or saving stock.
F.reset();c=S.capture();F.Day=31;C.open(c.State,31,7,"Feld",100,8,"Hohen");S.save(c,c.State);F.Day=49;
::Camps=[camp(100)];N.anchor=function(){return ::Anchor;};N.selectDispatch=function(s,town){return {ID=8,Name="Hohen"};};
N.prepareStock=function(s){}; // Equipment constructors are tested separately in release_02.
O.MH <- {hook=function(path,callback){}};dofile(ROOT+"/mod/old_exchange/events.nut");
O.FieldReport.select=function(s,town){return null;}; // Explicit absent new-family candidate in this retained information suite.
O.Events.prepare({m={OEEpoch=-1}},false);s=S.capture().State;
check(s.Visit==3 && s.O0_Kind=="cache" && s.O0_Target==100 && s.O0_Category=="weapon","event preparation saves selected lead before display");
local prepared=S.encode(s);rejects(function(){O.Events.prepare({m={OEEpoch=-1}},false);},"active visit cannot generate stock again");
check(S.encode(S.capture().State)==prepared,"rejected second preparation cannot reroll");
// A cache-eligible visit with only ordinary loot uses the original survey, not a new item.
F.reset();c=S.capture();F.Day=31;C.open(c.State,31,7,"Feld",100,8,"Hohen");S.save(c,c.State);F.Day=49;
::Camps=[camp(100)];::Camps[0].m.Loot.m.Items.clear();O.Events.prepare({m={OEEpoch=-1}},false);s=S.capture().State;
check(s.O0_Kind=="survey" && s.O0_Price==1 && s.O0_Target==100,"no named candidate falls back to one-Tally survey at generation");
F.Day=s.NextVisit;::Camps=[];O.Events.prepare({m={OEEpoch=-1}},false);s=S.capture().State;
check(s.O0_Kind=="item" && s.O0_Price==2 && s.O0_ScriptA!=s.O1_ScriptA,"no information target falls back to a distinct shield");
print("RELEASE03 PASS "+::Checks+" checks; max envelope "+largest+" bytes; native reads with explicit engine fakes; no game process\n");
