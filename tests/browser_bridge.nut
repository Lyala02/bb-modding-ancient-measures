::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
dofile(ROOT+"/tests/refit_fixture.nut");
local path=vargv[2],command=vargv[3],O=::OldExchangeRuntime,F=::Fixture;
F.reset();
// Field-report UI engine edges. Native marker/visibility/show semantics are
// exercised separately in release_07.nut; these do not claim native evidence.
F.verificationAvailable <- function(s){return this.DestinationValid && s.VerificationTarget==100;};
F.acceptVerification <- function(c,s){
    if(!this.verificationAvailable(s) || !::OldExchangeRuntime.Core.beginJob(s,this.Day,"verification"))return {OK=false,Message="The mapped camp changed."};
    s.JobStatus="active";::OldExchangeRuntime.Core.advance(s);::OldExchangeRuntime.Store.save(c,s);return {OK=true,Message="Dated Field Report accepted (browser native-marker edge)."};
};
// The browser owns no world target or marker. Only this explicit confirmed
// cleanup edge is supplied; release_07.nut exercises real cleanup/quarantine
// adapters separately. Production abandonment still runs its core/controller.
O.FieldReport.cleanup=function(c,s,remove=true){
    if(s.JobKind!="verification" || !s.CleanupPending || s.JobStatus!="abandoned")throw "Unexpected browser cleanup edge";
    s.CleanupPending=false;O.Core.advance(s);O.Store.save(c,s);return true;
};
function readAll(path) {
    local f=file(path,"rb"),b=f.readblob(f.len()),text="";f.close();
    for(local i=0;i<b.len();i++)text+=format("%c",b[i]);return text;
}
function splitLines(text) {
    local rows=[],at=0;
    while(true) {
        local end=text.find("\n",at);
        if(end==null){rows.push(text.slice(at));return rows;}
        rows.push(text.slice(at,end));at=end+1;
    }
}
if(command!="reset") {
    local stored=readAll(path),end=stored.find(":"),size=stored.slice(0,end).tointeger(),start=end+1;
    local raw=stored.slice(start,start+size),lines=splitLines(stored.slice(start+size+1)),meta=split(lines[0],"|");
    ::World.Flags.set(O.Store.Key,raw);F.Day=meta[0].tointeger();F.Targets[100]=meta[1]=="1";
    O.Epoch=meta[2].tointeger();F.Stash=F.stash(meta[3].tointeger());
    F.Near=meta[4]=="1";F.Idle=meta[5]=="1";
    F.DestinationValid=meta[6]=="1";
    if(lines.len()>1)foreach(entry in split(lines[1],",")) {
        local parts=split(entry,"|");if(parts.len()!=3)continue;
        local item=F.createItem(parts[1],parts[2].tointeger());item.Instance=parts[0].tointeger();F.Stash.add(item);
        if(item.Instance>F.NextItem)F.NextItem=item.Instance;
    }
    O.Store.load();
    if(lines.len()>2)foreach(record in split(lines[2],","))if(record!="")F.Stash.add(::RefitFixture.unpack(record));
    // CLI processes recreate engine objects per request. Restore only the fixture's token mapping;
    // production selection references remain transient. All production validation runs unchanged.
    if(lines.len()>3 && lines[3]!="") {
        local tokens={};foreach(entry in split(lines[3],",")){local pair=split(entry,"|");tokens[pair[0]] <- pair[1].tointeger();}
        O.Refit.NextToken=meta[7].tointeger();local savedNext=O.Refit.NextToken;O.Service.view();
        if(O.Refit.Context!=null)foreach(entry in O.Refit.Context.Entries)if(entry.Item.Instance.tostring() in tokens)entry.Token=tokens[entry.Item.Instance.tostring()];
        O.Refit.NextToken=O.Refit.NextToken>savedNext ? O.Refit.NextToken:savedNext;
    }
}
local result={OK=true,Message=""};
if(command=="collectionquote") {
    // Supplied town/route admission for controller/UI checks, not native travel.
    local c=O.Store.capture();c.State.CollectTown=8;c.State.CollectName="Hohen";O.Core.advance(c.State);O.Store.save(c,c.State);
} else if(command=="collectioncarried") {
    // Present the production carried-stage projection. Native insertion/removal
    // is deliberately not claimed by this browser-only state transition.
    local c=O.Store.capture(),s=c.State;
    local marks=F.flags();foreach(k,v in {Token=s.CaseToken,Job=s.Job,Plan="carry",Rev=1})marks.set("OE."+k,v);
    local caseItem={Flags=marks,function getID(){return "misc.oe_bonded_case";},function getFlags(){return this.Flags;}};
    result.OK=O.Bonded.prepare(s,s.CollectTown,F.Day) && O.Bonded.armCarry(s) && O.Bonded.carried(s,caseItem);O.Store.save(c,s);
} else if(command=="verification") {
    local c=O.Store.capture();O.Core.quoteVerification(c.State,{ID=100,Name="Old Watch Camp",Type="location.bandit_camp",X=8,Y=0,Place="north of Feld"});O.Core.advance(c.State);O.Store.save(c,c.State);
} else if(command=="verifysee") {
    local c=O.Store.capture();result.OK=O.Core.proveVerification(c.State,F.Day);O.Store.save(c,c.State);
} else if(command=="verifyreturn") {
    local c=O.Store.capture(),s=c.State;result.OK=O.Core.prepareEntry(s,s.Job,s.JobTown,F.Day) && O.Core.settleVerification(s,s.Job,s.JobTown,F.Day);
    if(result.OK){s.CleanupPending=false;O.Core.advance(s);} // Explicit confirmed native-cleanup edge, not marker evidence.
    O.Store.save(c,s);
} else if(command=="verifyexpire") {
    local c=O.Store.capture(),s=c.State;F.Day=s.JobDeadline;result.OK=O.Core.closeJob(s,"expired");s.CleanupPending=false;O.Core.advance(s);O.Store.save(c,s);
} else if(command=="spawnfail") {
    // Fault injection exists only in this CLI fixture. The production controller
    // closes the accepted recovery and writes the banner/account outcome.
    F.spawn=function(s,plan){this.SpawnCount++;throw "browser fixture spawn failure";};
    local request=F.request();request.Kind <- "recovery";result=O.Service.acceptJob(request);
} else if(command=="purchase" || command=="job" || command=="abandon" || command=="acknowledge") {
    local request={Epoch=vargv[4].tointeger(),Visit=vargv[5].tointeger(),Revision=vargv[6].tointeger(),Index=vargv[7].tointeger(),Kind=vargv[8]};
    request.Donor <- vargv[9].tointeger();request.Recipient <- vargv[10].tointeger();
    request.Plan <- vargv.len()>11 ? vargv[11]:"";request.Choice <- vargv.len()>12 ? vargv[12]:"";
    result=command=="purchase" ? O.Service.purchase(request):command=="job" ? O.Service.acceptJob(request):command=="acknowledge" ? O.Service.acknowledge(request):O.Service.abandon(request);
} else if(command=="win") {
    local c=O.Store.capture(),s=c.State;
    O.Core.evidence(s,s.Job,s.JobParty,F.Day,true,true);result.OK=O.Core.settle(s);O.Store.save(c,s);
} else if(command=="reload") {O.Epoch++;O.Store.load();}
else if(command=="next") {
    local c=O.Store.capture(),s=c.State;F.Day=s.NextVisit;
    O.Core.open(s,F.Day,7,"Feld",F.Targets[100] ? 0:100,8,"Hohen");O.Store.save(c,s);
} else if(command=="cache") {
    local c=O.Store.capture(),s=c.State;
    while(s.Visit<3){F.Day=s.NextVisit;O.Core.open(s,F.Day,7,"Feld",100,8,"Hohen");}
    O.Catalogue.cache(s,100,"shield");O.Core.advance(s);O.Store.save(c,s);F.Targets[100]=false;
} else if(command=="reports") {
    local c=O.Store.capture(),s=c.State;
    for(local i=0;i<5;i++) {
        F.Day=s.NextVisit;O.Core.open(s,F.Day,7,"Feld",100,8,"Hohen");
        O.Core.add(s,3,F.Day,"fixture work");O.Store.save(c,s);F.Targets[100]=false;
        O.Service.purchase(F.request());c=O.Store.capture();s=c.State;
    }
} else if(command=="expire") {F.Day=O.Store.capture().State.Expires;}
else if(command=="away") {F.Near=false;}
else if(command=="home") {F.Near=true;}
else if(command=="deliver" || command=="wrongtown") {
    local c=O.Store.capture(),s=c.State,town=command=="deliver" ? 8:7;
    result.OK=O.Core.prepareEntry(s,s.Job,town,F.Day) && O.Core.settleDispatch(s,s.Job,town,F.Day);O.Store.save(c,s);
}
else if(command=="full") {F.Stash=F.stash(0);}
else if(command=="longdetails") {
    local c=O.Store.capture(),text="";
    while(text.len()<2000)text+="Native equipment detail: full condition, damage, protection and fatigue.\n";
    c.State.O1_Details=text;O.Core.advance(c.State);O.Store.save(c,c.State);
}
else if(command=="longreports") {
    local c=O.Store.capture(),name="",place="";
    for(local i=0;i<100;i++)name+="W";for(local i=0;i<160;i++)place+="W";
    for(local i=0;i<c.State.ReportCount;i++){c.State["P"+i+"_Name"]=name;c.State["P"+i+"_Place"]=place;}
    O.Core.advance(c.State);O.Store.save(c,c.State);
}
else if(command=="targetgone") {F.Targets[100]=true;}
else if(command=="destinationgone") {F.DestinationValid=false;}
else if(command=="refit") {::RefitFixture.visit();}
else if(command=="refitempty") {::RefitFixture.visit();F.Stash=F.stash(36);}
else if(command=="refitcrowded" || command=="refitcrowdednames") {
    ::RefitFixture.visit(5,6,11,36);
    for(local i=2;i<36;i++) {
        local item=::RefitFixture.make(O.Catalogue.RefitArmors[6+i%6][1]);
        if(i%3==0)item.setUpgrade(::RefitFixture.make(O.Catalogue.RefitUpgrades[i%6][1]));
        F.Stash.add(item);
    }
    foreach(i,item in F.Stash.m.Items) {
        item.m.Name="Company armor "+(i+1)+": "+item.m.Name;
        if(command=="refitcrowdednames") {item.m.Name="";for(local n=0;n<100;n++)item.m.Name+="W";}
    }
}
else if(command=="refitdamage") {F.Stash.m.Items[0].m.Condition-=0.01;}
else if(command=="refitnames") {
    local word="";for(local i=0;i<100;i++)word+="W";
    // Native ordinary armors do not serialize custom names. Use two named pieces for this
    // cross-process fixture so the actual native named-armor serializer retains both names.
    local previous=F.Stash.m.Items[0],upgrade=previous.getUpgrade(),named=::RefitFixture.make(O.Catalogue.RefitArmors[6][1]);
    previous.setUpgrade(null);named.setUpgrade(upgrade);F.Stash.m.Items[0]=named;
    F.Stash.m.Items[0].m.Name=word;F.Stash.m.Items[1].m.Name=word;
}
else if(command=="refitclear") {O.Refit.clear();}
else if(command=="drain") {
    local c=O.Store.capture();if(c.State.Balance>0)O.Core.pay(c.State,c.State.Balance);
    O.Core.advance(c.State);O.Store.save(c,c.State);
}
else if(command=="bounds") {
    local c=O.Store.capture(),word="",details="";
    for(local i=0;i<100;i++)word+="W";for(local i=0;i<2048;i++)details+="W";
    c.State.AnchorName=word;c.State.DispatchName=word;c.State.O1_Details=details;
    c.State.Earned=O.Core.Maximum;c.State.Balance=c.State.Earned-c.State.Spent;
    O.Core.advance(c.State);O.Store.save(c,c.State);
}
else if(command=="restore") {F.Day=13;}
local view=O.Service.view();view.Launcher <- view.Visible;view.Message <- result.Message;
local out=file(path,"wb"),items="",gear="",tokens="";
foreach(item in F.Stash.m.Items)if(item!=null) {
    if("m" in item)gear+=::RefitFixture.pack(item)+",";
    else items+=item.Instance+"|"+item.Script+"|"+item.Variant+",";
}
if(O.Refit.Context!=null)foreach(entry in O.Refit.Context.Entries)tokens+=entry.Item.Instance+"|"+entry.Token+",";
local raw=::World.Flags.get(O.Store.Key);
local snapshot=raw.len()+":"+raw+"\n"+F.Day+"|"+(F.Targets[100]?1:0)+"|"+O.Epoch+"|"+F.Stash.m.Items.len()+"|"+(F.Near?1:0)+"|"+(F.Idle?1:0)+"|"+(F.DestinationValid?1:0)+"|"+O.Refit.NextToken+"\n"+items+"\n"+gear+"\n"+tokens;
local bytes=blob(snapshot.len());foreach(c in snapshot)bytes.writen(c,'b');out.writeblob(bytes);out.close();
function json(value) {
    if(value==null)return "null";
    local type=typeof value;
    if(type=="bool")return value ? "true":"false";
    if(type=="integer" || type=="float")return value.tostring();
    if(type=="string") {
        local text="\"";foreach(c in value) {
            if(c==34)text+="\\\"";else if(c==92)text+="\\\\";
            else if(c<32)text+=format("\\u%04x",c);else text+=format("%c",c);
        }return text+"\"";
    }
    local a=[];
    if(type=="array"){foreach(v in value)a.push(json(v));return "["+join(a,",")+"]";}
    if(type=="table"){foreach(k,v in value)a.push(json(k)+":"+json(v));return "{"+join(a,",")+"}";}
    throw "Cannot encode fixture JSON";
}
function join(a,separator){local text="";foreach(i,v in a){if(i>0)text+=separator;text+=v;}return text;}
local nativeGear=[];
foreach(item in F.Stash.m.Items)if(item!=null && "m" in item)nativeGear.push({Name=item.getName(),ID=item.getID(),
    Upgrade=item.getUpgrade()==null ? "":item.getUpgrade().getID(),Armor=item.m.Condition,Maximum=item.m.ConditionMax,Fatigue=item.m.StaminaModifier});
print("OE_BROWSER:"+json({View=view,Result=result,Slots=F.slots(),Discovered=F.Targets[100],Gear=nativeGear})+"\n");
