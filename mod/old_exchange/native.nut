// Native operations stay at this boundary. No DCD/NE globals are referenced.
::OldExchangeRuntime.Native <- {
    CleanupEpoch=-1,NextCleanupAt=0.0,TownContext=null,TownProof=null,
    function disable(error) {
        ::OldExchangeRuntime.Ready=false;
        ::OldExchangeRuntime.warn("Economy disabled after an interrupted observer: "+error);
    },
    function unwrap(value) {
        if(typeof value=="instance" && "WeakTableRef" in getroottable() && value instanceof ::WeakTableRef)
            return value.isNull() ? null:value.get();
        return value;
    },
    function day(){return ::World.getTime().Days;},
    function accountToken(){return "c"+::Math.rand(1,2147483646)+"-"+::Math.rand(1,2147483646);},
    function hasMethod(value,key) {
        try{return value!=null && typeof value[key]=="function";}catch(e){return false;}
    },
    function hasMember(value,key) {
        try{local member=value[key];return true;}catch(e){return false;}
    },
    function idle(allowMarket=false) {
        local O=::OldExchangeRuntime,w=O.State;
        if(w==null || !O.Ready || w.isInLoadingScreen() || w.getCombatStartTime()!=0)return false;
        if(w.m.EventScreen.isVisible() || w.m.EventScreen.isAnimating()
            || w.m.WorldTownScreen.isVisible() || w.m.CombatDialog.isVisible())return false;
        return !w.m.MenuStack.hasBacksteps() || (allowMarket && O.ScreenOpen && O.UI.isTop());
    },
    function anchor() {
        local player=::OldExchangeRuntime.State.getPlayer(),best=null,distance=4;
        foreach(town in ::World.EntityManager.getSettlements()) {
            if(!town.isAlive() || !town.isAlliedWithPlayer())continue;
            local d=town.getTile().getDistanceTo(player.getTile());
            if(d<distance || (d==distance && best!=null && town.getID()<best.getID())){best=town;distance=d;}
        }
        return best;
    },
    function near(s) {
        local town=::World.getEntityByID(s.Anchor);
        return town!=null && town.isAlive() && town.isAlliedWithPlayer()
            && town.getTile().getDistanceTo(::OldExchangeRuntime.State.getPlayer().getTile())<=3;
    },
    function validTarget(id,allowDiscovered=false,checkAdmission=true) {
        if(checkAdmission && ::World.Contracts.getActiveContract()!=null)return false;
        local loc=this.unwrap(::World.getEntityByID(id));
        if(loc==null || !loc.isAlive() || !loc.isLocation() || (!allowDiscovered && loc.isDiscovered()) || loc.isAlliedWithPlayer())return false;
        // Native camp only. No arbitrary foreign locations or attached discovery stories.
        if(loc.getTypeID()!="location.bandit_camp" || loc.getOwner()!=null || loc.m.OnDiscovered!=null
            || loc.getFlags().get("IsEventLocation") || loc.getFlags().get("IsContractLocation"))return false;
        if(loc.getTroops().len()>0)return true;
        // Untouched native camps materialize defenders on visibility, not creation.
        // Read their original spawn intent without invoking tooltip/visibility/RNG.
        if(!this.hasMember(loc.m,"IsSpawningDefenders") || !loc.m.IsSpawningDefenders
            || !this.hasMember(loc.m,"DefenderSpawnDay") || loc.m.DefenderSpawnDay!=0
            || !this.hasMethod(loc,"getResources") || !this.hasMethod(loc,"getDefenderSpawnList"))return false;
        local defenders=loc.getDefenderSpawnList();
        return typeof defenders=="array" && defenders.len()>0 && loc.getResources()>0
            && (defenders==::Const.World.Spawn.BanditDefenders || defenders==::Const.World.Spawn.BanditMarauders);
    },
    function selectTarget(s) {
        local ids=[];foreach(loc in ::World.EntityManager.getLocations())if(this.validTarget(loc.getID()))ids.push(loc.getID());
        ids.sort();return ids.len()==0 ? 0:ids[::OldExchangeRuntime.Core.visitSeed(s)%ids.len()];
    },
    function namedCategory(item) {
        if(!this.hasMethod(item,"getID") || !this.hasMethod(item,"isItemType"))return "";
        local T=::Const.Items.ItemType;
        if(!item.isItemType(T.Named) || item.isItemType(T.Legendary))return "";
        foreach(category in ["weapon","shield","armor","helmet"]) {
            local type=category=="weapon" ? T.Weapon:category=="shield" ? T.Shield:category=="armor" ? T.Armor:T.Helmet;
            if(item.isItemType(type) && ::OldExchangeRuntime.Catalogue.NamedIDs[category].find(item.getID())!=null)return category;
        }
        return "";
    },
    function cacheCategories(id,allowDiscovered=false,checkAdmission=true) {
        if(!this.validTarget(id,allowDiscovered,checkAdmission))return [];
        local loc=this.unwrap(::World.getEntityByID(id)),registered=false;
        foreach(entry in ::World.EntityManager.getLocations())if(this.unwrap(entry)==loc){registered=true;break;}
        if(!registered || loc.isLocationType(::Const.World.LocationType.Unique))return [];
        foreach(k in ["OnDiscovered","OnEnter","OnDestroyed","OnEnterCallback","OnCombatWithPlayerCallback"])
            if(!this.hasMember(loc.m,k) || loc.m[k]!=null)return [];
        if(!this.hasMember(loc.m,"IsDroppingLoot") || !loc.m.IsDroppingLoot)return [];
        local stash=loc.getLoot(),found={};if(stash==null)return [];
        foreach(item in stash.getItems()){local category=this.namedCategory(item);if(category!="")found[category] <- true;}
        local categories=[];foreach(category in ["weapon","shield","armor","helmet"])if(category in found)categories.push(category);
        return categories;
    },
    function selectLead(s,anchor) {
        if(!::OldExchangeRuntime.Core.leadVisit(s.Visit))return null;
        local candidates=[];
        foreach(entry in ::World.EntityManager.getLocations()) {
            local loc=this.unwrap(entry);if(loc==null)continue;
            local categories=this.cacheCategories(loc.getID());if(categories.len()==0)continue;
            local distance=anchor.getTile().getDistanceTo(loc.getTile());
            if(distance>=8 && distance<=20)candidates.push({Entity=loc,Category=categories[0]});
        }
        candidates.sort(function(a,b){return a.Entity.getID()<b.Entity.getID() ? -1:a.Entity.getID()>b.Entity.getID() ? 1:0;});
        if(candidates.len()==0)return null;
        local start=::OldExchangeRuntime.Core.visitSeed(s)%candidates.len();
        for(local i=0;i<8 && i<candidates.len();i++) {
            local candidate=candidates[(start+i)%candidates.len()];
            if(this.route(anchor.getTile(),candidate.Entity.getTile(),40,128))return {ID=candidate.Entity.getID(),Category=candidate.Category};
        }
        return null;
    },
    function validInformation(s,index,info=null,delivered=false) {
        local p="O"+index+"_",id=s[p+"Target"];
        if(!this.validTarget(id,delivered) || (delivered && !this.discovered(id)))return false;
        if(info!=null && this.unwrap(::World.getEntityByID(id))!=info.Entity)return false;
        return s[p+"Kind"]=="survey" || (s[p+"Kind"]=="cache" && this.cacheCategories(id,delivered).find(s[p+"Category"])!=null);
    },
    function reportInfo(s,index) {
        local loc=this.unwrap(::World.getEntityByID(s["O"+index+"_Target"]));
        return {Entity=loc,Name=this.plain(loc.getName()),Place=this.plain(this.place(loc.getTile(),s))};
    },
    function informationAdmission(){return ::World.Contracts.getActiveContract()==null;},
    function discovered(id) {
        local loc=this.unwrap(::World.getEntityByID(id));return loc!=null && loc.isAlive() && loc.isDiscovered();
    },
    function reveal(id,proof=null) {
        if(!this.validTarget(id))throw "Survey target is no longer valid";
        local loc=this.unwrap(::World.getEntityByID(id));
        if(proof!=null && "Entity" in proof && proof.Entity!=loc)throw "Survey target identity changed";
        // Same native reveal path as shady_character_offers_map_event.
        if(proof!=null)proof.Started=true;
        ::World.uncoverFogOfWar(loc.getTile().Pos,700.0);
        loc.setDiscovered(true);
    },
    function slots() {
        local n=0;foreach(item in ::World.Assets.getStash().getItems())if(item==null)n++;
        return n;
    },
    function delivery(){return {Assets=::World.Assets,Stash=::World.Assets.getStash()};},
    function sameDelivery(d){return d.Assets==::World.Assets && d.Stash==::World.Assets.getStash();},
    function createItem(script,variant=0) {
        local catalogue=::OldExchangeRuntime.Catalogue;
        if(!catalogue.allowed(script) || !catalogue.validVariant(script,variant))throw "Unregistered Exchange item or variant";
        local item=::new(script);
        if(catalogue.equipmentIndex(script)!=null) {
            item.setVariant(variant);item.setCondition(item.getConditionMax());
        }
        if(!this.itemMatches(item,script,variant))throw "Native item does not match the saved offer";
        return item;
    },
    function itemMatches(item,script,variant) {
        local catalogue=::OldExchangeRuntime.Catalogue;
        if(item==null || !catalogue.allowed(script) || !catalogue.validVariant(script,variant) || item.isConsumed())return false;
        local index=catalogue.equipmentIndex(script),id="";
        if(index!=null)id=(index==1 || index==2 ? "shield.":"weapon.")+split(script,"/").top();
        else id=script=="scripts/items/tools/throwing_net" ? "tool.throwing_net":"accessory.bandage";
        return item.getID()==id && item.getVariant()==variant && item.getCondition()==item.getConditionMax();
    },
    function plain(text) {
        local image=text.find("[img]");
        while(image!=null) {
            local end=text.find("[/img]",image+5);if(end==null)break;
            text=text.slice(0,image)+text.slice(end+6);image=text.find("[img]");
        }
        local out="",tag=false;
        foreach(c in text){if(c==91)tag=true;else if(c==93 && tag)tag=false;else if(!tag)out+=format("%c",c);}
        return out;
    },
    function prepareStock(s) {
        if("Stock" in ::OldExchangeRuntime) {
            local O=::OldExchangeRuntime;
            s.O1_Status="unavailable";
            if(s.O0_Kind=="item")s.O0_Status="unavailable";
            if(O.Refit.enabled())O.Catalogue.refit(s);else s.O2_Status="unavailable";
            O.Stock.prepareVisit(s,this);return;
        }
        // Resolve native tooltips once at creation, never by constructing goods while browsing.
        for(local i=0;i<3;i++) {
            local p="O"+i+"_",script=s[p+"ScriptA"];
            if(::OldExchangeRuntime.Catalogue.equipmentIndex(script)==null)continue;
            local item=this.createItem(script,s[p+"Variant"]),details="Full condition: "+item.getConditionMax()+".\n";
            if(this.hasMethod(item,"getAmmoID") && item.getAmmoID()=="ammo.bolts")
                details+="Requires a separate quiver of bolts; none is included.\n";
            foreach(row in item.getTooltip())if("text" in row && typeof row.text=="string") {
                local line=("id" in row && row.id==66) ? "Native base value: "+item.getValue()+" crowns.":this.plain(row.text);
                if(details.len()+line.len()+1<=2048)details+=line+"\n";
            }
            local icon="ui/items/"+item.getIcon();
            if(icon!=s[p+"Icon"])throw "Native item icon differs from the resolved catalogue";
            s[p+"Details"]=details;
        }
    },
    function dispatchValid(id) {
        local town=this.unwrap(::World.getEntityByID(id));
        if(town==null || !town.isAlive() || !town.isAlliedWithPlayer() || !town.isDiscovered())return false;
        foreach(candidate in ::World.EntityManager.getSettlements())if(this.unwrap(candidate)==town)return true;
        return false;
    },
    function routeSettings(nav) {
        local settings=nav.createSettings();
        settings.ActionPointCosts=::Const.World.TerrainTypeNavCost;
        settings.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
        return settings;
    },
    function route(origin,target,maxDistance=18,maxSteps=64) {
        if(origin.ID==target.ID)return false;
        local nav=::World.getNavigator(),settings=this.routeSettings(nav);
        local path=nav.findPath(origin,target,settings,0);
        if(path.isEmpty())return false;
        local previous=origin,distance=0;
        // Native path operations are observed in vanilla party movement. Consume only this private path.
        for(local i=0;i<maxSteps && !path.isEmpty();i++) {
            local tile=::World.getTile(path.getCurrent());
            if(tile.Type==::Const.World.TerrainType.Ocean || tile.Type==::Const.World.TerrainType.Mountains)return false;
            distance+=previous.getDistanceTo(tile);if(distance>maxDistance)return false;
            previous=tile;path.pop();
        }
        return path.isEmpty() && previous.ID==target.ID;
    },
    function rankedRoute(anchor,startOf,limit) {
        local candidates=[];
        foreach(entry in ::World.EntityManager.getSettlements()) {
            local town=this.unwrap(entry);if(town==null)continue;
            if(town.getID()==anchor.getID() || !this.dispatchValid(town.getID()))continue;
            local d=anchor.getTile().getDistanceTo(town.getTile());
            // Native neighboring towns can be fifteen tiles apart. The actual
            // eighteen-tile route budget remains the travel limit.
            if(d>=4 && d<=18)candidates.push(town);
        }
        candidates.sort(function(a,b){return a.getID()<b.getID() ? -1:a.getID()>b.getID() ? 1:0;});
        if(candidates.len()==0)return null;
        local n=candidates.len(),start=startOf==null ? 0:startOf(n),cap=limit==null ? n:limit;
        for(local i=0;i<n && i<cap;i++) {
            local town=candidates[(start+i)%n];
            if(this.route(anchor.getTile(),town.getTile(),18,64))return town;
        }
        return null;
    },
    function selectDispatch(s,anchor) {
        local town=this.rankedRoute(anchor,function(n){return ::OldExchangeRuntime.Core.visitSeed(s)%n;},null);
        if(town==null)return null;
        return {ID=town.getID(),Name=town.getName()};
    },
    function selectCollection(anchor) {
        // Native settlement generation keeps towns at least twelve hexes apart.
        // Use the existing dispatch travel budget; still probe at most eight routes.
        local town=this.rankedRoute(anchor,null,8);
        if(town==null)return null;
        return {ID=town.getID(),Name=this.plain(town.getName())};
    },
    function collectionPlan(s) {
        if(s.CollectTown==s.Anchor || !this.dispatchValid(s.Anchor) || !this.dispatchValid(s.CollectTown))return false;
        local home=this.unwrap(::World.getEntityByID(s.Anchor)),pickup=this.unwrap(::World.getEntityByID(s.CollectTown));
        local distance=home.getTile().getDistanceTo(pickup.getTile());
        return distance>=4 && distance<=18 && this.route(home.getTile(),pickup.getTile(),18,64);
    },
    function createCase(s) {
        local item=::new("scripts/items/misc/oe_bonded_case");
        item.bind(s.CaseToken,s.Job,s.CollectPlan,::OldExchangeRuntime.Bonded.Revision);return item;
    },
    function dispatchPlan(s) {
        return s.DispatchTarget!=s.Anchor && this.dispatchValid(s.DispatchTarget)
            && this.route(::OldExchangeRuntime.State.getPlayer().getTile(),::World.getEntityByID(s.DispatchTarget).getTile());
    },
    function verificationAvailable(s){return ::OldExchangeRuntime.FieldReport.available(s);},
    function acceptVerification(c,s){return ::OldExchangeRuntime.FieldReport.accept(c,s);},
    function place(tile,s) {
        local town=::World.getEntityByID(s.Anchor);
        if(town==null)return "in the region around "+s.AnchorName;
        return ::Const.Strings.Direction8[town.getTile().getDirection8To(tile)]+" of "+s.AnchorName;
    },
    function prepareTown(screen) {
        local O=::OldExchangeRuntime,context=this.TownContext;
        if(context==null || !O.Ready || O.Busy>0 || !O.Store.current(context) || context.World!=O.State
            || O.State.isInLoadingScreen() || O.State.getCombatStartTime()!=0
            || O.State.m.MenuStack.hasBacksteps() || O.State.m.WorldTownScreen!=screen || screen.m.JSHandle==null)return;
        local town=this.unwrap(screen.getTown());
        if(town==null || this.unwrap(O.State.getCurrentTown())!=town || this.unwrap(::World.getEntityByID(town.getID()))!=town || !this.dispatchValid(town.getID()))return;
        local c=O.Store.capture(),s=c.State;
        if(s.JobKind=="collection"){if(!O.Bonded.prepare(s,town.getID(),this.day()))return;}
        else if(!O.Core.prepareEntry(s,s.Job,town.getID(),this.day()))return;
        O.Store.save(c,s);
        this.TownProof={Epoch=c.Epoch,Flags=c.Flags,World=O.State,Screen=screen,Handle=screen.m.JSHandle,Town=town,Job=s.Job,Day=s.EntryDay};
    },
    function collectionOutcome(c,s,day,hostile) {
        if(day>=s.JobDeadline){::OldExchangeRuntime.Bonded.finishCleanup(c,s,this,"expired");return true;}
        if(hostile()){::OldExchangeRuntime.Bonded.finishCleanup(c,s,this,"failed");return true;}
        return false;
    },
    function confirmTown(screen) {
        local O=::OldExchangeRuntime,proof=this.TownProof;
        if(proof==null || proof.Screen!=screen)return;
        this.TownProof=null;
        if(!O.Ready || O.Busy>0 || !O.Store.current(proof) || proof.World!=O.State || proof.Screen!=screen
            || O.State.m.WorldTownScreen!=screen || proof.Handle!=screen.m.JSHandle || !screen.isVisible() || O.State.isInLoadingScreen()
            || O.State.getCombatStartTime()!=0 || this.unwrap(screen.getTown())!=proof.Town || this.unwrap(O.State.getCurrentTown())!=proof.Town
            || this.unwrap(::World.getEntityByID(proof.Town.getID()))!=proof.Town){this.cancelTown(proof);return;}
        local c=O.Store.capture(),s=c.State;
        if(s.Job!=proof.Job || s.EntryJob!=proof.Job || s.EntryDay!=proof.Day || s.EntryTown!=proof.Town.getID())return;
        local day=this.day();
        if(s.JobKind=="collection") {
            if(this.collectionOutcome(c,s,day,function(){return !this.dispatchValid(proof.Town.getID());}.bindenv(this)))return;
        } else if(day>=s.JobDeadline) {
            if(O.Core.closeJob(s,"expired")) {
                O.Store.save(c,s);
                if(s.JobKind=="verification")O.FieldReport.cleanup(c,s);
            }
            return;
        } else if(!this.dispatchValid(proof.Town.getID())) {
            if(O.Core.closeJob(s,"failed"))O.Store.save(c,s);
            return;
        }
        if(s.JobKind=="collection") {
            if(this.day()>=s.JobDeadline)O.Bonded.finishCleanup(c,s,this,"expired");
            else if(!this.townCurrent(proof))this.cancelTown(proof);
            else if(!O.Bonded.settleTown(c,s,proof.Town.getID(),this.day(),this,proof) && !s.Blocked && s.CollectIntent=="")this.cancelTown(proof);
            return;
        }
        local settled=s.JobKind=="verification" ? O.Core.settleVerification(s,proof.Job,proof.Town.getID(),this.day()):O.Core.settleDispatch(s,proof.Job,proof.Town.getID(),this.day());
        if(settled)O.Store.save(c,s);
        else if(this.day()>=s.JobDeadline) {if(O.Core.closeJob(s,"expired"))O.Store.save(c,s);}
        else this.cancelTown(proof);
        if(s.JobKind=="verification")O.FieldReport.cleanup(c,s);
    },
    function cancelTown(proof) {
        local O=::OldExchangeRuntime;
        if(proof==null || !O.Ready || !O.Store.current(proof))return;
        local c=O.Store.capture(),s=c.State;
        if(s.EntryJob!=proof.Job || s.EntryDay!=proof.Day || s.EntryTown!=proof.Town.getID())return;
        O.Core.clearEntry(s);O.Core.advance(s);O.Store.save(c,s);
    },
    function townCurrent(proof) {
        local O=::OldExchangeRuntime;
        return proof!=null && O.Ready && O.Store.current(proof) && proof.World==O.State && this.unwrap(::World.State)==O.State
            && O.State.m.WorldTownScreen==proof.Screen && proof.Screen.m.JSHandle!=null && proof.Handle==proof.Screen.m.JSHandle && proof.Screen.isVisible()
            && !O.State.isInLoadingScreen() && O.State.getCombatStartTime()==0 && this.day()==proof.Day
            && this.unwrap(proof.Screen.getTown())==proof.Town && this.unwrap(O.State.getCurrentTown())==proof.Town
            && this.unwrap(::World.getEntityByID(proof.Town.getID()))==proof.Town && this.dispatchValid(proof.Town.getID());
    },
    function contains(d,item){foreach(other in d.Stash.getItems())if(other==item)return true;return false;},
    function insert(d,item){if(d.Stash.add(item)==null)throw "No free stash slot";},
    function remove(d,item){d.Stash.remove(item);},
    function jobPlan(s) {
        if(::World.Contracts.getActiveContract()!=null)return null;
        local faction=::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits);
        if(faction==null)return null;
        local origin=::OldExchangeRuntime.State.getPlayer().getTile(),candidates=[];
        for(local x=origin.SquareCoords.X-8;x<=origin.SquareCoords.X+8;x++)
            for(local y=origin.SquareCoords.Y-8;y<=origin.SquareCoords.Y+8;y++) {
                if(!::World.isValidTileSquare(x,y))continue;
                local tile=::World.getTileSquare(x,y),distance=origin.getDistanceTo(tile);
                if(distance<4 || distance>7 || tile.IsOccupied || tile.Type==::Const.World.TerrainType.Ocean
                    || tile.Type==::Const.World.TerrainType.Mountains)continue;
                local crowded=false;
                foreach(town in ::World.EntityManager.getSettlements())if(town.getTile().getDistanceTo(tile)<3){crowded=true;break;}
                if(!crowded)candidates.push(tile);
            }
        candidates.sort(function(a,b){return a.ID<b.ID ? -1:a.ID>b.ID ? 1:0;});
        local navigator=::World.getNavigator(),settings=this.routeSettings(navigator);
        local offset=(s.Seed+s.Job%65521)%65521;
        for(local i=0;i<candidates.len();i++) {
            local tile=candidates[(offset+i)%candidates.len()];
            if(!navigator.findPath(origin,tile,settings,0).isEmpty())return {Tile=tile,Faction=faction,X=tile.SquareCoords.X,Y=tile.SquareCoords.Y,Place=this.place(tile,s)};
        }
        return null;
    },
    function spawn(s,plan) {
        local O=::OldExchangeRuntime,guard=O.Store.owner();
        local party=::World.spawnEntity("scripts/entity/world/oe_claims_party",plan.Tile.Coords);
        if(!O.Store.current(guard))throw "Campaign changed while creating a party";
        party.getFlags().set("OE01.Job",s.Job);party.setFaction(plan.Faction.getID());
        party.setName("Stolen Claims Escort");
        local thug=::Const.World.Spawn.Troops.BanditThug,raider=::Const.World.Spawn.Troops.BanditRaider;
        local count=s.JobTier==0 ? 4:s.JobTier==1 ? 5:6;
        for(local i=0;i<count;i++) {
            local definition=i<(s.JobTier==0 ? 4:s.JobTier==1 ? 3:2) ? thug:raider;
            local unit=clone ::Const.World.Spawn.Unit;
            foreach(k in ["ID","Variant","Strength","Row","Script"])unit[k]=definition[k];
            party.getTroops().push(unit);
        }
        party.updateStrength();
        party.setOriginalStrength(party.getStrength());
        party.getSprite("base").setBrush(plan.Faction.m.Base);
        party.getSprite("body").setBrush("figure_bandit_01");
        plan.Faction.addUnit(party);
        local order=::new("scripts/ai/world/orders/wait_order");order.setTime(8.0*::World.getTime().SecondsPerDay);
        party.getController().clearOrders();party.getController().addOrder(order);
        ::World.uncoverFogOfWar(plan.Tile.Pos,400.0);party.setDiscovered(true);
        return {ID=party.getID(),X=plan.Tile.SquareCoords.X,Y=plan.Tile.SquareCoords.Y};
    },
    function owns(party,s) {
        return party!=null && party.isAlive() && party.getFlags().get("OE01.Owner")==true
            && party.getFlags().get("OE01.Job")==s.Job;
    },
    function onRetreated(actor,combatID) {
        local O=::OldExchangeRuntime;
        if(!O.Ready || !("State" in ::Tactical) || ::Tactical.State==null || ::Tactical.State.isScenarioMode())return;
        local props=::Tactical.State.getStrategicProperties();
        if(props==null || props.IsArenaMode || props.CombatID!=combatID)return;
        local troop=actor.getWorldTroop();
        if(troop==null || !("Party" in troop) || troop.Party==null || troop.Party.isNull())return;
        local c=O.Store.capture(),s=c.State,party=troop.Party;
        if(s.JobStatus!="active" || s.BattleJob!=s.Job || s.BattleParty!=s.JobParty
            || party.getID()!=s.JobParty || !this.owns(party,s))return;
        // Native actor.retreat also removes its world troop; emptiness cannot prove recovery.
        O.Core.closeJob(s,"failed");s.Notice="Target troops escaped with the stolen claims. "+O.Core.jobResult(s)+(O.Core.jobResult(s).find("No Tallies were paid.")!=null ? "":" No Tallies were paid.");
        O.Store.save(c,s);
    },
    function captureBattle(parties) {
        local O=::OldExchangeRuntime;if(!O.Ready)return;
        local c=O.Store.capture(),s=c.State;if(s.JobStatus!="active" || s.JobKind!="recovery")return;
        local changed=false,day=this.day();
        if(day>=s.JobDeadline)changed=O.Core.closeJob(s,"expired");
        else {
            // A cancelled/foreign preview must not remain proof for a later battle.
            if(s.BattleJob!=0) {s.BattleJob=0;s.BattleParty=0;s.BattleDay=0;s.BattleWon=false;s.BattleResolved=false;O.Core.advance(s);changed=true;}
            foreach(party in parties)if(party.getID()==s.JobParty && this.owns(party,s)) {
                changed=O.Core.evidence(s,s.Job,party.getID(),day,false,false) || changed;break;
            }
        }
        if(changed)O.Store.save(c,s);
    },
    function cleanup(s) {
        // Registered escorts can have moved away or survived retirement in combat.
        local faction=::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits);
        local parties=faction==null ? []:clone faction.getUnits();
        // Also find partial placements that failed before faction registration.
        local center=::World.getTileSquare(s.JobX,s.JobY);
        foreach(party in ::World.getAllEntitiesAtPos(center.Pos,2000.0))parties.push(party);
        local seen={};
        foreach(party in parties) {
            if(party==null || !party.isAlive() || party.getFlags().get("OE01.Owner")!=true || party.isInCombat())continue;
            local id=party.getID();if(id in seen)continue;seen[id] <- true;
            local job=party.getFlags().get("OE01.Job");
            if(typeof job=="integer" && job>0 && (job<=s.RetiredJob
                || (job==s.Job && s.JobStatus!="active" && s.JobStatus!="spawning")))party.die();
        }
    },
    function tick() {
        // Store.load completes before the native loading screen finishes hiding.
        // Wait for its visible/animation phases before inspecting live stores.
        local O=::OldExchangeRuntime;if(!O.Ready || O.Busy>0 || O.State==null || O.State.isInLoadingScreen() || O.State.getCombatStartTime()!=0)return;
        local c=O.Store.capture(),s=c.State,changed=false,day=this.day();
        // Contract admission is temporary. Withdraw only changed camp/category evidence.
        if(!O.Core.isBlocked(s) && day<s.Expires && s.O0_Kind=="cache" && s.O0_Status=="open"
            && this.cacheCategories(s.O0_Target,false,false).find(s.O0_Category)==null) {
            s.O0_Status="unavailable";O.Core.advance(s);changed=true;
        }
        if(s.JobStatus=="active" && s.JobKind=="collection") {
            if(!this.collectionOutcome(c,s,day,function(){
                return !this.dispatchValid(s.CollectStage=="carried" ? s.JobTown:s.CollectTown)
                    || (s.CollectPlan=="carry" && !this.dispatchValid(s.JobTown));
            }.bindenv(this)))O.Bonded.reconcile(c,s,this);
        } else if(s.JobStatus=="active") {
            if(day>=s.JobDeadline)changed=O.Core.closeJob(s,"expired");
            else if(s.JobKind=="verification")changed=O.FieldReport.observe(c,s) || changed;
            else if(s.JobKind=="dispatch") {
                if(!this.dispatchValid(s.JobTown)) {
                    changed=O.Core.closeJob(s,"failed");s.Notice=O.Core.jobName(s)+" failed: the destination is missing or hostile. No Tallies were paid.";
                }
            } else {
                local party=::World.getEntityByID(s.JobParty);
                if(!this.owns(party,s))changed=O.Core.closeJob(s,"failed");
            }
        }
        if(changed)O.Store.save(c,s);
        if(s.JobKind=="verification")O.FieldReport.cleanup(c,s,!s.Blocked);
        if(this.CleanupEpoch!=O.Epoch){this.CleanupEpoch=O.Epoch;this.NextCleanupAt=0.0;}
        local now=::Time.getRealTimeF();
        if(s.JobKind!="verification" && s.Job>0 && (s.RetiredJob>0 || (s.JobStatus!="active" && s.JobStatus!="spawning")) && now>=this.NextCleanupAt) {
            this.NextCleanupAt=now+5.0;this.cleanup(s);
        }
        if(O.PendingOpen && this.idle()) {O.PendingOpen=false;O.UI.open();}
    }
};
::OldExchangeRuntime.Service.Port=::OldExchangeRuntime.Native;
