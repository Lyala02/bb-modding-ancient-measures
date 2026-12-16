// Real core/store/controller, native tag and stash classes, emulated engine edges.
::OldExchangeRuntime <- {Epoch=1,Ready=false,Busy=0,State=null,ScreenOpen=false};
foreach(file in ["core","codec","catalogue","store","refit","service","field_report","bonded"])dofile(ROOT+"/mod/old_exchange/"+file+".nut");
dofile(REFERENCE+"/vanilla/scripts/tools/tag_collection.nut");
dofile(REFERENCE+"/vanilla/scripts/items/stash_container.nut");
::World <- {Flags=null,Assets=null};
::Fixture <- {
    Day=13,Near=true,Idle=true,Targets=null,Stash=null,NextItem=0,Inserted=0,
    InsertFailure=0,BeforeInsert=false,LoadOnInsert=false,AfterCreate=null,
    RevealFailure=false,RevealAfter=false,RevealPartial=false,RevealCount=0,CanPlace=true,SpawnCount=0,CanRoute=true,DestinationValid=true,
    function flags(){local f=clone ::tag_collection;f.m={};return f;},
    function stash(slots=10){local x=clone ::stash_container;x.m=clone ::stash_container.m;x.m.Items=[];x.m.Items.resize(slots,null);x.m.IsResizable=false;x.m.ID=10;return x;},
    function reset(slots=10) {
        local O=::OldExchangeRuntime;
        O.Epoch++;O.Ready=false;O.Busy=0;
        O.Refit.clear();
        ::World.Flags=this.flags();this.Stash=this.stash(slots);
        this.Day=13;this.Near=true;this.Idle=true;this.Targets={};this.Targets[100] <- false;
        this.NextItem=0;this.Inserted=0;this.InsertFailure=0;this.BeforeInsert=false;this.LoadOnInsert=false;
        this.AfterCreate=null;this.RevealFailure=false;this.RevealAfter=false;this.RevealPartial=false;this.RevealCount=0;this.CanPlace=true;this.SpawnCount=0;
        this.CanRoute=true;this.DestinationValid=true;
        if("Native" in O){O.Native.TownProof=null;O.Native.TownContext=null;}
        ::World.Assets={getStash=function(){return ::Fixture.Stash;}};
        O.Store.initialize("test world","c1-"+O.Epoch); // Explicit synthetic account identity, separate from the world seed.
        local c=O.Store.capture(),s=c.State;
        s.Seed=1; // This fixture explicitly starts with the three-Tally Arming Sword.
        O.Core.intro(s,10,true);O.Core.open(s,13,7,"Feld",100,8,"Hohen");O.Store.save(c,s);
        O.Service.Port=this;
    },
    function request(index=0){local c=::OldExchangeRuntime.Store.capture();return {Epoch=c.Epoch,Visit=c.State.Visit,Revision=c.State.Revision,Index=index};},
    function day(){return this.Day;},function near(s){return this.Near;},function idle(own=false){return this.Idle;},
    function validTarget(id){return id in this.Targets && !this.Targets[id];},
    function informationAdmission(){return true;},
    function validInformation(s,index,info=null,delivered=false) {
        local id=s["O"+index+"_Target"];
        return id in this.Targets && (delivered ? this.Targets[id]:!this.Targets[id]);
    },
    function reportInfo(s,index){return {Name="Robbers' Hollow",Place="northeast of "+s.AnchorName};},
    function discovered(id){return id in this.Targets && this.Targets[id];},
    function reveal(id,proof=null){
        if(this.RevealFailure && !this.RevealAfter)throw "Reveal before mutation";
        if(proof!=null)proof.Started=true;
        if(this.RevealPartial)throw "Fog revealed but marker failed";
        this.Targets[id]=true;this.RevealCount++;if(this.RevealFailure)throw "Reveal callback";
    },
    function slots(){local n=0;foreach(x in this.Stash.m.Items)if(x==null)n++;return n;},
    function delivery(){return {Assets=::World.Assets,Stash=this.Stash};},
    function sameDelivery(d){return d.Stash==this.Stash && d.Assets==::World.Assets;},
    function createItem(script,variant=0) {
        local item={Instance=++this.NextItem,Script=script,Variant=variant,Condition=1,
            getInstanceID=function(){return this.Instance;},
            onAddedToStash=function(id){},onRemovedFromStash=function(id){}};
        if(this.AfterCreate!=null)this.AfterCreate();return item;
    },
    function itemMatches(item,script,variant){return item.Script==script && item.Variant==variant && item.Condition==1;},
    function contains(d,item){foreach(other in d.Stash.m.Items)if(other==item)return true;return false;},
    function insert(d,item) {
        this.Inserted++;
        if(this.BeforeInsert && this.Inserted==this.InsertFailure)throw "Insert before write";
        if(d.Stash.add(item)==null)throw "Full stash";
        if(this.LoadOnInsert) {
            ::OldExchangeRuntime.Epoch++;::World.Flags=this.flags();this.Stash=this.stash();
            ::OldExchangeRuntime.Ready=false;::OldExchangeRuntime.Store.initialize("different world","c2-"+::OldExchangeRuntime.Epoch);return;
        }
        if(this.Inserted==this.InsertFailure)throw "Added callback failed";
    },
    function remove(d,item){d.Stash.remove(item);},
    function jobPlan(s){return this.CanPlace ? {X=11,Y=12}:null;},
    function dispatchValid(id){return id==8 && this.DestinationValid;},
    function collectionPlan(s){return this.CanRoute && this.DestinationValid && s.CollectTown>0 && s.CollectTown!=s.Anchor && s.CollectName!="";},
    function townCurrent(proof){return proof!=null && "Valid" in proof && proof.Valid;},
    function dispatchPlan(s){return this.CanRoute && this.dispatchValid(s.DispatchTarget);},
    function spawn(s,p){this.SpawnCount++;return {ID=900+s.Job,X=11,Y=12};}
};
