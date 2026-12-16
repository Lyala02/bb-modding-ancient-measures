// Optional human review controls. Not part of the normal Exchange package.
local mod=::Hooks.register("mod_exchange_review_example","1.0.0","Exchange Review Companion");
mod.require("mod_modern_hooks >= 0.6.0","mod_msu >= 1.9.0","mod_old_exchange >= 0.5.0");
mod.queue(">mod_old_exchange",">mod_msu",function() {
    ::OEReview <- {
        Enabled=false,Pending=null,EnableSetting=null,Mod=null,
        function permitted() {
            return this.Enabled && ::OldExchangeRuntime.Ready && ::World.Flags.get("OE05.Review")==true
                && !::World.Assets.isIronman() && ::OldExchangeRuntime.Busy==0 && ::OldExchangeRuntime.Native.idle();
        },
        function request(action){if(this.Enabled)this.Pending=action;},
        function tick() {
            if(this.Pending==null || !this.permitted())return;
            local action=this.Pending;this.Pending=null;local O=::OldExchangeRuntime,c=O.Store.capture(),s=c.State;
            if(O.Core.isBlocked(s))return;
            if(action=="supplies") {
                local stash=::World.Assets.getStash(),items=[],owned=[];
                foreach(item in stash.getItems())if(item!=null && item.getFlags().get("OE05.ReviewItem")==true)owned.push(item);
                O.Busy++;
                try {foreach(meta in O.Stock.listDefinitions("mod_old_exchange")) {
                    if(meta.ID.find("mod_old_exchange:native_")==0 || meta.ID.find("mod_old_exchange:famed_")==0)continue;
                    local d=O.Stock.Definitions[meta.ID];
                    if(!O.Stock.eligible(d,s,O.Native) || d.Items.len()!=1 || d.Items[0].Script.find("/oe_")==null)continue;
                    for(local n=0;n<d.Items[0].Count;n++)items.push(O.Native.stockCreate(d.Items[0].Script));
                }
                    if(!O.Store.current(c) || c.Flags.get(O.Store.Key)!=c.Raw)throw "Review company changed";
                    if(O.Native.slots()+owned.len()<items.len())throw "Make room in the review stash first";
                    foreach(item in owned)stash.remove(item);
                    foreach(item in items){item.getFlags().set("OE05.ReviewItem",true);if(stash.add(item)==null)throw "Review stash changed";}
                }catch(e){O.Busy--;throw e;}
                O.Busy--;
                if(!O.Store.current(c))throw "Review company changed";
                if(s.Balance<30)O.Core.add(s,30-s.Balance,O.Native.day(),"Supplied review resources");
                s.Notice="Review fixtures: sample goods replenished; these are supplied resources, not earned progression.";
                O.Core.advance(s);O.Store.save(c,s);
            } else if(action=="meeting") {
                local town=O.Native.anchor(),day=O.Native.day();if(town==null)throw "Travel near a friendly town first";
                s.NextVisit=day;s.Expires=0;s.BrokerDue=day;
                if(!O.Core.open(s,day,town.getID(),town.getName(),0))throw "Review meeting could not open";
                O.Native.prepareStock(s);s.Notice="Review fixture: a broker meeting was supplied.";O.Store.save(c,s);
            } else if(action=="draughts") {
                foreach(bro in ::World.getPlayerRoster().getAll())if(bro.getFlags().get("OE05.ReviewBrother")==true)
                    bro.getSkills().removeByID("effects.oe_exchange_draught");
            }
        }
    };
    local settings=::MSU.Class.Mod("mod_exchange_review_example","1.0.0","Exchange Review Companion"),page=settings.ModSettings.addPage("Review");
    local enable=page.addBooleanSetting("Enable",false,"Enable review actions","Only labelled disposable 0.5 review saves accept these actions. Close menus after choosing an action. Ordinary campaigns and Ironman are refused.");
    ::OEReview.Mod=settings;::OEReview.EnableSetting=enable;
    enable.setPersistence(false);enable.addBeforeChangeCallback(function(value){::OEReview.Enabled=value;if(!value)::OEReview.Pending=null;});
    foreach(row in [["supplies","Replenish sample goods"],["meeting","Supply a broker meeting"],["draughts","Clear review brothers' draughts"]]) {
        local action=row[0],button=page.addButtonSetting(action,null,row[1],"Applies after closing menus, only in the labelled review company. Resources and meetings are explicit fixtures; loading the Before save rolls them back.");
        button.setPersistence(false);button.addBeforeChangeCallback(function(){::OEReview.request(action);});
    }
    mod.hook("scripts/states/world_state",function(q) {
        q.onUpdate=@(__original) function(){local result=__original();try{::OEReview.tick();}catch(e){::logWarning("[Exchange Review] "+e);}return result;};
        q.onBeforeDeserialize=@(__original) function(data){::OEReview.EnableSetting.set(false,false,false);::OEReview.Enabled=false;::OEReview.Pending=null;return __original(data);};
    });
});
