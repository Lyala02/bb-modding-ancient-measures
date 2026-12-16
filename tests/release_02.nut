// Production state/controllers and native town methods, with explicit engine/UI fakes.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
::Checks <- 0;
function check(v,name){::Checks++;if(!v)throw "0.2 FAIL: "+name;}
function rejects(fn,name){local bad=false;try{fn();}catch(e){bad=true;}check(bad,name);}
local O=::OldExchangeRuntime,F=::Fixture,C=O.Core,S=O.Store;
F.reset(0);local c=S.capture();C.pay(c.State,3);S.save(c,c.State);
local request=F.request();request.Kind <- "dispatch";
check(O.Service.acceptJob(request).OK && F.SpawnCount==0 && F.slots()==0,"zero-wallet dispatch with full stash and no party");
local s=S.capture().State,job=s.Job;
check(s.JobKind=="dispatch" && s.JobTown==8 && s.JobTownName=="Hohen" && s.JobDeadline==20,"saved dispatch terms");
check(!O.Service.acceptJob(F.request()).OK,"dispatch consumes shared recovery opportunity");
check(!C.prepareEntry(s,job,7,14) && !C.settleDispatch(s,job,8,14),"other town and proximity cannot pay");
check(!C.evidence(s,job,0,14,true,true) && !C.settle(s),"combat evidence cannot settle a dispatch");
check(!C.prepareEntry(s,job,8,20),"arrival on deadline cannot prepare delivery");
check(C.prepareEntry(s,job,8,19) && C.isBlocked(s),"pending entry blocks unrelated transactions");
S.save(S.capture(),s);local pending=::World.Flags.get(S.Key);
O.Epoch++;S.load();s=S.capture().State;
check(s.EntryJob==0 && s.JobStatus=="active" && s.Balance==0,"pending reload clears proof without replay or retiring unpaid work");
check(C.prepareEntry(s,job,8,19) && C.settleDispatch(s,job,8,19),"verified entry after market expires pays");
check(s.Balance==1 && s.RetiredJob==job && !C.settleDispatch(s,job,8,19),"dispatch pays exactly once");
check(s.R0_Reason=="A Duplicate Receipt to Hohen" && s.R0_Amount==1,"receipt names destination");

F.reset();F.CanRoute=false;request=F.request();request.Kind <- "dispatch";
check(!O.Service.acceptJob(request).OK && S.capture().State.Job==0 && F.SpawnCount==0,"route rejection preserves opportunity");
F.CanRoute=true;F.DestinationValid=false;
check(!O.Service.acceptJob(request).OK && !O.Service.view().Jobs[1].Available,"missing/hostile destination unavailable");
F.DestinationValid=true;request.Kind="unknown";
check(!O.Service.acceptJob(request).OK,"unknown job kind rejected");
check(O.Service.acceptJob(F.request()).OK,"recovery remains available independently");
request=F.request();request.Kind <- "dispatch";
check(!O.Service.acceptJob(request).OK,"recovery consumes shared dispatch opportunity");
check(O.Service.abandon(F.request()).OK && !O.Service.acceptJob(F.request()).OK,"abandonment never restores opportunity");
F.reset();F.Near=false;request=F.request();request.Kind <- "dispatch";
check(O.Service.view().Visible && !O.Service.view().Trade && !O.Service.acceptJob(request).OK,"travel account cannot accept remotely");
F.Day=18;check(O.Service.view().Visible && !O.Service.view().ActiveVisit,"account survives visit expiry");
rejects(function(){S.decode("OE1:"+S.encode(S.capture().State).slice(4));},"0.1 envelope rejected without silent migration");
check(::World.Flags.get(S.Key).slice(0,4)=="OE8:","unsupported decode leaves saved wallet alone");

