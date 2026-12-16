::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");dofile(ROOT+"/tests/refit_fixture.nut");
::Checks <- 0;
function check(v,name){::Checks++;if(!v)throw "0.4 FAIL: "+name;}
function rejects(fn,name){local bad=false;try{fn();}catch(e){bad=true;}check(bad,name);}
local O=::OldExchangeRuntime,F=::Fixture,R=O.Refit,C=O.Core,S=O.Store,B=::RefitFixture;
foreach(hi in [false,true])foreach(attachment,row in O.Catalogue.RefitUpgrades)foreach(armor,piece in O.Catalogue.RefitArmors) {
    B.HighRoll=hi;local gear=B.visit(attachment,armor,(armor+1)%12),r=B.request();
    local a=R.snapshot(gear.A),b=R.snapshot(gear.B),u=R.snapshot(gear.U),rand=B.RandCalls,count=B.ConstructCalls;
    local view=O.Service.view();
    check(view.Offers[2].Kind=="refit" && view.Offers[2].CanBuy && view.Refit.Donors[0].Available && view.Refit.Recipients[1].Available,"constructor pair and attachment are eligible");
    check(B.request().Donor==r.Donor,"no-op view preserves selection tokens");
    if(attachment==5)gear.U.m.IsUsed=true; // Preserve native ablative state, including the used state.
    r=B.request();local outcome=O.Service.purchase(r),state=S.capture().State;
    check(outcome.OK && state.Balance==2 && state.Spent==1 && state.O2_Status=="sold" && state.ReportCount==0 && state.Job==0,"one refit commits payment and receipt without report or job");
    check(gear.A.getUpgrade()==null && gear.B.getUpgrade()==gear.U && O.Native.unwrap(gear.U.getArmor())==gear.B,"exact existing component transferred once");
    check(gear.A.m.Condition==u.Fields.PreviousCondition && gear.A.m.ConditionMax==u.Fields.PreviousCondition && gear.A.m.StaminaModifier==u.Fields.PreviousStamina,"donor base values preserved");
    check(gear.B.m.Condition==b.Fields.Condition+row[2] && gear.B.m.ConditionMax==b.Fields.ConditionMax+row[2] && gear.B.m.StaminaModifier==b.Fields.StaminaModifier-row[3],"recipient receives native effects once");
    check(R.same(a,R.ArmorChanges) && R.same(b,R.ArmorChanges) && (attachment!=5 || gear.U.m.IsUsed),"unrelated armor properties and Bone Plating state preserved");
    check(B.RandCalls==rand && B.ConstructCalls==count && F.slots()==0,"no RNG, construction or spare inventory slot during refitting");
    check(!O.Service.purchase(r).OK && S.capture().State.Balance==2,"stale and duplicate purchase cannot repeat");
}
local gear=B.visit(),r=B.request(),raw=S.encode(S.capture().State);
foreach(prefix in ["OE1:","OE2:","OE3:"]) {
    ::World.Flags.set(S.Key,prefix+raw.slice(4));rejects(function(){S.load();},"old schema rejected");
    check(!O.Ready && ::World.Flags.get(S.Key)==prefix+raw.slice(4),"unsupported account left unchanged");
}
::World.Flags.set(S.Key,raw);S.load();
// Cadence and real event generation: inventory and balance never determine the saved row.
O.MH <- {hook=function(path,callback){}};dofile(ROOT+"/mod/old_exchange/events.nut");
O.FieldReport.select=function(s,town){return null;}; // Explicit absent new-family candidate in this retained refit suite.
local N=O.Native;N.anchor=function(){return {getID=function(){return 7;},getName=function(){return "Feld";}};};
N.selectLead=function(s,t){return null;};N.selectTarget=function(s){return 100;};N.selectDispatch=function(s,t){return null;};N.prepareStock=function(s){};
N.day=function(){return ::Fixture.Day;};
foreach(enabled in [false,true]) {
    F.reset(0);local c=S.capture();c.State.Visit=0;c.State.NextVisit=13;c.State.Expires=0;c.State.Opened=0;c.State.Unlocked=false;c.State.Anchor=0;c.State.AnchorName="";
    // A fresh supported account after its intro, before the first meeting.
    local s=C.defaults();s.Seed=1;s.CaseToken="c4-4";C.intro(s,10,true);S.save(c,s);
    ::Const.DLC.Unhold=enabled;
    for(local visit=1;visit<=12;visit++) {
        F.Day=13+(visit-1)*18;O.Events.prepare({m={OEEpoch=-1}},false);s=S.capture().State;
        check(s.O2_Kind==(enabled && C.refitVisit(visit) ? "refit":"item"),"exact appointment cadence and native-feature fallback");
        check(C.leadVisit(visit)==(visit%3==0) && !(C.leadVisit(visit) && C.refitVisit(visit)),"information and appointment cadence remain separate");
        check(S.encode(S.decode(S.encode(s)))==S.encode(s),"saved cadence survives same-build decode");
    }
}
::Const.DLC.Unhold=true;
// An attached component cannot also claim an actor/container slot, even before inspection.
foreach(fault in ["upgrade_container","upgrade_equipped"]) {
    gear=B.visit();
    if(fault=="upgrade_container")gear.U.m.Container={};else gear.U.m.CurrentSlotType=::Const.ItemSlot.Body;
    local view=O.Service.view();r=B.request();
    check(!view.Refit.Donors[0].Available && !view.Offers[2].CanBuy,"conflicting component ownership is explained before selection: "+fault);
    check(!O.Service.purchase(r).OK && S.capture().State.Balance==3 && S.capture().State.O2_Status=="open"
        && gear.A.getUpgrade()==gear.U && gear.B.getUpgrade()==null,"conflicting component ownership cannot transfer or charge: "+fault);
}
// Changed selection, capacity and request admission.
foreach(fault in ["damage","fraction","recipient","equipped","container","replaced","removed","unknown","bad_hash","owner","bookkeeping","duplicate","same","token","flags"]) {
    gear=B.visit();r=B.request();local before=S.capture().State.Balance;
    switch(fault) {
        case "damage":gear.A.m.Condition--;break;
        case "fraction":gear.A.m.Condition-=0.01;break;
        case "recipient":gear.B.setUpgrade(B.make(O.Catalogue.RefitUpgrades[0][1]));break;
        case "equipped":gear.A.m.CurrentSlotType=::Const.ItemSlot.Body;break;
        case "container":gear.A.m.Container={};break;
        case "replaced":F.Stash.m.Items[0]=B.make(O.Catalogue.RefitArmors[2][1]);break;
        case "removed":F.Stash.m.Items[0]=null;break;
        case "unknown":gear.A.m.ID="armor.body.foreign";break;
        case "bad_hash":gear.A.ClassNameHash=0;break;
        case "owner":gear.U.setArmor(gear.B);break;
        case "bookkeeping":gear.U.m.PreviousCondition--;break;
        case "duplicate":F.Stash.m.Items.push(gear.A);break;
        case "same":r.Recipient=r.Donor;break;
        case "token":r.Donor="1";break;
        case "flags":gear.A.m.Flags.set("changed",true);break;
    }
    check(!O.Service.purchase(r).OK && S.capture().State.Balance==before && S.capture().State.O2_Status=="open","changed or malformed selection rejected before payment: "+fault);
}
gear=B.visit();r=B.request();local temp=F.Stash.m.Items[0];F.Stash.m.Items[0]=F.Stash.m.Items[1];F.Stash.m.Items[1]=temp;
check(O.Service.purchase(r).OK && gear.B.getUpgrade()==gear.U,"reordering does not select a different piece");
gear=B.visit();r=B.request();R.clear();check(!O.Service.purchase(r).OK,"closing/reconnecting clears selection authority");
r=B.request();O.Epoch++;check(!O.Service.purchase(r).OK,"old campaign epoch cannot authorize transfer");
foreach(fault in ["wallet","away","late","blocked","revision","dlc"]) {
    gear=B.visit();r=B.request();local c=S.capture();
    switch(fault) {
        case "wallet":C.pay(c.State,3);S.save(c,c.State);break;
        case "away":F.Near=false;break;
        case "late":F.Day=c.State.Expires;break;
        case "blocked":c.State.Blocked=true;S.save(c,c.State);break;
        case "revision":C.advance(c.State);S.save(c,c.State);break;
        case "dlc": ::Const.DLC.Unhold=false;break;
    }
    check(!O.Service.purchase(r).OK && gear.A.getUpgrade()==gear.U && gear.B.getUpgrade()==null,"admission failure leaves gear intact: "+fault);
}
// A native exception at every mutation stage: exact restoration or confirmed completion.
foreach(stage in ["before_remove","removed_max","removed_condition","removed_stamina","removed_bookkeeping","after_remove","assign","added_base","added_max","added_condition","added_stamina","after_add"]) {
    gear=B.visit();r=B.request();local a=R.snapshot(gear.A),b=R.snapshot(gear.B),u=R.snapshot(gear.U);
    local remove=gear.U.onRemoved,add=gear.U.onAdded,set=gear.U.setArmor;
    gear.U.onRemoved=function() {
        if(stage=="before_remove")throw stage;
        this.m.Armor.m.ConditionMax=this.m.PreviousCondition;if(stage=="removed_max")throw stage;
        this.m.Armor.m.Condition=this.Math.minf(this.m.Armor.m.Condition,this.m.Armor.m.ConditionMax);if(stage=="removed_condition")throw stage;
        this.m.Armor.m.StaminaModifier=this.m.PreviousStamina;if(stage=="removed_stamina")throw stage;
        this.m.PreviousCondition=0;this.m.PreviousStamina=0;if(stage=="removed_bookkeeping")throw stage;
    };
    gear.A.updateAppearance=function(){if(stage=="after_remove")throw stage;};
    gear.U.setArmor=function(v){set.call(this,v);if(stage=="assign")throw stage;};
    gear.U.onAdded=function() {
        this.m.PreviousCondition=this.m.Armor.m.ConditionMax;this.m.PreviousStamina=this.m.Armor.m.StaminaModifier;if(stage=="added_base")throw stage;
        this.m.Armor.m.ConditionMax+=this.m.ConditionModifier;if(stage=="added_max")throw stage;
        this.m.Armor.m.Condition+=this.m.ConditionModifier;if(stage=="added_condition")throw stage;
        this.m.Armor.m.StaminaModifier-=this.m.StaminaModifier;if(stage=="added_stamina")throw stage;
    };
    gear.B.updateAppearance=function(){if(stage=="after_add")throw stage;};
    local outcome=O.Service.purchase(r),s=S.capture().State;
    if(stage=="added_stamina" || stage=="after_add")check(outcome.OK && s.Balance==2 && gear.B.getUpgrade()==gear.U,"completed effect verified despite callback throw: "+stage);
    else if(stage=="after_remove")check(!outcome.OK && s.Blocked && s.Balance==3,"unverified appearance recovery blocks replay");
    else check(!outcome.OK && s.Balance==3 && s.O2_Status=="open" && R.same(a) && R.same(b) && R.same(u),"partial native callback fully restored: "+stage);
    check(O.Busy==0,"save guard released after callback: "+stage);
}
foreach(fault in ["unrelated","duplicate_upgrade","loose_upgrade","foreign_upgrade","rollback_callback","campaign","stash","account"]) {
    gear=B.visit();r=B.request();local flags=::World.Flags,remove=gear.U.onRemoved;
    gear.U.onRemoved=function() {
        remove.call(this);
        switch(fault) {
            case "unrelated":gear.A.m.Name="foreign change";break;
            case "duplicate_upgrade":gear.B.m.Upgrade=gear.U;break;
            case "loose_upgrade":F.Stash.m.Items.push(gear.U);break;
            case "foreign_upgrade":gear.B.m.Upgrade=B.make(O.Catalogue.RefitUpgrades[0][1]);break;
            case "campaign":O.Epoch++;::World.Flags=F.flags();O.Ready=false;O.Store.initialize("new world","c3-7");break;
            case "stash":F.Stash=F.stash(2);break;
            case "account":flags.set(S.Key,"foreign write");break;
        }
        throw fault;
    };
    if(fault=="rollback_callback")gear.B.updateAppearance=function(){gear.A.m.Name="changed during recovery";};
    local outcome=null;try{outcome=O.Service.purchase(r);}catch(e){}
    if(fault=="campaign")check(S.capture().State.Balance==0 && ::World.Flags!=flags,"callback cannot charge or restore into a new campaign");
    else if(fault=="account")check(flags.get(S.Key)=="foreign write","foreign account write not overwritten");
    else if(fault=="stash")check(F.Stash.m.Items[0]==null && flags.get(S.Key).find("pending")!=null,"foreign stash is untouched and pending cannot replay");
    else check(S.capture().State.Blocked && S.capture().State.Balance==3,"ambiguous graph or unrelated mutation blocks replay: "+fault);
    check(O.Busy==0,"failure releases save guard: "+fault);
}
gear=B.visit();r=B.request();gear.B.updateAppearance=function(){F.Stash.m.Items.push(gear.U);};
check(!O.Service.purchase(r).OK && S.capture().State.Blocked && S.capture().State.Balance==3,"a completed-looking transfer with a loose duplicate component cannot charge or replay");
gear=B.visit();r=B.request();local c=S.capture();C.pay(c.State,2);S.save(c,c.State);r=B.request();
check(O.Service.purchase(r).OK && S.capture().State.Balance==0,"exactly one Tally with full stash");
gear=B.visit();r=B.request();c=S.capture();c.State.O2_Status="pending";S.save(c,c.State);O.Epoch++;S.load();
check(S.capture().State.Blocked && S.capture().State.O2_Status=="blocked" && gear.A.getUpgrade()==gear.U && gear.B.getUpgrade()==null,"pending reload never replays item mutation");
gear=B.visit();gear.A.m.Flags.set("existing",1);r=B.request();gear.A.m.Flags.m.existing.Value=2;
check(!O.Service.purchase(r).OK && S.capture().State.Balance==3,"in-place native flag changes invalidate a selection");
gear=B.visit();r=B.request();c=S.capture();c.State.Revision=C.Maximum-1;S.save(c,c.State);r=B.request();
check(!O.Service.purchase(r).OK && gear.A.getUpgrade()==gear.U && S.capture().State.O2_Status=="open","revision capacity checked before any native effect");
gear=B.visit();r=B.request();local remove=gear.U.onRemoved;
gear.U.onRemoved=function(){remove.call(this);::Const.DLC.Unhold=false;};
check(!O.Service.purchase(r).OK && S.capture().State.Balance==3 && gear.A.getUpgrade()==gear.U && gear.B.getUpgrade()==null,"feature loss inside callback restores the exact original pair");
gear=B.visit();r=B.request();remove=gear.U.onRemoved;
gear.U.onRemoved=function(){remove.call(this);O.Ready=false;};
O.Service.purchase(r);check(!O.Ready && ::World.Flags.get(S.Key).find("pending")!=null && gear.B.getUpgrade()==null,"disabled economy cannot continue a native transfer");
gear=B.visit();r=B.request();remove=gear.U.onRemoved;
gear.U.onRemoved=function(){remove.call(this);gear.B.ClassNameHash=0;};
check(!O.Service.purchase(r).OK && S.capture().State.Blocked && S.capture().State.Balance==3,"constructor identity changes inside callbacks block replay");
// Execute the actual save wrapper during native removal; no save or nested transaction can run.
::SaveDelegated <- false;::SaveRejected <- false;::SaveGuard <- null;
O.MH.hook=function(path,callback) {
    local q={};foreach(k in ["onInit","startNewCampaign","onInitUI","onBeforeDeserialize","onDeserialize","onSerialize","saveCampaign","loadCampaign","showTownScreen","onUpdate","onKeyInput","getLocalCombatProperties","startScriptedCombat","onCombatFinished","onFinish","show","onScreenShown","hide","gatherLoot"])q[k] <- function(){};
    callback(q);if(path=="scripts/states/world_state")::SaveGuard=q.onSerialize(function(output){::SaveDelegated=true;});
};
dofile(ROOT+"/mod/old_exchange/hooks.nut");
gear=B.visit();r=B.request();remove=gear.U.onRemoved;
gear.U.onRemoved=function() {
    try{::SaveGuard(null);}catch(e){::SaveRejected=true;}
    check(!O.Service.purchase(r).OK && !O.Service.acceptJob(F.request()).OK,"reentrant callbacks cannot purchase or start work");
    remove.call(this);
};
check(O.Service.purchase(r).OK && ::SaveRejected && !::SaveDelegated && O.Busy==0,"native serialization is guarded across the complete refit");
foreach(after in [false,true]) {
    gear=B.visit();r=B.request();local flags=::World.Flags,write=flags.set;
    flags.set=function(k,v) {
        if(v.find("4:sold")!=null){if(after)write.call(this,k,v);throw "commit callback";}
        write.call(this,k,v);
    };
    local result=null,error=null;try{result=O.Service.purchase(r);}catch(e){error=e;}
    flags.set=write;
    if(after)check(error==null && result.OK && S.capture().State.Balance==2 && gear.B.getUpgrade()==gear.U,"verified post-write callback throw commits once");
    else {
        check(error!=null && S.capture().State.O2_Status=="pending" && S.capture().State.Balance==3 && gear.B.getUpgrade()==gear.U,"failed final write retains pending state without an unverifiable charge");
        O.Epoch++;S.load();check(S.capture().State.Blocked && !O.Service.purchase(r).OK,"failed final commit cannot replay on load");
    }
    check(O.Busy==0,"commit failure always releases save guard");
}
// Native serializer/deserializer methods with a typed value-stream fake, not an engine save.
foreach(attachment,row in O.Catalogue.RefitUpgrades)foreach(armor,piece in O.Catalogue.RefitArmors) {
    gear=B.visit(attachment,armor,(armor+7)%12);gear.A.m.Flags.set("test",123);gear.B.m.Flags.set("note","saved\nname");
    local checkpoint=S.encode(S.capture().State),oldA=B.pack(gear.A),oldB=B.pack(gear.B);r=B.request();
    check(O.Service.purchase(r).OK,"refit before native value-stream round-trip");
    local targetMax=gear.B.m.ConditionMax,targetFatigue=gear.B.m.StaminaModifier,name=gear.B.getName();
    local restoredA=B.unpack(B.pack(gear.A)),restoredB=B.unpack(B.pack(gear.B));
    F.Stash=F.stash(2);F.Stash.add(restoredA);F.Stash.add(restoredB);O.Epoch++;S.load();
    check(restoredA.getUpgrade()==null && restoredB.getUpgrade().getID()==row[0] && O.Native.unwrap(restoredB.getUpgrade().getArmor())==restoredB
        && restoredB.m.ConditionMax==targetMax && restoredB.m.StaminaModifier==targetFatigue && restoredB.getName()==name,"native saved upgrade ownership, rolls and name reconstructed");
    check(restoredA.m.Flags.get("test")==123 && restoredB.m.Flags.get("note")=="saved\nname" && !O.Service.purchase(r).OK && S.capture().State.Balance==2,"native flags survive; old selection cannot repeat payment after load");
    F.Stash=F.stash(2);F.Stash.add(B.unpack(oldA));F.Stash.add(B.unpack(oldB));::World.Flags.set(S.Key,checkpoint);O.Epoch++;S.load();
    check(S.capture().State.Balance==3 && O.Service.purchase(B.request()).OK && S.capture().State.Balance==2,"old checkpoint restores gear and wallet as one replayable timeline");
}
dofile(ROOT+"/mod/old_exchange/ui.nut");R.Context={};O.UI.close();
check(R.Context==null,"disconnect/close clears selection even without an active menu session");
gear=B.visit();local longName="";for(local i=0;i<100;i++)longName+="W";
gear.A.m.Name=longName;gear.B.m.Name=longName;gear.U.m.Name=longName;
check(O.Service.purchase(B.request()).OK && S.capture().State.R0_Reason.len()<=160 && S.capture().State.Notice.len()<=512
    && gear.A.m.Name==longName && gear.B.m.Name==longName && gear.U.m.Name==longName,"long saved names fit the receipt without changing the native items");
