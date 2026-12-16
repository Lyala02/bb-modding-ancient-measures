// Explicit appointment/resources for native UI regression; no organic pacing claim.
::OEReleaseVisual <- {
    function snapshot() {
        local O=::OldExchangeRuntime,gear=[];
        foreach(item in ::World.Assets.getStash().getItems())if(item!=null){
            local role=item.getFlags().get("OERelease.Role");if(role!="donor" && role!="recipient")continue;
            local u=item.getUpgrade();
            gear.push({Role=role,ID=item.getID(),Name=item.getName(),Armor=item.getArmor(),Maximum=item.getArmorMax(),Upgrade=u==null ? "":u.getID()});
        }
        gear.sort(@(a,b)a.Role<=>b.Role);
        return {Raw=O.Store.capture().Raw,Gear=gear};
    }
};
::AgentBridge.register("oe_release.setup",function(args){
    local O=::OldExchangeRuntime,C=O.Core,c=O.Store.capture(),s=C.defaults(),anchor=null,dispatch=null;
    s.CaseToken=c.State.CaseToken;
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer())t.setDiscovered(true);
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer()){
        local d=O.Native.selectDispatch(s,t);if(d!=null){anchor=t;dispatch=d;break;}
        if(anchor==null)anchor=t;
    }
    if(anchor==null)throw "No native broker anchor";
    ::World.State.getPlayer().setPos(anchor.getTile().Pos);
    s.Seed=C.seed("RELEASE-VISUAL");
    if(!C.intro(s,10,true) || !C.open(s,13,anchor.getID(),anchor.getName(),0,dispatch==null ? 0:dispatch.ID,dispatch==null ? "":dispatch.Name))throw "Fixture visit refused";
    if(args.Visit==2 && !C.open(s,31,anchor.getID(),anchor.getName(),0,dispatch==null ? 0:dispatch.ID,dispatch==null ? "":dispatch.Name))throw "Fixture second visit refused";
    // Appointment dates are supplied explicitly, aligned with the paused real world.
    local day=O.Native.day();s.Opened=day;s.Expires=day+5;s.NextVisit=day+18;s.BrokerDue=day;
    C.add(s,6,day,"Supplied UI regression resources");
    if(args.Visit==2){
        O.Catalogue.refit(s);
        local stash=::World.Assets.getStash(),donor=::new("scripts/items/armor/mail_hauberk"),recipient=::new("scripts/items/armor/named/heraldic_mail_armor");
        donor.setUpgrade(::new("scripts/items/armor_upgrades/bone_platings_upgrade"));
        donor.getFlags().set("OERelease.Role","donor");recipient.getFlags().set("OERelease.Role","recipient");
        if(stash.add(donor)==null || stash.add(recipient)==null)throw "Native armor fixture admission";
        // Historical display data is supplied directly. recordReport is the
        // real settlement guard and correctly refuses unrelated/current stock.
        s.ReportCount=1;
        foreach(k,v in {Visit=1,Target=anchor.getID(),Kind="survey",Category="",Name="Dated survey example",Day=day,Place="An explicitly supplied account display fixture"})s["P0_"+k]=v;
    }
    O.Native.prepareStock(s);if(!O.Store.save(c,s))throw "Native fixture store failed";
    return {Synthetic=true,Visit=s.Visit,Broker=s.Broker,Balance=s.Balance,Refit=s.O2_Kind,Dispatch=dispatch!=null};
});
::AgentBridge.register("oe_release.open",function(args){return ::OldExchangeRuntime.UI.open();});
::AgentBridge.register("oe_release.snapshot",function(args){return ::OEReleaseVisual.snapshot();},"owned");