// Both broker pools, fixed variants, survey fallback, receipts and old identities.
local seen={},largest=0;s=C.defaults();s.CaseToken="c4-5";C.intro(s,10,true);
for(local i=0;i<40;i++) {
    local day=13+i*18;check(C.open(s,day,7,"Feld",0,8,"Hohen"),"recurring profile visit");
    check(s.Broker==i%2 && s.O0_ScriptA!=s.O1_ScriptA,"saved alternating profiles and distinct fallback");
    seen[s.O1_ScriptA] <- true;
    check(O.Catalogue.validVariant(s.O1_ScriptA,s.O1_Variant),"bounded saved variant");
    C.beginJob(s,day,"dispatch");C.bindDispatch(s);C.prepareEntry(s,s.Job,8,day+1);C.settleDispatch(s,s.Job,8,day+1);
    local raw=S.encode(s);if(raw.len()>largest)largest=raw.len();
    check(S.encode(S.decode(raw))==raw,"profile and appearance reload exactly");
}
check(seen.len()==6 && s.ReceiptCount==8 && largest<8192,"six templates and eight bounded receipts");
check(!C.prepareEntry(s,1,8,14) && !C.settleDispatch(s,1,8,14),"evicting receipt never reopens old job");
F.reset();c=S.capture();C.pay(c.State,1,13,"test spend");S.save(c,c.State);
check(!S.capture().State.R0_Incoming && O.Service.view().Receipts[0].Amount==1,"spend receipt and detached display");
local v=O.Service.view();v.Receipts[0].Amount=999;
check(S.capture().State.R0_Amount==1,"account cannot mutate campaign state");
F.reset();c=S.capture();O.Catalogue.equipment(c.State,"O1_",1);S.save(c,c.State);
local savedVariant=c.State.O1_Variant;
check(O.Service.purchase(F.request(1)).OK && F.Stash.m.Items[0].Variant==savedVariant && S.capture().State.Balance==1,"purchase delivers the advertised shield appearance at its two-Tally price");
F.reset();c=S.capture();O.Catalogue.equipment(c.State,"O1_",1);S.save(c,c.State);
local originalInsert=F.insert;
F.insert=function(d,item){originalInsert.call(this,d,item);item.Variant=99;};
local altered=O.Service.purchase(F.request(1));F.insert=originalInsert;
check(!altered.OK && S.capture().State.Balance==3 && F.slots()==10,"native callback altering appearance cannot charge for a different shield");

::Const <- {Combat={MiasmaTimeout=1,FireTimeout=1,SmokeTimeout=1},
    Music={CrossFadeTime=1},UI={Cursor={Hand=1}},
    Sound={Volume={Ambience=1,AmbienceTerrainInSettlement=1,AmbienceInSettlement=1,AmbienceTerrain=1,AmbienceOutsideSettlement=1},AmbienceMinDelay=1,AmbienceMinDelayAtNight=1,AmbienceOutsideDelay=1,ArmorLeatherImpact=[]},
    FactionType={Bandits=1},World={TerrainType={Ocean=0,Mountains=9},TerrainTypeNavCost=[],MovementSettings={RoadMult=1}},
    ItemSlot={Mainhand=1,Offhand=2,Bag=3,None=0},Items={Property={None=0},ItemType={None=0,Weapon=1,MeleeWeapon=2,OneHanded=4,Defensive=8,TwoHanded=16,RangedWeapon=32}}};
function inherit(path,body){return body;}
dofile(REFERENCE+"/vanilla/scripts/states/world_state.nut");
dofile(REFERENCE+"/vanilla/scripts/states/tactical_state.nut");
dofile(REFERENCE+"/vanilla/scripts/ui/screens/world/world_town_screen.nut");
dofile(REFERENCE+"/vanilla/scripts/ui/global/menu_stack.nut");
dofile(REFERENCE+"/vanilla/scripts/tools/weak_table_ref.nut");
::Factories <- {};
O.MH <- {hook=function(path,callback){
    local prototype=path=="scripts/states/world_state" ? ::world_state : path=="scripts/states/tactical_state" ? ::tactical_state : ::world_town_screen;
    local q=clone prototype;callback(q);local wrappers={};
    foreach(k,v in q)if(typeof v=="function" && k in prototype && v!=prototype[k])wrappers[k] <- v;
    ::Factories[path] <- wrappers;
}};
O.warn <- function(e){};O.PendingOpen <- false;
dofile(ROOT+"/mod/old_exchange/native.nut");dofile(ROOT+"/mod/old_exchange/hooks.nut");
local N=O.Native,wh=::Factories["scripts/states/world_state"],townHooks=::Factories["scripts/ui/screens/world/world_town_screen"];
::Time <- {getRealTimeF=function(){return 10.0;},getFrame=function(){return 1;}};
::World.getTime <- function(){return {Days=::Fixture.Day,SecondsPerDay=86400,IsDaytime=true};};
::TownList <- [];::TownTrace <- [];::Presaved <- "";::Autosaved <- "";
::World.getEntityByID <- function(id){foreach(t in ::TownList)if(t.ID==id)return t;return null;};
::World.EntityManager <- {getSettlements=function(){local refs=[];foreach(t in ::TownList)refs.push(::WeakTableRef(t));return refs;}};
::World.getCamera <- function(){return {Zoom=1,zoomTo=function(a,b){},moveTo=function(t){}};};
::World.presave <- function(){::Presaved=::World.Flags.get(::OldExchangeRuntime.Store.Key);::TownTrace.push("presave");};
::World.FactionManager <- {getFactionOfType=function(t){return null;}};
::World.getTileSquare <- function(x,y){return {Pos=0};};
::World.getAllEntitiesAtPos <- function(pos,radius){return [];};
function town(id,name){return {ID=id,Name=name,Allied=true,Alive=true,Allowed=true,
    getID=function(){return this.ID;},getName=function(){return this.Name;},get=function(){return this;},
    isAlive=function(){return this.Alive;},isAlliedWithPlayer=function(){return this.Allied;},isDiscovered=function(){return true;},
    getTile=function(){return {ID=this.ID};},isEnterable=function(){return true;},onEnter=function(){return this.Allowed;},
    onLeave=function(){},getMusic=function(){return [];},getSounds=function(){return [];}};}