local bound=S.capture().State;
while(bound.Visit<8){F.Day=bound.NextVisit;C.open(bound,F.Day,7,"Feld",100,8,"Hohen");}O.Catalogue.refit(bound);
local details="",place="",receipt="";
for(local i=0;i<2048;i++)details+="d";for(local i=0;i<160;i++){place+="p";receipt+="r";}
bound.ReportCount=4;
for(local i=0;i<4;i++)foreach(k,v in {Visit=7-i,Target=100+i,Kind="survey",Category="",Name=longName,Day=13+i,Place=place})bound["P"+i+"_"+k]=v;
for(local i=0;i<3;i++){bound["O"+i+"_Details"]=details;bound["O"+i+"_Name"]=longName;}
bound.ReceiptCount=8;
for(local i=0;i<8;i++){bound["R"+i+"_Reason"]=receipt;bound["R"+i+"_Amount"]=2;bound["R"+i+"_Day"]=13+i;}
bound.AnchorName=longName;bound.DispatchName=longName;bound.JobTownName=longName;
bound.Notice="";bound.JobPlace="";for(local i=0;i<512;i++){bound.Notice+="n";bound.JobPlace+="j";}
local largest=S.encode(bound).len();
check(largest<S.MaximumBytes && S.decode(S.encode(bound)).O2_Kind=="refit","three maximum details, four maximum reports, eight full receipts and bounded native text fit the envelope");
local malformed=clone bound;malformed.O2_Variant=1;rejects(function(){S.encode(malformed);},"refitting has no equipment variant");
malformed=clone bound;malformed.R0_Reason+="r";rejects(function(){S.encode(malformed);},"receipt shape retains the native 160-byte bound");
foreach(bits in [0,1,2,3,4,5,6,7]) {
    gear=B.visit();::Const.DLC.Unhold=(bits&1)!=0;::Const.DLC.Wildmen=(bits&2)!=0;::Const.DLC.Desert=(bits&4)!=0;
    check(R.enabled()==(bits!=0),"service activation matches the native DLC gate");
    local view=O.Service.view();r=F.request(2);r.Donor <- 0;r.Recipient <- 0;
    if(bits!=0){r.Donor=view.Refit.Donors[0].Token;r.Recipient=view.Refit.Recipients[1].Token;}
    check(O.Service.purchase(r).OK==(bits!=0),"native transfer and disabled admission match each flag combination");
}
local letter=format("%c%c",195,169),unicode="",expected="";
for(local i=0;i<50;i++)unicode+=letter;for(local i=0;i<23;i++)expected+=letter;
check(R.text(unicode,50)==expected+"...","bounded receipt text does not split a UTF-8 character");
gear=B.visit();r=B.request();gear.A.m.Condition=function(){};
local invalidView=O.Service.view();
check(invalidView.Refit.Donors[0].Token==0 && !invalidView.Refit.Donors[0].Available && !("Armor" in invalidView.Refit.Donors[0]),"malformed foreign stats cannot enter detached UI data");
check(!O.Service.purchase(r).OK && S.capture().State.Balance==3,"failed inspection withdraws old selection authority");
// The real engine's item m table is empty and inherits native fields through
// delegates. Keep the flattened constructor fixtures above and exercise this
// distinct engine representation as well.
function delegateFields(item) {
    local inherited=item.m,parent={},leaf={},i=0;
    foreach(k,v in inherited)if(i++%2==0)parent[k] <- v;else leaf[k] <- v;
    leaf.setdelegate(parent);item.m={};item.m.setdelegate(leaf);
}
function delegateMethods(item) {
    local methods={},keys=[];
    foreach(k,v in item)if(typeof v=="function"){methods[k] <- v;keys.push(k);}
    foreach(k in keys)item.rawdelete(k);
    item.setdelegate(methods);
}
foreach(upgrade,row in O.Catalogue.RefitUpgrades) {
    gear=B.visit(upgrade,upgrade,upgrade+6,3);
    foreach(item in [gear.A,gear.B,gear.U]){delegateFields(item);delegateMethods(item);}
    check(gear.A.m.len()==0 && !("SlotType" in gear.A.m) && gear.A.getSlotType()==::Const.ItemSlot.Body,"native delegated-field failure reproduced without flattening the item");
    check(!("getSlotType" in gear.A) && O.Native.hasMethod(gear.A,"getSlotType"),"native inherited method is callable even when direct membership is false");
    check(O.Native.namedCategory(gear.B)=="armor","native named-item classification accepts inherited getters");
    local view=O.Service.view();r=B.request();
    check(view.Refit.Donors[0].Available && view.Refit.Recipients[1].Available && r.Donor>0 && r.Recipient>0,"delegated native armors remain visible/selectable");
    local snapshot=R.snapshot(gear.A),recipientSnapshot=R.snapshot(gear.B),component=R.snapshot(gear.U);
    check(snapshot.Fields.len()>0 && "Condition" in snapshot.Fields && R.same(snapshot),"snapshot includes all inherited native fields");
    gear.A.m.SkillPtrs.push({});check(!R.same(snapshot),"mutation of an inherited native array invalidates its snapshot");gear.A.m.SkillPtrs.pop();
    gear.A.m.Flags.set("delegated_regression",true);check(!R.same(snapshot),"native flag mutation invalidates complete delegated snapshot");gear.A.m.Flags.remove("delegated_regression");
    local foreign=B.make(O.Catalogue.RefitArmors[(upgrade+1)%12][1]);foreign.m.Upgrade=gear.U;delegateFields(foreign);F.Stash.add(foreign);
    check(!O.Service.purchase(r).OK && S.capture().State.Balance==3 && gear.A.getUpgrade()==gear.U,"inherited foreign attachment ownership cannot evade graph checks");F.Stash.remove(foreign);
    check(O.Service.purchase(r).OK && S.capture().State.Balance==2 && gear.A.getUpgrade()==null && gear.B.getUpgrade()==gear.U,"actual native methods transfer delegated gear and charge once");
    check(R.same(snapshot,R.ArmorChanges) && R.same(recipientSnapshot,R.ArmorChanges) && R.same(component,R.UpgradeChanges),"all unrelated inherited native fields survive transfer");
}
print("RELEASE04 PASS "+::Checks+" checks; max envelope "+largest+" bytes; native constructors/methods with explicit engine fakes; no game process\n");
