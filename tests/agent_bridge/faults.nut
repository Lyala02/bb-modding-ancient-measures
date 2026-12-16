// Native callback fault fixtures. Synthetic appointment; no economy/balance claim.
::OENativeFaults <- {Base=null,Anchor=null,Checks=[]};
local A=::OENativeFaults,B=::AgentBridge;
B.register("audit.refit_setup",function(args){
    local O=::OldExchangeRuntime,a=::OENativeFaults,c=O.Store.capture(),s=c.State;
    if(O.Native.day()!=31)throw "Fault fixture requires day 31";
    local anchor=null;foreach(town in ::World.EntityManager.getSettlements())if(town.isAlive() && town.isAlliedWithPlayer()){anchor=town;break;}
    if(anchor==null)throw "No native anchor";
    ::World.State.getPlayer().setPos(anchor.getTile().Pos);a.Anchor=anchor;
    O.Core.intro(s,10,true);
    if(!O.Core.open(s,13,anchor.getID(),anchor.getName(),100) || !O.Core.open(s,31,anchor.getID(),anchor.getName(),100))throw "Synthetic native appointment refused";
    O.Catalogue.refit(s);O.Native.prepareStock(s);
    if(s.O2_Kind!="refit")throw "Expected alternating refit appointment";
    O.Store.save(c,s);a.Base=clone s;
    return {Synthetic=true,Day=31,Balance=s.Balance,Visit=s.Visit,Kind=s.O2_Kind};
});
B.register("audit.refit_fault",function(args){
    local O=::OldExchangeRuntime,a=::OENativeFaults,mode=args.Mode,c=O.Store.capture();
    if(a.Base==null)throw "Prepare fault fixture first";
    // Reset only the synthetic account between independent transaction branches.
    O.Store.save(c,clone a.Base);
    local stash=::World.Assets.getStash(),donor=::new("scripts/items/armor/mail_hauberk"),recipient=::new("scripts/items/armor/named/heraldic_mail_armor"),upgrade=::new("scripts/items/armor_upgrades/bone_platings_upgrade");
    donor.setUpgrade(upgrade);
    if(mode=="save_during_remove"){donor.getFlags().set("AgentAudit.RefitRole","donor");recipient.getFlags().set("AgentAudit.RefitRole","recipient");}
    if(stash.add(donor)==null || stash.add(recipient)==null)throw "Fault fixture stash capacity";
    local ds=O.Refit.snapshot(donor),rs=O.Refit.snapshot(recipient),us=O.Refit.snapshot(upgrade),view=O.Service.view(),request={Epoch=O.Epoch,Visit=view.Visit,Revision=view.Revision,Index=2,Donor=0,Recipient=0};
    foreach(row in O.Refit.Context.Entries){if(row.Item==donor)request.Donor=row.Token;if(row.Item==recipient)request.Recipient=row.Token;}
    local oldDonor=donor.setUpgrade,oldRecipient=recipient.setUpgrade,oldAppearance=donor.updateAppearance,donorOwn="setUpgrade" in donor,recipientOwn="setUpgrade" in recipient,appearanceOwn="updateAppearance" in donor,probe={Count=0,SaveRequested=false,SaveBlocked=false,LoadBlocked=false,StartBlocked=false,ReentrantBlocked=false};
    local donorOverride=["before_remove","after_remove","save_during_remove","load_during_remove","start_during_remove","reentrant_purchase"].find(mode)!=null;
    if(donorOverride)donor.setUpgrade <- function(item){
        if(item==null && probe.Count++==0){
            if(mode=="before_remove")throw "Injected before native removal";
            if(mode=="save_during_remove"){
                probe.SaveRequested=true;
                try{::World.State.saveCampaign(::AgentBridge.Config.Company+" CallbackSave");}catch(e){probe.SaveBlocked=true;}
            }
            if(mode=="load_during_remove")try{::World.State.loadCampaign(::AgentBridge.Config.Company+" Contracts_contract_stage");}catch(e){probe.LoadBlocked=true;}
            if(mode=="start_during_remove")try{::World.State.startNewCampaign();}catch(e){probe.StartBlocked=true;}
            if(mode=="reentrant_purchase")probe.ReentrantBlocked=!O.Service.purchase(request).OK;
            local result=oldDonor.call(this,item);
            if(mode=="after_remove")throw "Injected after native removal";
            return result;
        }
        return oldDonor.call(this,item);
    };
    if(mode=="before_attach" || mode=="after_attach")recipient.setUpgrade <- function(item){
        if(item!=null && probe.Count++==0){if(mode=="before_attach")throw "Injected before native attachment";oldRecipient.call(this,item);throw "Injected after native attachment";}
        return oldRecipient.call(this,item);
    };
    if(mode=="appearance")donor.updateAppearance <- function(){if(probe.Count++==0)throw "Injected native appearance failure";return oldAppearance.call(this);};
    local result=null,failure=null;
    try{result=O.Service.purchase(request);}catch(e){failure=e;}
    if(donorOverride){if(donorOwn)donor.setUpgrade=oldDonor;else delete donor.setUpgrade;}
    if(mode=="before_attach" || mode=="after_attach"){if(recipientOwn)recipient.setUpgrade=oldRecipient;else delete recipient.setUpgrade;}
    if(mode=="appearance"){if(appearanceOwn)donor.updateAppearance=oldAppearance;else delete donor.updateAppearance;}
    if(failure!=null)throw failure;
    local after=O.Store.capture().State,complete=donor.getUpgrade()==null && recipient.getUpgrade()==upgrade && O.Native.unwrap(upgrade.getArmor())==recipient;
    local restored=O.Refit.same(ds) && O.Refit.same(rs) && O.Refit.same(us);
    if(result.OK){
        if(!complete || after.Balance!=a.Base.Balance-2 || after.Spent!=a.Base.Spent+2 || after.O2_Status!="sold")throw "Completed native fault transaction inconsistent";
        if(O.Service.purchase(request).OK || O.Store.capture().State.Balance!=after.Balance)throw "Native duplicate refit charged twice";
    }else if(!restored || after.Balance!=a.Base.Balance || after.O2_Status!="open")throw "Native fault did not restore exact gear/account";
    if(mode=="save_during_remove" && !probe.SaveRequested || mode=="reentrant_purchase" && !probe.ReentrantBlocked)throw "Native reentrant probe did not run";
    if(mode=="load_during_remove" && !probe.LoadBlocked || mode=="start_during_remove" && !probe.StartBlocked || ::CompanyProfile.getSummary()==null)throw "Reentrant campaign operation changed company state";
    if(O.Busy!=0)throw "Transaction busy flag leaked";
    // World.save may defer serialization until this native callback returns.
    // Retain this actual pair for an independent load of that requested file.
    if(mode!="save_during_remove"){stash.remove(donor);stash.remove(recipient);}
    return {Mode=mode,OK=result.OK,Complete=complete,Restored=restored,Balance=after.Balance,SaveRequested=probe.SaveRequested,SaveBlocked=probe.SaveBlocked,LoadBlocked=probe.LoadBlocked,StartBlocked=probe.StartBlocked,ReentrantBlocked=probe.ReentrantBlocked,Message=result.Message};
});
B.register("audit.refit_saved",function(args){
    local O=::OldExchangeRuntime,donor=null,recipient=null;
    foreach(item in ::World.Assets.getStash().getItems())if(item!=null){local role=item.getFlags().get("AgentAudit.RefitRole");if(role=="donor")donor=item;if(role=="recipient")recipient=item;}
    if(donor==null || recipient==null || donor.getUpgrade()!=null || recipient.getUpgrade()==null || O.Native.unwrap(recipient.getUpgrade().getArmor())!=recipient)throw "Callback-requested native save retained partial refit";
    local s=O.Store.capture().State;if(s.Balance!=1 || s.Spent!=2 || s.O2_Status!="sold" || O.Busy!=0)throw "Callback-requested native save lost settlement";
    return {Balance=s.Balance,Spent=s.Spent,Status=s.O2_Status,Donor=donor.getName(),Recipient=recipient.getName(),Upgrade=recipient.getUpgrade().getName(),OwnershipVerified=true};
});
B.register("audit.parcel_exhaustion",function(args){
    local O=::OldExchangeRuntime,a=::OENativeFaults,c=O.Store.capture(),s=clone a.Base;
    s.Revision=O.Core.Maximum-1;O.Store.save(c,s);
    local before=O.Store.capture().Raw,items=clone ::World.Assets.getStash().getItems(),view=O.Service.view();
    local result=O.Service.purchase({Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision,Index=1});
    if(result.OK || before!=O.Store.capture().Raw || view.Offers[1].CanBuy)throw "Exhausted native parcel was admitted";
    local after=::World.Assets.getStash().getItems();
    if(items.len()!=after.len())throw "Exhausted native parcel resized stash";
    foreach(i,item in items)if(after[i]!=item)throw "Exhausted native parcel delivered an item";
    local job=O.Service.acceptJob({Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision,Kind="recovery"});
    if(job.OK || before!=O.Store.capture().Raw)throw "Exhausted native job was admitted";
    O.Store.save(O.Store.capture(),clone a.Base);
    return {ParcelRefused=true,JobRefused=true,NativeInventoryUnchanged=true,AccountUnchanged=true};
});