function townWorld() {
    local O=::OldExchangeRuntime,F=::Fixture;F.reset();O.Service.Port=F;
    local r=F.request();r.Kind <- "dispatch";O.Service.acceptJob(r);
    ::TownList=[town(7,"Feld"),town(8,"Hohen")];::TownTrace=[];::Presaved="";::Autosaved="";
    local t=clone ::world_town_screen;t.m={Visible=false,Animating=false,JSHandle={asyncCall=function(method,data){::TownTrace.push(method);}},LastActiveModule=null,Town=null};
    t.Tooltip <- {hide=function(){}};t.queryTownInformation <- function(){return {};};t.clear=function(){this.m.Town=null;};
    t.show=::Factories["scripts/ui/screens/world/world_town_screen"].show(t.show).bindenv(t);
    t.hide=::Factories["scripts/ui/screens/world/world_town_screen"].hide(t.hide).bindenv(t);
    t.onScreenShown=::Factories["scripts/ui/screens/world/world_town_screen"].onScreenShown(t.onScreenShown).bindenv(t);
    local stack=clone ::menu_stack;stack.m=clone ::menu_stack.m;stack.create();
    local w={m={MenuStack=stack,LastEnteredTown=null,CombatProperties=null,CombatStartTime=0,LastEnteredLocation=null,
        AutoEnterLocation=null,AutoAttack=null,IsRunningUpdatesWhilePaused=false,CustomZoom=1,AutoUnpauseFrame=0,IsForcingAttack=false,
        Player={setDestination=function(p){},setPath=function(p){},updateStrength=function(){}},
        WorldTownScreen=t,WorldScreen={hide=function(){},show=function(){}}},
        World=::World,Time=::Time,Const=::Const,Tooltip={hide=function(){}},
        Music={setTrackList=function(a,b){}},Cursor={setCursor=function(c){}},Sound={setAmbience=function(a,b,c,d){}},
        logDebug=function(t){},isPaused=function(){return true;},WeakTableRef=::WeakTableRef,
        setAutoPause=function(v){},getSurroundingAmbienceSounds=function(){return [];},getSurroundingLocationSounds=function(){return [];},
        updateTopbarAssets=function(){},setWorldmapMusic=function(v){},isInLoadingScreen=function(){return false;},
        getCombatStartTime=function(){return this.m.CombatStartTime;},getCurrentTown=::world_state.getCurrentTown,
        getPlayer=function(){return this.m.Player;},autosave=function(){::Autosaved=::World.Flags.get(::OldExchangeRuntime.Store.Key);}};
    w.enterLocation <- ::world_state.enterLocation;
    w.showTownScreen <- ::Factories["scripts/states/world_state"].showTownScreen(::world_state.showTownScreen).bindenv(w);
    stack.setEnviroment(w);O.State=w;::World.State <- w;
    foreach(k in ["consumeItems","refillAmmo","updateAchievements","checkAmbitionItems"])::World.Assets[k] <- function(){};
    ::World.Assets.isIronman <- function(){return true;};
    ::World.Ambitions <- {updateUI=function(){},resetTime=function(a,b){}};
    return w;
}
local w=townWorld();w.enterLocation(::TownList[1]);
check(::TownTrace[0]=="show" && ::TownTrace[1]=="presave" && S.decode(::Presaved).EntryJob==1,"pending exact town proof precedes native Ironman presave");
check(S.capture().State.Balance==3,"requesting town presentation alone is unpaid");
local oldCheckpoint=::Presaved;
w.m.WorldTownScreen.onScreenShown();
check(w.m.WorldTownScreen.isVisible() && S.capture().State.Balance==4 && S.capture().State.EntryJob==0,"actual native shown callback settles one claim");
w.m.WorldTownScreen.onScreenShown();check(S.capture().State.Balance==4,"duplicate native shown callback cannot pay twice");
w.m.MenuStack.pop(true);check(S.decode(::Autosaved).Balance==4,"native town-exit autosave sees retired job and reward together");
check(N.unwrap(::WeakTableRef(null))==null && N.unwrap(::WeakTableRef(::TownList[1]))==::TownList[1],"native weak references normalize to exact live objects or null");
::World.Flags.set(S.Key,oldCheckpoint);O.Epoch++;N.TownProof=null;S.load();
check(S.capture().State.Balance==3 && S.capture().State.EntryJob==0 && S.capture().State.JobStatus=="active","old native checkpoint restores unpaid timeline without replay");

