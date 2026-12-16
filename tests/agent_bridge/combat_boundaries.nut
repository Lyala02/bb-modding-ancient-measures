// Controlled outcomes through real native deployment, retreat, death and cleanup.
::OECombatAudit <- {Fight=null};
local A=::OECombatAudit,B=::AgentBridge;
A.isolated <- function(){
    local size=::World.getMapSize();
    for(local x=4;x<size.X-4;x+=3)for(local y=4;y<size.Y-4;y+=3){local t=::World.getTileSquare(x,y);
        if([::Const.World.TerrainType.Ocean,::Const.World.TerrainType.Shore,::Const.World.TerrainType.Mountains].find(t.Type)!=null)continue;
        if(::World.getAllEntitiesAtPos(t.Pos,::Const.World.CombatSettings.CombatPlayerDistance*4.0).len()==0)return t;
    }throw "No isolated native combat site";
};
A.attack <- function(actor){foreach(skill in actor.getSkills().getAllSkillsOfType(::Const.SkillType.Active))if(skill.isAttack())return skill;throw "Native killer lacks attack skill";};
A.moveOut <- function(actors){
    local f=this.Fight,y=2;f.Move=[];
    foreach(actor in actors)if(actor.isAlive() && actor.isPlacedOnMap()){
        while(!::Tactical.getTileSquare(1,y).IsEmpty)y++;
        local move={Done=false,Actor=actor};f.Move.push(move);
        ::Tactical.getNavigator().teleport(actor,::Tactical.getTileSquare(1,y++),function(entity,tag){tag.Done=true;},move,false,3.0);
    }
};
B.register("audit.combat_setup",function(args){
    local A=::OECombatAudit,O=::OldExchangeRuntime,c=O.Store.capture(),old=c.State;
    if(old.JobStatus=="active"){
        local oldTown=::World.getEntityByID(old.Anchor);if(oldTown==null)throw "Previous native anchor absent";
        ::World.State.getPlayer().setPos(oldTown.getTile().Pos);
        if(!O.Service.abandon({Epoch=O.Epoch,Visit=old.Visit,Revision=old.Revision}).OK)throw "Previous native job not abandoned";
        O.Native.cleanup(O.Store.capture().State);c=O.Store.capture();
    }
    local town=null;foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer()){town=t;break;}
    if(town==null)throw "Native appointment town absent";
    ::World.State.getPlayer().setPos(town.getTile().Pos);
    local s=O.Core.defaults();s.Seed=old.Seed;s.CaseToken=old.CaseToken;
    if(!O.Core.intro(s,10,true) || !O.Core.open(s,O.Native.day(),town.getID(),town.getName(),0))throw "Synthetic appointment refused";
    O.Native.prepareStock(s);O.Store.save(c,s);
    local result=O.Service.acceptJob({Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision,Kind="recovery"});
    if(!result.OK)throw result.Message;
    s=O.Store.capture().State;local party=::World.getEntityByID(s.JobParty);
    return {Account=s,Troops=party.getTroops().len(),Tier=s.JobTier,Party=party.getID(),Orders=party.getController().m.Orders.len()};
});
B.register("audit.combat_start",function(args){
    local A=::OECombatAudit,O=::OldExchangeRuntime,w=::World.State,s=O.Store.capture().State,
        target=::World.getEntityByID(s.JobParty),tile=A.isolated(),mode=args.Mode;
    if(["escape","retreat","unrelated","allied","victory"].find(mode)==null)throw "Unknown native branch";
    w.getPlayer().setPos(tile.Pos);w.getPlayer().setVisibilityMult(1.0);
    local enemy=target,ally=null;
    if(mode=="unrelated"){
        enemy=::World.spawnEntity("scripts/entity/world/party",tile.Coords);
        enemy.setFaction(::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits).getID());
        local troop=clone ::Const.World.Spawn.Troops.BanditThug;troop.Variant <- 0;troop.Name <- "";
        troop.Party <- ::WeakTableRef(enemy);troop.Faction <- enemy.getFaction();enemy.getTroops().push(troop);
    }else target.setPos(tile.Pos);
    if(mode=="allied"){
        ally=::World.spawnEntity("scripts/entity/world/party",tile.Coords);
        local faction=::World.FactionManager.getFactionOfType(::Const.FactionType.Settlement);
        faction.addPlayerRelation(100-faction.getPlayerRelation(),"Declared allied combat fixture");
        ally.setFaction(faction.getID());ally.updatePlayerRelation();
        local troop=clone ::Const.World.Spawn.Troops.BanditThug;troop.Variant <- 0;troop.Name <- "";
        troop.Party <- ::WeakTableRef(ally);troop.Faction <- ally.getFaction();ally.getTroops().push(troop);
    }
    A.Fight={Mode=mode,Target=target,Enemy=enemy,Ally=ally,Phase=0,Next=0.0,Move=[],Before=s,BattleResult=0};
    B.TacticalStep=function(state){
        local A=::OECombatAudit,B=::AgentBridge,f=A.Fight,now=::Time.getRealTimeF();
        if(::Time.getRound()<1 || now<f.Next)return;
        state.m.IsAIPaused=true;
        if(f.Phase==0){f.Phase=10;f.Next=now+2.5;return;}
        if(f.Phase==10){f.Phase=1;return;}
        if(f.Phase==2){
            if(f.Mode=="escape")A.moveOut(::Tactical.Entities.getAllHostilesAsArray());
            else if(f.Mode=="retreat")A.moveOut(::World.getPlayerRoster().getAll());
            else {
                local killer=::World.getPlayerRoster().getAll()[0];
                if(f.Mode=="allied"){
                    killer=null;foreach(row in ::Tactical.Entities.getAllInstancesAsArray())
                        if(row.isAlive() && row.getWorldTroop()!=null && B.unwrap(row.getWorldTroop().Party)==f.Ally){killer=row;break;}
                    if(killer==null)throw "Actual allied tactical participant absent";
                }
                f.Killer <- killer;f.Skill <- A.attack(killer);f.Kills <- [];
                foreach(enemy in ::Tactical.Entities.getAllHostilesAsArray())if(enemy.isAlive())f.Kills.push(enemy);
                f.Phase=20;f.Next=now+1.5;return;
            }
            f.Phase=3;f.Next=now+0.8;return;
        }
        // Let the native turn bar finish its entity-data callback before the
        // next forced death. Simultaneous fixture kills can race its queries.
        if(f.Phase==20){
            if(f.Kills.len()>0){local enemy=f.Kills.remove(0);if(enemy.isAlive())enemy.kill(f.Killer,f.Skill,::Const.FatalityType.None,true);f.Next=now+1.5;return;}
            f.Phase=3;f.Next=now+2.0;return;
        }
        if(f.Phase==3){foreach(move in f.Move)if(!move.Done)return;foreach(move in f.Move)move.Actor.retreat();f.Phase=4;f.Next=now+1.0;return;}
        if(f.Phase==4 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()){
            f.BattleResult=::Tactical.Entities.getCombatResult();state.tactical_combat_result_screen_onLeavePressed();
            f.Phase=5;B.TacticalStep=null;
        }
    };
    B.fixtureBattle(enemy,"OECombatBoundaryAudit");
    return {Mode=mode,Target=s.JobParty,Troops=target.getTroops().len(),Day=O.Native.day()};
});
B.register("audit.combat_phase",function(args){return ::OECombatAudit.Fight.Phase;},"owned");
B.register("audit.combat_finish",function(args){if(::OECombatAudit.Fight.Phase!=1)throw "Native battle not ready";::OECombatAudit.Fight.Phase=2;return true;},"owned");
B.register("audit.combat_result",function(args){
    local f=::OECombatAudit.Fight,O=::OldExchangeRuntime,s=O.Store.capture().State;
    return {Mode=f.Mode,Result=f.BattleResult,Before=f.Before,After=s,TargetAlive=f.Target.isAlive(),
        TargetTroops=f.Target.isAlive() ? f.Target.getTroops().len():0};
});
B.register("audit.combat_wait_state",function(args){
    local O=::OldExchangeRuntime,s=O.Store.capture().State,p=::World.getEntityByID(s.JobParty),orders=[];
    if(p!=null && p.isAlive())foreach(order in p.getController().m.Orders)orders.push({ID=order.getID(),Time=order.m.Time,Start=order.m.Start});
    return {Account=s,Alive=p!=null && p.isAlive(),Orders=orders};
});
