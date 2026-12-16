// Actual native constructors, getters, upgrade operations and save methods; engine factories/RNG are fakes.
function inherit(path,body){body.__Parent <- path;return body;}
function createVec(x,y){return {X=x,Y=y};}
::Const <- {ItemSlot={None=0,Body=1,Bag=2},DLC={Unhold=true,Wildmen=false,Desert=false},
    Sound={ArmorLeatherImpact=[],ArmorChainmailImpact=[],ArmorHalfplateImpact=[],ClothEquip=[]},
    Strings={RandomArmorPrefix=["Test"]}};
dofile(REFERENCE+"/vanilla/scripts/config/items.nut");
dofile(REFERENCE+"/vanilla/scripts/tools/weak_table_ref.nut");
::RefitFixture <- {Prototypes={},Scripts={},Hashes={},NextHash=1000,NextInstance=0,RandCalls=0,ConstructCalls=0,HighRoll=false};
local B=::RefitFixture;
local paths=["scripts/items/item","scripts/items/armor/armor","scripts/items/armor/named/named_armor","scripts/items/armor_upgrades/armor_upgrade"];
foreach(row in ::OldExchangeRuntime.Catalogue.RefitArmors)paths.push(row[1]);
foreach(row in ::OldExchangeRuntime.Catalogue.RefitUpgrades)paths.push(row[1]);
foreach(path in paths) {
    dofile(REFERENCE+"/vanilla/"+path+".nut");
    B.Prototypes[path] <- getroottable()[split(path,"/").top()];
    local hash=++B.NextHash;B.Scripts[hash] <- path;B.Hashes[path] <- hash;
}
::IO <- {scriptFilenameByHash=function(hash){return hash in ::RefitFixture.Scripts ? ::RefitFixture.Scripts[hash]:"unknown";}};
B.make <- function(path) {
    this.ConstructCalls++;
    if(path=="scripts/tools/tag_collection")return ::Fixture.flags();
    local chain=[],next=path;
    while(true){local proto=this.Prototypes[next];chain.insert(0,proto);if(!("__Parent" in proto))break;next=proto.__Parent;}
    local obj={m={}},names=[];next=path;
    while(true){names.insert(0,split(next,"/").top());local proto=this.Prototypes[next];if(!("__Parent" in proto))break;next=proto.__Parent;}
    foreach(i,proto in chain) {
        local parent={};if(i>0)parent.setdelegate(obj[names[i-1]]);
        foreach(k,v in proto)if(k!="m" && k!="__Parent") {
            obj[k] <- v;parent[k] <- typeof v=="function" ? v.bindenv(obj):v;
        }
        foreach(k,v in proto.m)obj.m[k] <- typeof v=="array" ? clone v:v;
        obj[names[i]] <- parent;
    }
    obj.Const <- ::Const;obj.WeakTableRef <- ::WeakTableRef;obj.IO <- ::IO;
    obj.Math <- {rand=function(a,b){::RefitFixture.RandCalls++;return ::RefitFixture.HighRoll ? b:a;},
        floor=function(n){return ::floor(n);},round=function(n){return ::floor(n+0.5);},min=function(a,b){return a<b ? a:b;},minf=function(a,b){return a<b ? a:b;},max=function(a,b){return a>b ? a:b;}};
    obj.new <- function(script){return ::RefitFixture.make(script);};
    obj.Instance <- ++this.NextInstance;obj.ClassNameHash <- this.Hashes[path];obj.Script <- path;
    obj.getInstanceID <- function(){return this.Instance.tostring();};
    obj.create();
    // Name generation depends on the native world/roster text engine. Supply a fixed saved name.
    if(obj.m.Name=="") {
        local names=["Black Leather Armor","Blue Studded Mail","Brown Coat of Plates","Golden Scale Armor","Green Coat of Plates","Heraldic Mail"];
        foreach(i,row in ::OldExchangeRuntime.Catalogue.RefitArmors)if(row[1]==path && i>=6)obj.m.Name="Roadwarden's "+names[i-6];
    }
    return obj;
};
dofile(ROOT+"/mod/old_exchange/native.nut");
::OldExchangeRuntime.Service.Port=::Fixture;
B.visit <- function(upgrade=5,donor=2,recipient=11,slots=2) {
    local O=::OldExchangeRuntime,F=::Fixture;F.reset(slots);::Const.DLC.Unhold=true;::Const.DLC.Wildmen=false;::Const.DLC.Desert=false;
    local c=O.Store.capture();F.Day=31;O.Core.open(c.State,31,7,"Feld",100,8,"Hohen");O.Catalogue.refit(c.State);O.Store.save(c,c.State);
    local a=this.make(O.Catalogue.RefitArmors[donor][1]),b=this.make(O.Catalogue.RefitArmors[recipient][1]);
    local u=this.make(O.Catalogue.RefitUpgrades[upgrade][1]);a.setUpgrade(u);
    F.Stash.add(a);F.Stash.add(b);return {A=a,B=b,U=u};
};
B.request <- function() {
    local O=::OldExchangeRuntime,view=O.Service.view(),r=::Fixture.request(2);
    r.Donor <- view.Refit.Donors[0].Token;r.Recipient <- view.Refit.Recipients[1].Token;return r;
};
// Typed value-stream stand-in for native save methods. This is not a real engine save file.
B.writer <- function() {
    local w={Data=[]};
    local make=function(t){return function(v){this.Data.push({Type=t,Value=v});};};
    foreach(t in ["Bool","U16","F32","U8","I32","String","I8","I16"])w["write"+t] <- make(t);
    return w;
};
B.reader <- function(data) {
    local r={Data=data,Index=0,getMetaData=function(){return {getVersion=function(){return 65;}};}};
    local make=function(t){return function(){local row=this.Data[this.Index++];if(row.Type!=t)throw "Native stream type mismatch: "+row.Type+" / "+t;return row.Value;};};
    foreach(t in ["Bool","U16","F32","U8","I32","String","I8","I16"])r["read"+t] <- make(t);
    return r;
};
B.hex <- function(text){local out="";foreach(c in text)out+=format("%02x",c&255);return out;};
B.unhex <- function(text){local out="",digits="0123456789abcdef";for(local i=0;i<text.len();i+=2)out+=format("%c",digits.find(text.slice(i,i+1))*16+digits.find(text.slice(i+1,i+2)));return out;};
B.pack <- function(item) {
    local w=this.writer(),text="";item.onSerialize(w);
    foreach(row in w.Data) {
        local kind=typeof row.Value,value=kind=="bool" ? (row.Value ? "1":"0"):kind=="float" ? format("%.9g",row.Value):row.Value.tostring();
        text+=row.Type+":"+kind.slice(0,1)+value.len()+":"+value;
    }
    return item.Script+"|"+item.Instance+"|"+this.hex(text);
};
B.unpack <- function(record) {
    local parts=split(record,"|"),item=this.make(parts[0]),text=this.unhex(parts[2]),data=[],at=0;
    item.Instance=parts[1].tointeger();if(item.Instance>this.NextInstance)this.NextInstance=item.Instance;
    while(at<text.len()) {
        local end=text.find(":",at),type=text.slice(at,end),kind=text.slice(end+1,end+2);at=end+2;
        end=text.find(":",at);local n=text.slice(at,end).tointeger();at=end+1;
        local value=text.slice(at,at+n);at+=n;
        data.push({Type=type,Value=kind=="i" ? value.tointeger():kind=="f" ? value.tofloat():kind=="b" ? value=="1":value});
    }
    local r=this.reader(data);item.onDeserialize(r);if(r.Index!=data.len())throw "Unread native fixture data";return item;
};