w=townWorld();local resolver=::World.getEntityByID;
::World.getEntityByID=function(id){local value=resolver(id);return value==null ? null : ::WeakTableRef(value);};
w.enterLocation(::TownList[1]);
check(S.capture().State.EntryJob==1,"wrapped entity lookup and newly allocated settlement references still identify the same recipient");
w.m.WorldTownScreen.onScreenShown();check(S.capture().State.Balance==4,"wrapped entity and native town handles deliver exactly once");
::World.getEntityByID=resolver;
w=townWorld();::TownList[1].Allowed=false;w.enterLocation(::TownList[1]);w.m.WorldTownScreen.onScreenShown();
check(w.m.LastEnteredTown!=null && S.capture().State.Balance==3 && N.TownProof==null,"native rejected onEnter cannot use LastEnteredTown as proof");
w=townWorld();w.enterLocation(::TownList[0]);w.m.WorldTownScreen.onScreenShown();
check(S.capture().State.Balance==3,"another real town cannot deliver the dispatch");
w=townWorld();w.enterLocation(::TownList[1]);local foreign=clone w.m.WorldTownScreen;foreign.m=clone foreign.m;
N.confirmTown(foreign);check(N.TownProof!=null,"foreign screen callback cannot consume current proof");
::TownList[1].Allied=false;w.m.WorldTownScreen.onScreenShown();
check(S.capture().State.JobStatus=="failed" && S.capture().State.Balance==3,"hostility between request and presentation fails unpaid");
w=townWorld();w.enterLocation(::TownList[1]);F.Day=20;w.m.WorldTownScreen.onScreenShown();
check(S.capture().State.JobStatus=="expired" && S.capture().State.Balance==3,"delayed shown callback rechecks deadline");
w=townWorld();w.enterLocation(::TownList[1]);O.Epoch++;S.load();w.m.WorldTownScreen.onScreenShown();
check(S.capture().State.Balance==3 && S.capture().State.EntryJob==0,"late pre-load callback cannot settle restored campaign");
w=townWorld();w.enterLocation(::TownList[1]);w.m.WorldTownScreen.hide();w.m.WorldTownScreen.onScreenShown();
check(S.capture().State.Balance==3 && S.capture().State.EntryJob==0 && !C.isBlocked(S.capture().State),"cancelled presentation clears pending proof without payment or blocking the account");
w=townWorld();::TownList[1].Alive=false;N.tick();
check(S.capture().State.JobStatus=="failed" && S.capture().State.Balance==3,"destroyed recipient closes without reroute or payment");
w=townWorld();w.m.MenuStack.push(function(){});w.showTownScreen();
check(N.TownProof==null && S.capture().State.Balance==3,"native menu guard rejects town presentation proof");
w=townWorld();::World.Flags.set(S.Key,"damaged");w.enterLocation(::TownList[1]);
check(!O.Ready && ::TownTrace.find("presave")!=null,"own observer failure preserves native presentation and presave");

