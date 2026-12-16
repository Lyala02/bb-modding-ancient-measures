// Disposable source-bound fixtures. Normal packages contain none of these actions.
::OE050Audit <- {Checks=[],Fight=null,ArtMoves=[],
    function pressureState(input){
        local O=::OldExchangeRuntime,C=O.Codec,s=C.copy(input),repeat=function(text,count){local out="";for(local i=0;i<count;i++)out+=text;return out;};
        s.Visit=::Math.max(4,s.Visit);s.Notice=repeat("S",512);s.JobPlace=repeat("p",512);
        foreach(i in [0,1,2]){s["O"+i+"_Details"]=repeat("d",2048);s["O"+i+"_Text"]=repeat("t",512);s["O"+i+"_Name"]=repeat("N",100);s["O"+i+"_Icon"]="ui/items/old_exchange/narrowblade_70x70.png";}
        s.ReportCount=4;for(local i=0;i<4;i++)foreach(k,v in {Visit=s.Visit-i,Target=100,Kind="survey",Category="",Name=repeat("r",100),Day=s.Opened,Place=repeat("p",160)})s["P"+i+"_"+k]=v;
        s.ReceiptCount=8;for(local i=0;i<8;i++){s["R"+i+"_Amount"]=1;s["R"+i+"_Reason"]=repeat("r",160);}
        local owner=repeat("a",48),template={ID=owner+":"+repeat("b",48),Owner=owner,Revision=1,Price=1,Status="open",Category="special",Data={Secret=repeat("\xc3\xa9",200)},Source=repeat("s",97),
            Items=[{Script="scripts/items/weapons/arming_sword",ID="weapon.arming_sword",Count=1,Variant=0,Roll={Padding=""}}],Name=repeat("N",100),Icon="ui/items/old_exchange/narrowblade_70x70.png",Details="Synthetic maximum-envelope quote; missing provider deliberately prevents collection."};
        while(C.pack(template).len()<1536)template.Items[0].Roll.Padding+="p";
        this.require(C.pack(template).len()==1536,"maximum native pressure descriptor");
        local orders=[],retired=[];
        for(local i=0;i<6;i++){local q=C.copy(template);q.ID=owner+":"+repeat("b",46)+"g"+i;s["Goods"+i]=O.Stock.bounded(q);}
        for(local i=0;i<8;i++){local q=C.copy(template);q.ID=owner+":"+repeat("b",46)+"o"+i;orders.push(q);}
        for(local i=0;i<56;i++)retired.push(owner+":"+repeat("b",44)+format("%04d",i));
        s.StockOrders=C.pack(orders);s.StockFulfilled=C.pack(retired);return s;
    },
    function require(value,label){if(!value)throw "OE050: "+label;this.Checks.push(label);},
    function request(){local O=::OldExchangeRuntime,s=O.Store.capture().State;return {Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision};},
    function stash(){return ::World.Assets.getStash();},
    function find(slug){foreach(item in this.stash().getItems())if(item!=null && item.getFlags().get("OE050.Pattern")==slug)return item;throw "Missing sample "+slug;},
    function bro(role){foreach(bro in ::World.getPlayerRoster().getAll())if(bro.getFlags().get("OE050.Role")==role)return bro;throw "Missing actor "+role;},
    function emptyHands(bro){foreach(slot in [::Const.ItemSlot.Mainhand,::Const.ItemSlot.Offhand,::Const.ItemSlot.Ammo]){local item=bro.getItems().getItemAtSlot(slot);if(item!=null){bro.getItems().unequip(item);this.require(this.stash().add(item)!=null,"returned equipped item");}}},
    function appointment(){
        local O=::OldExchangeRuntime,c=O.Store.capture(),s=c.State,town=null;
        foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer()){town=t;break;}
        if(town==null)throw "No allied appointment town";
        town.setDiscovered(true);::World.State.getPlayer().setPos(town.getTile().Pos);
        local day=O.Native.day();
        if(!s.Unlocked)this.require(O.Core.intro(s,10,true),"supplied introductory account");
        s.Expires=0;s.NextVisit=day;s.BrokerDue=day;
        this.require(O.Core.open(s,day,town.getID(),town.getName(),0),"supplied appointment");
        O.Native.prepareStock(s);if(s.Balance<1000)O.Core.add(s,1000-s.Balance,day,"Supplied native audit resources");
        this.require(O.Store.save(c,s),"appointment committed");return s;
    },
    function snapshot(){
        local O=::OldExchangeRuntime,items=[],brothers=[];
        foreach(item in this.stash().getItems())if(item!=null && (typeof item.getFlags().get("OE050.Pattern")=="string" || typeof item.getFlags().get("OE050.Refit")=="string")) {
            local upgrade=O.Native.hasMethod(item,"getUpgrade") ? item.getUpgrade():null;
            items.push({Role=typeof item.getFlags().get("OE050.Pattern")=="string" ? item.getFlags().get("OE050.Pattern"):item.getFlags().get("OE050.Refit"),ID=item.getID(),Variant=item.getVariant(),
                Roll=O.Native.stockRoll(item,"fixed"),Condition=item.getCondition(),Ammo=O.Native.hasMethod(item,"getAmmo") ? item.getAmmo():0,
                Upgrade=upgrade==null ? "":upgrade.getID(),UpgradeWeight=upgrade==null ? 0:upgrade.m.StaminaModifier});
        }
        items.sort(@(a,b)a.Role<=>b.Role);
        foreach(bro in ::World.getPlayerRoster().getAll())if(typeof bro.getFlags().get("OE050.Role")=="string") {
            local effect=bro.getSkills().getSkillByID("effects.oe_exchange_draught"),p=bro.getCurrentProperties();
            brothers.push({Role=bro.getFlags().get("OE050.Role"),Name=bro.getName(),Dose=effect==null ? -1:effect.m.OEDose,Counting=effect!=null && effect.m.OECountingBattle,
                Melee=p.MeleeSkill,Ranged=p.RangedSkill,Resolve=p.Bravery,Initiative=p.Initiative,Stamina=p.Stamina,Defense=p.MeleeDefense,
                Weapon=bro.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand)==null ? "":bro.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand).getID()});
        }
        brothers.sort(@(a,b)a.Role<=>b.Role);return {Raw=O.Store.capture().Raw,Items=items,Brothers=brothers};
    }
};
local A=::OE050Audit,B=::AgentBridge;
{
    // Session-only free claim; the separately built example owns this native class.
    local d={Revision=1,Channel="order",Limit="company_once",Category="special",Price=0,Free=true,MinDay=0,
        Items=[{Script="scripts/items/misc/oe_example_sealed_compass",ID="misc.oe_example_sealed_compass",Count=1}],Configure=function(item,data){item.configure(data);}};
    A.require(::OldExchange.Stock.registerOffer("mod_exchange_order_example:free_native",d).OK,"session free order registered");
}
B.register("oe050.environment",function(args){local mode=::Settings.getVideoMode();return {Video={Width=mode.Width,Height=mode.Height,Fullscreen=mode.Fullscreen,Borderless=mode.Borderless,UIScale=mode.UIScale},Audio={Master=::Settings.getSoundVolume(::Const.Sound.Channel.Master),Music=::Settings.getSoundVolume(::Const.Sound.Channel.Music),Effects=::Settings.getSoundVolume(::Const.Sound.Channel.Effects),Ambience=::Settings.getSoundVolume(::Const.Sound.Channel.Ambience)},Version=::OldExchangeRuntime.Version};},"any");
B.register("oe050.isolation",function(args){::AgentBridge.IsolateAI=args.Enabled;::AgentBridge.IsolateEvents=args.Enabled;::AgentBridge.SuppressAutosaves=args.Enabled;return true;},"any");
B.register("oe050.calendar",function(args){
    ::AgentBridge.IsolateAI=true;::AgentBridge.IsolateEvents=true;::AgentBridge.SuppressAutosaves=true;
    ::World.State.getPlayer().setVisibilityMult(0.0);::World.State.m.AIEngageCallback=null;
    ::AgentBridge.waitDay(90,function(w){
        if(::World.Assets.getMoney()<10000)::World.Assets.addMoney(100000);
        if(::World.Assets.getFood()<50){local food=::new("scripts/items/supplies/bread_item");food.setAmount(100);::World.Assets.getStash().add(food);::World.Assets.updateFood();}
        foreach(bro in ::World.getPlayerRoster().getAll())bro.improveMood(5.0,"Disposable audit calendar fixture");
    });return ::AgentBridge.Jobs.len();
});
B.register("oe050.setup",function(args){
    local a=::OE050Audit;
    ::OEReview.EnableSetting.set(true,false,false);a.require(!::OEReview.permitted(),"review companion refuses ordinary campaign");::OEReview.EnableSetting.set(false,false,false);
    foreach(row in [["shooter",6],["courage",7],["breath",8],["guard",9],["reserve",20],["smith",10]]) {
        local temporary=::World.getTemporaryRoster();a.require(temporary.getSize()==0,"unoccupied temporary roster");
        local bro=temporary.create("scripts/entity/tactical/player");bro.setStartValuesEx(["militia_background"]);bro.setName("Review "+row[0]);bro.setTitle("");
        bro.getBackground().buildDescription(true);bro.getFlags().set("OE050.Role",row[0]);bro.getFlags().set("OE05.ReviewBrother",true);
        // Controlled property comparisons exclude random trait interactions; native drug checks still run.
        foreach(trait in clone bro.getSkills().getAllSkillsOfType(::Const.SkillType.Trait))if(trait.getID().find("trait.")==0)bro.getSkills().removeByID(trait.getID());
        ::World.getPlayerRoster().add(bro);temporary.remove(bro);bro.onHired();bro.setPlaceInFormation(row[1]);bro.getSkills().update();
    }
    local s=a.appointment();return {Day=::OldExchangeRuntime.Native.day(),Visit=s.Visit,Balance=s.Balance,DLC=::OldExchangeRuntime.Native.stockDLC(),Definitions=::OldExchange.Stock.listDefinitions().len()};
});
B.register("oe050.items",function(args){
    local a=::OE050Audit,O=::OldExchangeRuntime,S=O.Stock,results=[];
    foreach(meta in S.listDefinitions("mod_old_exchange")) {
        local d=S.Definitions[meta.ID],c=O.Store.capture(),s=c.State;
        if(!S.eligible(d,s,O.Native))continue;
        local q=S.prepare(d,s,O.Native);s.Goods0=S.bounded(q);a.require(O.Store.save(c,s),"quoted "+meta.ID);
        local before=clone a.stash().getItems(),balance=s.Balance,r=a.request();r.Channel <- "goods";r.Index <- 0;
        local reply=O.Service.purchase(r);a.require(reply.OK,"purchase "+meta.ID+": "+reply.Message);
        local after=O.Store.capture().State;a.require(after.Balance==balance-d.Price,"one debit "+meta.ID);
        local added=0;foreach(item in a.stash().getItems())if(item!=null && before.find(item)==null){
            item.getFlags().set("OE050.Pattern",meta.ID.slice(meta.ID.find(":")+1)+"-"+added);added++;
            a.require(item.getTooltip().len()>0,"native tooltip "+meta.ID);
        }
        local expected=0;foreach(row in d.Items)expected+=row.Count;a.require(added==expected,"exact native quantity "+meta.ID);
        local raw=O.Store.capture().Raw;a.require(!O.Service.purchase(r).OK && O.Store.capture().Raw==raw,"duplicate refused "+meta.ID);
        results.push({ID=meta.ID,Count=added,Price=d.Price});
    }
    return {Goods=results,Checks=a.Checks.len()};
});
B.register("oe050.equipment",function(args){
    local a=::OE050Audit,O=::OldExchangeRuntime,bro=a.bro("smith"),results=[];a.emptyHands(bro);
    foreach(meta in O.Stock.listDefinitions("mod_old_exchange"))if(meta.Category=="weapon" && meta.ID.find("mod_old_exchange:famed_")!=0) {
        local suffix=meta.ID.slice(meta.ID.find(":")+1),item=a.find(suffix+"-0");
        a.stash().remove(item);a.require(bro.getItems().equip(item),"native equip "+suffix);bro.getSkills().update();
        local skills=[];foreach(skill in bro.getSkills().getAllSkillsOfType(::Const.SkillType.Active))if(O.Native.unwrap(skill.getItem())==item)skills.push({ID=skill.getID(),AP=skill.getActionPointCost(),Fatigue=skill.getFatigueCost(),Direct=skill.getDirectDamage(),Range=skill.getMaxRange()});
        a.require(skills.len()>0,"native active binding "+suffix);
        if(suffix=="narrowblade")a.require(bro.getSkills().getAttackOfOpportunity().getID()=="actives.slash" && fabs(bro.getSkills().getAttackOfOpportunity().getDirectDamage()-0.25)<0.0001,"Riposte uses modified native Slash");
        if(suffix=="watch_hook") {
            local defense=bro.getCurrentProperties().MeleeDefense;bro.getItems().unequip(item);bro.getSkills().update();
            a.require(bro.getCurrentProperties().MeleeDefense==defense-3,"hook unequip removes defense");
            a.require(bro.getItems().addToBag(item),"hook native bag");bro.getSkills().update();a.require(bro.getCurrentProperties().MeleeDefense==defense-3,"hook bag grants no defense");bro.getItems().removeFromBag(item);
        } else bro.getItems().unequip(item);
        a.require(a.stash().add(item)!=null,"returned tested weapon "+suffix);results.push({ID=meta.ID,Skills=skills});
    }
    foreach(row in [["counterweight_mace","perk_mastery_mace","actives.knock_out",23],["seamknife","perk_mastery_dagger","actives.puncture",18],["blackwood_bow","perk_mastery_bow","actives.aimed_shot",22]]) {
        local item=a.find(row[0]+"-0");a.stash().remove(item);a.require(bro.getItems().equip(item),"mastery weapon equipped");
        local perk=::new("scripts/skills/perks/"+row[1]);bro.getSkills().add(perk);bro.getSkills().update();
        local skill=bro.getSkills().getSkillByID(row[2]);a.require(skill.m.FatigueCost==row[3] && skill.m.FatigueCostMult==::Const.Combat.WeaponSpecFatigueMult,"native mastery fatigue "+row[0]);
        bro.getSkills().removeByID(perk.getID());bro.getItems().unequip(item);a.stash().add(item);
    }
    foreach(row in [["close_cast_net","actives.throw_net",23],["quick_smoke_pot","actives.throw_smoke_bomb",18]]) {
        local item=a.find(row[0]+"-0");a.emptyHands(bro);a.stash().remove(item);a.require(bro.getItems().equip(item),"native tool equip "+row[0]);bro.getSkills().update();
        local active=bro.getSkills().getSkillByID(row[1]);a.require(active!=null && active.getMaxRange()==2 && active.m.FatigueCost==row[2],"native tool tradeoff "+row[0]);bro.getItems().unequip(item);a.stash().add(item);
    }
    return {Weapons=results,Checks=a.Checks.len()};
});
B.register("oe050.refits",function(args){
    local a=::OE050Audit,O=::OldExchangeRuntime,results=[];
    foreach(suffix in ["mail_gussets","waxed_quilting","balanced_strapping","cross_stitched_lining","runners_padding","butted_plates"]) {
        a.appointment();local upgrade=a.find(suffix+"-0"),donor=::new("scripts/items/armor/mail_hauberk"),recipient=::new("scripts/items/armor/named/heraldic_mail_armor");
        a.stash().remove(upgrade);donor.setUpgrade(upgrade);donor.getFlags().set("OE050.Refit",suffix+"-donor");recipient.getFlags().set("OE050.Refit",suffix+"-recipient");a.stash().add(donor);a.stash().add(recipient);
        local view=O.Service.view(),r=a.request();r.Index <- 2;r.Donor <- 0;r.Recipient <- 0;
        foreach(piece in view.Refit.Donors)if(piece.Name==donor.getName() && piece.Upgrade==upgrade.getName())r.Donor=piece.Token;
        foreach(piece in view.Refit.Recipients)if(piece.Name==recipient.getName())r.Recipient=piece.Token;
        // Tokens authorize exact objects; duplicate native names are deliberately disambiguated below.
        foreach(entry in O.Refit.Context.Entries){if(entry.Item==donor)r.Donor=entry.Token;if(entry.Item==recipient)r.Recipient=entry.Token;}
        local balance=O.Store.capture().State.Balance,reply=O.Service.purchase(r);a.require(reply.OK,"native transfer "+suffix+": "+reply.Message);
        a.require(donor.getUpgrade()==null && recipient.getUpgrade()==upgrade && O.Native.unwrap(upgrade.getArmor())==recipient,"exact attachment transferred "+suffix);
        a.require(O.Store.capture().State.Balance==balance-1,"one Tally transfer "+suffix);
        local raw=O.Store.capture().Raw;a.require(!O.Service.purchase(r).OK && O.Store.capture().Raw==raw,"repeat transfer refused "+suffix);
        results.push({ID=upgrade.getID(),Donor=donor.getArmorMax(),Recipient=recipient.getArmorMax(),Weight=recipient.m.StaminaModifier});
    }
    return {Transfers=results,Checks=a.Checks.len()};
});
B.register("oe050.orders",function(args){
    local a=::OE050Audit,O=::OldExchangeRuntime,S=::OldExchange.Stock;a.appointment();
    a.require(S.publishOrder("mod_exchange_order_example:sealed_compass","chapter_three",{Chapter=3,Hidden="private native payload"}).OK,"public native story reservation");
    local view=O.Service.view();a.require(O.Codec.pack(view).find("private native payload")==null,"private native payload concealed");
    local r=a.request();r.Channel <- "order";r.Index <- "mod_exchange_order_example:sealed_compass";
    local before=O.Store.capture().State.Balance;a.require(O.Service.purchase(r).OK,"native configured order purchased");
    a.require(S.getOrderStatus(r.Index).Status=="purchased" && O.Store.capture().State.Balance==before-2,"native configured order receipt");
    local found=null;foreach(item in a.stash().getItems())if(item!=null && item.getID()=="misc.oe_example_sealed_compass")found=item;
    a.require(found!=null && found.getFlags().get("mod_exchange_order_example.Chapter")==3,"provider native item flags");found.getFlags().set("OE050.Pattern","provider-compass");
    local raw=O.Store.capture().Raw;a.require(S.publishOrder(r.Index,"duplicate",{Chapter=3}).Code=="purchased" && O.Store.capture().Raw==raw,"native company-once duplicate refused");
    a.require(S.publishOrder("mod_exchange_order_example:free_native","free",{Chapter=4}).OK,"native free order reserved");
    r=a.request();r.Channel <- "order";r.Index <- "mod_exchange_order_example:free_native";before=O.Store.capture().State.Balance;
    local receipts=O.Store.capture().State.ReceiptCount;a.require(O.Service.purchase(r).OK && O.Store.capture().State.Balance==before && O.Store.capture().State.ReceiptCount==receipts,"native free order has no financial entry");
    // A second independent provider joins the same rotating-goods settlement path.
    local c=O.Store.capture(),s=c.State,saved=s.Goods0,d=O.Stock.Definitions["mod_exchange_armory_example:field_axe"];
    s.Goods0=O.Stock.bounded(O.Stock.prepare(d,s,O.Native));a.require(O.Store.save(c,s),"external rotating provider quoted");
    local inventory=clone a.stash().getItems();before=s.Balance;r=a.request();r.Channel <- "goods";r.Index <- 0;
    a.require(O.Service.purchase(r).OK && O.Store.capture().State.Balance==before-2,"external rotating provider purchased");
    found=null;foreach(item in a.stash().getItems())if(item!=null && inventory.find(item)==null)found=item;
    a.require(found!=null && found.getID()=="weapon.oe_example_field_axe","external rotating provider exact native class");found.getFlags().set("OE050.Pattern","provider-axe");
    raw=O.Store.capture().Raw;a.require(!O.Service.purchase(r).OK && O.Store.capture().Raw==raw,"external rotating duplicate refused");
    c=O.Store.capture();s=c.State;s.Goods0=saved;O.Core.advance(s);a.require(O.Store.save(c,s),"supplied goods selection restored after provider fixture");
    return {Status=S.getOrderStatus("mod_exchange_order_example:free_native"),ExternalRotation=true,Checks=a.Checks.len()};
});
B.register("oe050.draughts",function(args){
    local a=::OE050Audit,rows=[];
    foreach(i,role in ["shooter","courage","breath","guard","reserve"]) {
        local slug=["stillhand_draught","bitter_courage","long_breath","guards_cordial","stillhand_draught"][i],bro=a.bro(role),bottle=a.find(slug+(i==4 ? "-1":"-0")),p=bro.getCurrentProperties(),flags=bro.getFlags(),used=flags.getAsInt("PotionsUsed");
        local before={Melee=p.MeleeSkill,Ranged=p.RangedSkill,Resolve=p.Bravery,Initiative=p.Initiative,Stamina=p.Stamina,Defense=p.MeleeDefense};
        ::World.State.m.CharacterScreen.general_onEquipStashItem([bro.getID(),bottle.getInstanceID()]);
        a.require(a.stash().getItems().find(bottle)==null,"native screen consumes accepted bottle "+role);
        a.require(!bottle.onUse(bro) && flags.getAsInt("PotionsUsed")==used+1,"native group duplicate preserves vanilla drug counter "+role);bro.getSkills().update();p=bro.getCurrentProperties();
        local after={Melee=p.MeleeSkill,Ranged=p.RangedSkill,Resolve=p.Bravery,Initiative=p.Initiative,Stamina=p.Stamina,Defense=p.MeleeDefense};
        a.require(bro.getSkills().hasSkill("effects.oe_exchange_draught"),"native serialized effect admitted "+role);rows.push({Role=role,Before=before,After=after});
    }return rows;
},"owned");
B.register("oe050.snapshot",function(args){return ::OE050Audit.snapshot();},"owned");
B.register("oe050.pressure",function(args){local a=::OE050Audit,O=::OldExchangeRuntime,c=O.Store.capture(),s=a.pressureState(c.State),raw=O.Store.encode(s);
    a.require(raw.len()>32768 && raw.len()<=O.Store.MaximumBytes,"native pressure exceeds old ceiling safely");a.require(O.Store.save(c,s),"native pressure fixture stored");return {Raw=raw,Bytes=raw.len()};
});
B.register("oe050.combat_start",function(args){
    local a=::OE050Audit,B=::AgentBridge,w=::World.State,tile=null,size=::World.getMapSize();
    for(local x=4;x<size.X-4 && tile==null;x+=3)for(local y=4;y<size.Y-4;y+=3){local t=::World.getTileSquare(x,y);
        if([::Const.World.TerrainType.Ocean,::Const.World.TerrainType.Shore,::Const.World.TerrainType.Mountains].find(t.Type)!=null)continue;
        if(::World.getAllEntitiesAtPos(t.Pos,::Const.World.CombatSettings.CombatPlayerDistance*4.0).len()==0){tile=t;break;}}
    a.require(tile!=null,"isolated combat site");w.getPlayer().setPos(tile.Pos);w.getPlayer().setVisibilityMult(1.0);
    local party=::World.spawnEntity("scripts/entity/world/party",tile.Coords);party.setFaction(::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits).getID());
    local troop=clone ::Const.World.Spawn.Troops.BanditThug;troop.Variant <- 0;troop.Name <- "";troop.Party <- ::WeakTableRef(party);troop.Faction <- party.getFaction();party.getTroops().push(troop);
    a.Fight={Phase=0,Mode=args.Mode,Next=0.0,Move=[],Enemies=[],Result=0,Observed=[]};
    B.TacticalStep=function(state){
        local a=::OE050Audit,f=a.Fight,now=::Time.getRealTimeF();if(::Time.getRound()<1 || now<f.Next)return;state.m.IsAIPaused=true;
        if(f.Phase==0){f.Phase=10;f.Next=now+3.0;return;}
        if(f.Phase==10){
            foreach(role in ["shooter","courage","breath","guard","reserve"]){local bro=a.bro(role),effect=bro.getSkills().getSkillByID("effects.oe_exchange_draught");
                a.require(effect!=null && effect.m.OECountingBattle==bro.isPlacedOnMap(),"real deployment dose ownership "+role);f.Observed.push({Role=role,Placed=bro.isPlacedOnMap(),Counting=effect.m.OECountingBattle});}
            a.require(!a.bro("reserve").isPlacedOnMap(),"reserve was not deployed");f.Phase=1;return;
        }
        if(f.Phase==2){
            local killer=::World.getPlayerRoster().getAll()[0];f.Killer <- killer;f.Skill <- null;
            foreach(skill in killer.getSkills().getAllSkillsOfType(::Const.SkillType.Active))if(skill.isAttack()){f.Skill=skill;break;}
            a.require(f.Skill!=null,"native cleanup attack");
            if(f.Mode=="retreat") {
                local y=2;foreach(bro in ::World.getPlayerRoster().getAll())if(bro.isPlacedOnMap()){
                    while(!::Tactical.getTileSquare(1,y).IsEmpty)y++;local move={Done=false,Actor=bro};f.Move.push(move);
                    ::Tactical.getNavigator().teleport(bro,::Tactical.getTileSquare(1,y++),function(actor,tag){tag.Done=true;},move,false,3.0);}
                f.Phase=3;f.Next=now+1.0;return;
            }
            foreach(enemy in ::Tactical.Entities.getAllHostilesAsArray())if(enemy.isAlive())f.Enemies.push(enemy);
            if(f.Mode=="death"){local bro=a.bro("guard"),enemy=f.Enemies[0],skill=null;foreach(s in enemy.getSkills().getAllSkillsOfType(::Const.SkillType.Active))if(s.isAttack()){skill=s;break;}
                bro.kill(enemy,skill,::Const.FatalityType.None,true);f.Next=now+2.0;}
            f.Phase=20;return;
        }
        if(f.Phase==20){
            if(f.Enemies.len()>0){local enemy=f.Enemies.remove(0);if(enemy.isAlive())enemy.kill(f.Killer,f.Skill,::Const.FatalityType.None,true);f.Next=now+2.0;return;}
            f.Phase=4;f.Next=now+2.0;return;
        }
        if(f.Phase==3){foreach(move in f.Move)if(!move.Done)return;foreach(move in f.Move)move.Actor.retreat();f.Phase=4;f.Next=now+1.0;return;}
        if(f.Phase==4 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()){
            f.Result=::Tactical.Entities.getCombatResult();state.tactical_combat_result_screen_onLeavePressed();f.Phase=5;::AgentBridge.TacticalStep=null;
        }
    };
    B.fixtureBattle(party,"OE050CatalogueAudit");return {Mode=args.Mode};
});
B.register("oe050.combat_phase",function(args){return {Phase=::OE050Audit.Fight.Phase,Observed=::OE050Audit.Fight.Observed};},"owned");
B.register("oe050.combat_finish",function(args){::OE050Audit.require(::OE050Audit.Fight.Phase==1,"battle review completed");::OE050Audit.Fight.Phase=2;return true;},"owned");
B.register("oe050.combat_result",function(args){local a=::OE050Audit,rows=[];
    foreach(bro in ::World.getPlayerRoster().getAll())if(typeof bro.getFlags().get("OE050.Role")=="string")rows.push({Role=bro.getFlags().get("OE050.Role"),Dose=bro.getSkills().hasSkill("effects.oe_exchange_draught")});
    return {Mode=a.Fight.Mode,Result=a.Fight.Result,Rows=rows,Checks=a.Checks.len()};
});
B.register("oe050.art",function(args){
    local a=::OE050Audit,slugs=["narrowblade","cartmans_hanger","longpoint_spear","watch_hook","narrowbit_axe","rivet_hammer","counterweight_mace","split_link_flail","seamknife","travellers_crossbow","blackwood_bow","broadhead_javelins"],roles=["shooter","courage","breath","guard","smith"];
    if(::Tactical.isActive() && args.Page==0) {
        a.ArtMoves=[];local tiles=[],size=::Tactical.getMapSize();
        foreach(i,role in roles){local tile=null,x=4+i*4;
            for(local y=6;y<size.Y-3;y++)if(::Tactical.getTileSquare(x,y).IsEmpty){tile=::Tactical.getTileSquare(x,y);break;}
            a.require(tile!=null,"empty tactical art tile");tiles.push(tile);local move={Done=false};a.ArtMoves.push(move);
            ::Tactical.getNavigator().teleport(a.bro(role),tile,function(actor,tag){tag.Done=true;},move,false,3.0);
        }
        ::Tactical.getCamera().zoomTo(1.0,1.0);::Tactical.CameraDirector.addMoveToTileEvent(0.0,tiles[2]);
    }
    local results=[];foreach(i,role in roles){local index=args.Page*5+i;if(index>=slugs.len())break;local bro=a.bro(role),item=a.find(slugs[index]+"-0");a.emptyHands(bro);a.stash().remove(item);a.require(bro.getItems().equip(item),"native rendered weapon "+slugs[index]);
        local sprite=bro.getSprite("arms_icon");a.require(sprite.HasBrush && sprite.Visible && sprite.getBrush().Name==item.m.ArmamentIcon,"actual visible native armament sprite "+slugs[index]);
        results.push({Role=role,Weapon=item.getID(),Brush=bro.getItems().getAppearance().Weapon});}
    return results;
},"owned");
B.register("oe050.art_ready",function(args){foreach(move in ::OE050Audit.ArtMoves)if(!move.Done)return false;return true;},"owned");
B.register("oe050.open",function(args){return ::OldExchangeRuntime.UI.open();});
B.register("oe050.ui_fixture",function(args){
    local a=::OE050Audit,O=::OldExchangeRuntime,s=a.appointment(),c=O.Store.capture();s=c.State;
    s.Broker=args.Broker;O.Native.prepareStock(s);
    // Persist representative rows, including a genuine native saved named roll, for screenshot review.
    local ids=["narrowblade","blackwood_bow","mail_gussets","stillhand_draught","close_cast_net","famed_sword"];
    foreach(i,suffix in ids){local id="mod_old_exchange:"+suffix;if(!(id in O.Stock.Definitions))continue;s["Goods"+i]=O.Stock.bounded(O.Stock.prepare(O.Stock.Definitions[id],s,O.Native));}
    s.ReportCount=1;foreach(k,v in {Visit=1,Target=s.Anchor,Kind="survey",Category="",Name="Supplied survey example",Day=O.Native.day(),Place="An explicitly supplied company account display fixture"})s["P0_"+k]=v;
    a.require(O.Store.save(c,s),"saved visual rows");return O.Service.view();
});
B.register("oe050.review_prepare",function(args){
    local a=::OE050Audit,O=::OldExchangeRuntime;
    // Final human checkpoints use only normal mod/native item classes.
    foreach(item in clone a.stash().getItems())if(item!=null) {
        local role=item.getFlags().get("OE050.Pattern"),refit=item.getFlags().get("OE050.Refit");
        if(item.getID()=="misc.oe_example_sealed_compass" || item.getID()=="weapon.oe_example_field_axe" || typeof refit=="string"
            || (typeof role=="string" && role.find("famed_")!=0 && role.find("native_")!=0))a.stash().remove(item);
    }
    ::World.Flags.set("OE05.Review",true);::OEReview.EnableSetting.set(true,false,false);::OEReview.request("supplies");::OEReview.tick();::OEReview.request("meeting");::OEReview.tick();
    ::OEReview.EnableSetting.set(false,false,false);
    foreach(meta in O.Stock.listDefinitions("mod_old_exchange")) {
        local d=O.Stock.Definitions[meta.ID];if(d.Items.len()!=1 || d.Items[0].Script.find("/oe_")==null)continue;
        local suffix=meta.ID.slice(meta.ID.find(":")+1),index=0;
        foreach(item in a.stash().getItems())if(item!=null && item.getFlags().get("OE05.ReviewItem")==true && item.getID()==d.Items[0].ID)item.getFlags().set("OE050.Pattern",suffix+"-"+index++);
    }
    local donor=::new("scripts/items/armor/mail_hauberk"),recipient=::new("scripts/items/armor/named/heraldic_mail_armor");
    donor.setUpgrade(::new("scripts/items/armor_upgrades/oe_mail_gussets"));donor.getFlags().set("OE050.Refit","review-donor");recipient.getFlags().set("OE050.Refit","review-recipient");
    a.require(a.stash().add(donor)!=null && a.stash().add(recipient)!=null,"clean human transfer pair");
    foreach(bro in ::World.getPlayerRoster().getAll())bro.getSkills().removeByID("effects.oe_exchange_draught");
    local c=O.Store.capture(),s=c.State;if(s.Balance>30)O.Core.pay(s,s.Balance-30,O.Native.day(),"Removed supplied audit surplus");
    foreach(i,suffix in ["narrowblade","blackwood_bow","mail_gussets","stillhand_draught","close_cast_net","famed_sword"])s["Goods"+i]=O.Stock.bounded(O.Stock.prepare(O.Stock.Definitions["mod_old_exchange:"+suffix],s,O.Native));
    a.require(O.Store.save(c,s),"human review uses normal definitions only");
    ::World.State.getPlayer().setVisibilityMult(1.0);::World.getCamera().moveTo(::World.State.getPlayer());::World.State.setPause(true);
    return {Review=::World.Flags.get("OE05.Review"),Enabled=::OEReview.Enabled,Slots=O.Native.slots(),Balance=O.Store.capture().State.Balance};
});