// Native path API source operations with finite fake engine paths, including detours and water.
w=townWorld();
function tile(id,x,type=1){return {ID=id,X=x,Type=type,getDistanceTo=function(other){local d=this.X-other.X;return d<0 ? -d:d;}};}
local home=tile(7,0),destination=tile(8,6),middle=tile(90,3);
::RouteNodes <- [middle,destination];
::World.getTile <- function(coords){return coords;};
::World.getNavigator <- function(){return {createSettings=function(){return {ActionPointCosts=null,RoadMult=1};},
    findPath=function(a,b,settings,unused){return {Nodes=clone ::RouteNodes,Index=0,isEmpty=function(){return this.Index>=this.Nodes.len();},
        getCurrent=function(){return this.Nodes[this.Index];},pop=function(){this.Index++;}};}};};
check(N.route(home,destination),"native land route reaches exact destination within budget");
::RouteNodes=[tile(91,3,0),destination];check(!N.route(home,destination),"water route rejected");
::RouteNodes=[tile(92,20),destination];check(!N.route(home,destination),"excessive detour rejected");
::RouteNodes=[middle];check(!N.route(home,destination),"truncated route cannot prove destination");
::RouteNodes=[];check(!N.route(home,destination),"no route rejected");
::RouteNodes=[middle,destination];
::TownList[0].Tile <- home;::TownList[1].Tile <- destination;
foreach(t in ::TownList)t.getTile=function(){return this.Tile;};
w.m.Player.getTile <- function(){return ::TownList[0].Tile;};
s=S.capture().State;
check(N.selectDispatch(s,::TownList[0]).ID==8 && N.dispatchPlan(s),"known reachable recipient selected and revalidated");
destination.X=15;middle.X=8;
check(N.selectDispatch(s,::TownList[0]).ID==8 && N.dispatchPlan(s),"native-scale neighboring town fifteen tiles away remains eligible within eighteen-tile route budget");
destination.X=19;
check(N.selectDispatch(s,::TownList[0])==null && !N.dispatchPlan(s),"native-scale selection still rejects a destination beyond the unchanged route budget");
destination.X=6;middle.X=3;
::TownList[1].isDiscovered=function(){return false;};
check(N.selectDispatch(s,::TownList[0])==null && !N.dispatchPlan(s),"undiscovered town cannot become a delivery lead");
::TownList[1].isDiscovered=function(){return true;};
::RouteNodes=[];check(!N.dispatchPlan(s) && s.DispatchTarget==8,"failed route recheck does not retarget the saved offer");

// Actual constructors, inherited getters and native tooltips. Engine creation/appearance are fakes.
::Const.Sound.DefaultWeaponEquip <- [];::Const.Sound.ShieldDestroyed <- [];::Const.Sound.ShieldHitWood <- [];
::Const.Items.Default <- {ShieldDecal=""};::Const.Items.ItemType.Shield <- 64;::Const.Items.ItemType.Tool <- 128;
::Const.UI.Color <- {DamageValue="#fff",PositiveValue="#fff",NegativeValue="#fff"};
::Const.Combat.WeaponDurabilityLossOnHit <- 1;
dofile(REFERENCE+"/vanilla/scripts/items/item.nut");
dofile(REFERENCE+"/vanilla/scripts/items/weapons/weapon.nut");
dofile(REFERENCE+"/vanilla/scripts/items/shields/shield.nut");
foreach(name in ["weapons/arming_sword","weapons/fighting_spear","weapons/pike","weapons/light_crossbow","shields/heater_shield","shields/kite_shield"])
    dofile(REFERENCE+"/vanilla/scripts/items/"+name+".nut");
dofile(REFERENCE+"/vanilla/scripts/items/tools/throwing_net.nut");
dofile(REFERENCE+"/vanilla/scripts/items/accessory/bandage_item.nut");
::RandomCalls <- 0;::ItemPrototypes <- {};
foreach(e in O.Catalogue.Equipment){local name=split(e.Script,"/").top();::ItemPrototypes[e.Script] <- getroottable()[name];}
::ItemPrototypes["scripts/items/tools/throwing_net"] <- ::throwing_net;
::ItemPrototypes["scripts/items/accessory/bandage_item"] <- ::bandage_item;
::new <- function(script) {
    local parent=script.find("/accessory/")!=null ? {m={ShowOnCharacter=true,StaminaModifier=0}}:script.find("/shields/")!=null ? ::shield : ::weapon,obj={m={}};
    foreach(source in [::item,parent,::ItemPrototypes[script]]) {
        foreach(k,v in source)if(k!="m")obj[k] <- v;
        foreach(k,v in source.m)obj.m[k] <- v;
    }
    obj.weapon <- {create=function(){},getTooltip=::weapon.getTooltip.bindenv(obj)};
    obj.accessory <- {create=function(){}};
    obj.shield <- {create=function(){}};obj.Const <- ::Const;
    obj.updateAppearance <- function(){};if(!("updateVariant" in obj))obj.updateVariant <- function(){};
    obj.Math <- {rand=function(a,b){::RandomCalls++;return b;},floor=function(n){return n.tointeger();},ceil=function(n){return ::ceil(n);}};
    obj.create();return obj;
};
F.reset();O.Service.Port=F;
foreach(index,e in O.Catalogue.Equipment) {
    s=S.capture().State;s.O1_Variant=0;O.Catalogue.equipment(s,"O1_",index);
    local variant=s.O1_Variant,item=N.createItem(e.Script,variant);
    check(N.itemMatches(item,e.Script,variant) && "ui/items/"+item.getIcon()==s.O1_Icon,"native constructor resolves exact icon and full condition");
    N.prepareStock(s);check(s.O1_Details.find("Full condition")!=null && s.O1_Details.find("[color")==null,"native details snapshotted as safe plain text");
    check((s.O1_Details.find("separate quiver of bolts")!=null)==(e.Script=="scripts/items/weapons/light_crossbow"),"only the crossbow requires a quiver; inherited melee getAmmoID is empty");
    check(s.O1_Details.find("Native base value: "+item.getValue()+" crowns.")!=null && s.O1_Details.find("Maximum Fatigue")!=null,"native value and equipment stats survive tooltip snapshot");
    if(index==1 || index==2)check(item.getVariant()==variant,"random shield constructor overwritten with saved appearance");
}
foreach(script in ["scripts/items/tools/throwing_net","scripts/items/accessory/bandage_item"]) {
    local item=N.createItem(script),id=item.getID();
    check(N.itemMatches(item,script,0),"native consumable constructor satisfies exact parcel identity");
    item.m.ID="accessory.other";check(!N.itemMatches(item,script,0),"substituted supply cannot satisfy parcel delivery");item.m.ID=id;
    item.m.IsConsumed=true;check(!N.itemMatches(item,script,0),"consumed supply cannot satisfy parcel delivery");item.m.IsConsumed=false;
    item.m.Condition=0;check(!N.itemMatches(item,script,0),"damaged supply cannot satisfy parcel delivery");
}
check(!N.itemMatches(::new("scripts/items/tools/throwing_net"),"scripts/items/custom",0),"unknown item script cannot satisfy delivery");
local consumed=N.createItem("scripts/items/weapons/arming_sword");consumed.m.IsConsumed=true;
check(!N.itemMatches(consumed,"scripts/items/weapons/arming_sword",0),"consumed equipment cannot satisfy delivery");
rejects(function(){N.createItem("scripts/items/shields/heater_shield",99);},"invalid saved appearance rejected");
local beforeRandom=::RandomCalls;O.Service.view();O.Service.view();
check(::RandomCalls==beforeRandom,"browsing account and stock does not construct random goods");
check(N.plain("Worth [img]gfx/ui/tooltips/money.png[/img][b]123[/b]")=="Worth 123","plain tooltip contains no resource paths or formatting tags");
local bounded=C.defaults();bounded.CaseToken="c4-6";C.intro(bounded,10,true);C.open(bounded,13,7,"Feld",0,8,"Hohen");
for(local i=0;i<3;i++){local text="";for(local n=0;n<2048;n++)text+="x";bounded["O"+i+"_Details"]=text;}
for(local i=0;i<10;i++)C.add(bounded,1,13+i,"bounded receipt");
check(S.encode(bounded).len()<S.MaximumBytes && S.decode(S.encode(bounded)).ReceiptCount==8,"maximum native detail fields fit the campaign envelope with a full receipt ring");
print("RELEASE02 PASS "+::Checks+" checks; max receipt fixture "+largest+" bytes; native source with explicit engine fakes; no game process\n");
