// One two-stage native assignment. No target creation, reveal, tooltip or defender refresh.
::OldExchangeRuntime.FieldReport <- {
    Marker="OE07.VerificationJob",
    function context(c) {
        local O=::OldExchangeRuntime,N=O.Native,w=N.unwrap(O.State),RT=getroottable();
        if(!O.Store.campaignCurrent(c) || w==null || N.unwrap(::World.State)!=w
            || w.isInLoadingScreen() || w.getCombatStartTime()!=0 || w.m.CombatProperties!=null)throw "Field report owner changed";
        if("Tactical" in RT && (::Tactical.isActive() || (N.hasMember(::Tactical,"State") && N.unwrap(::Tactical.State)!=null)))throw "No field report operation during tactical combat";
        return {World=w,Flags=c.Flags,Epoch=c.Epoch,Assets=::World.Assets,Player=N.unwrap(w.getPlayer())};
    },
    function current(c,owner) {
        local now=this.context(c);
        return now.World==owner.World && now.Flags==owner.Flags && now.Epoch==owner.Epoch && now.Assets==owner.Assets && now.Player==owner.Player;
    },
    function registered(p) {
        local N=::OldExchangeRuntime.Native;
        if(N.unwrap(::World.getEntityByID(p.getID()))!=p)return false;
        foreach(raw in ::World.EntityManager.getLocations())if(N.unwrap(raw)==p)return true;
        return false;
    },
    function ordinary(p,occupied=true) {
        local N=::OldExchangeRuntime.Native;
        if(p==null || !p.isAlive() || !p.isLocation() || !p.isDiscovered() || p.isAlliedWithPlayer()
            || p.getTypeID()!="location.bandit_camp" || p.getOwner()!=null || !this.registered(p)
            || p.isLocationType(::Const.World.LocationType.Unique))return false;
        foreach(key in ["OnDiscovered","OnEnter","OnDestroyed","OnEnterCallback","OnCombatWithPlayerCallback"])
            if(!N.hasMember(p.m,key) || p.m[key]!=null)return false;
        local f=p.getFlags();
        return !f.get("IsEventLocation") && !f.get("IsContractLocation") && (!occupied || p.getTroops().len()>0);
    },
    function seen(p,player){return !p.isHiddenToPlayer() && player.isAbleToSee(p);},
    function select(s,town) {
        local O=::OldExchangeRuntime,N=O.Native,candidates=[],player=N.unwrap(O.State).getPlayer();
        foreach(raw in ::World.EntityManager.getLocations()) {
            local p=N.unwrap(raw);if(!this.ordinary(p) || this.seen(p,player) || p.getFlags().has(this.Marker))continue;
            local d=town.getTile().getDistanceTo(p.getTile());if(d>=6 && d<=14)candidates.push(p);
        }
        candidates.sort(function(a,b){return a.getID()<b.getID() ? -1:a.getID()>b.getID() ? 1:0;});
        if(candidates.len()==0)return null;
        local start=O.Core.visitSeed(s)%candidates.len();
        for(local i=0;i<8 && i<candidates.len();i++) {
            local p=candidates[(start+i)%candidates.len()];if(!N.route(town.getTile(),p.getTile(),18,64))continue;
            local tile=p.getTile(),name=N.plain(p.getName()),place=N.plain(N.place(tile,{Anchor=town.getID(),AnchorName=town.getName()}));
            if(name=="" || name.len()>100 || place=="" || place.len()>160 || !O.Codec.utf8(name) || !O.Codec.utf8(place))continue;
            return {ID=p.getID(),Name=name,Type=p.getTypeID(),X=tile.SquareCoords.X,Y=tile.SquareCoords.Y,Place=place};
        }
        return null;
    },
    function target(s,quoted=false,occupied=true) {
        local N=::OldExchangeRuntime.Native,id=quoted ? s.VerificationTarget:s.JobTarget,p=N.unwrap(::World.getEntityByID(id));
        if(!this.ordinary(p,occupied))return null;
        local tile=p.getTile();
        if(p.getTypeID()!=(quoted ? s.VerificationType:s.JobTargetType) || N.plain(p.getName())!=(quoted ? s.VerificationName:s.JobTargetName)
            || tile.SquareCoords.X!=(quoted ? s.VerificationX:s.JobX) || tile.SquareCoords.Y!=(quoted ? s.VerificationY:s.JobY))return null;
        return p;
    },
    function available(s) {
        if(::World.Contracts.getActiveContract()!=null || s.VerificationTarget<1)return false;
        local O=::OldExchangeRuntime,N=O.Native,p=this.target(s,true);
        if(p==null || this.seen(p,N.unwrap(O.State).getPlayer()) || p.getFlags().has(this.Marker))return false;
        local town=N.unwrap(::World.getEntityByID(s.Anchor));
        if(town==null || !town.isAlive() || !town.isAlliedWithPlayer())return false;
        local distance=town.getTile().getDistanceTo(p.getTile());return distance>=6 && distance<=14 && N.route(town.getTile(),p.getTile(),18,64);
    },
    function bound(c,owner,p,flags,s) {
        return this.current(c,owner) && this.target(s,false,false)==p && p.getFlags()==flags;
    },
    function quarantine(c,s,text) {
        if(!::OldExchangeRuntime.Store.current(c))return false;
        local inProgress=["active","spawning"].find(s.JobStatus)!=null;
        if(s.Blocked && !inProgress && s.Notice==text)return false;
        s.Blocked=true;if(inProgress)s.JobStatus="blocked";
        s.Notice=text;::OldExchangeRuntime.Core.advance(s);::OldExchangeRuntime.Store.save(c,s);return false;
    },
    function accept(c,s) {
        local O=::OldExchangeRuntime,N=O.Native,owner=this.context(c);
        if(!this.available(s))return O.Service.message("No unchanged, mapped occupied camp is available for this report.");
        local p=this.target(s,true),flags=p.getFlags();
        if(!this.current(c,owner) || !this.available(s) || p!=this.target(s,true) || p.getFlags()!=flags || flags.has(this.Marker))return O.Service.message("The mapped camp changed before acceptance.");
        if(!O.Core.beginJob(s,N.day(),"verification"))return O.Service.message("No field report is available in this meeting.");
        local run=function() {
            // Complete nonpaying binding and cleanup obligation precede marker I/O.
            O.Store.save(c,s);
            if(!this.bound(c,owner,p,flags,s) || !this.ordinary(p) || this.seen(p,owner.Player) || flags.has(this.Marker)) {
                this.quarantine(c,s,"The field report changed during acceptance. Its reserved assignment needs review.");
                return O.Service.message(s.Notice);
            }
            local error=null;try{flags.set(this.Marker,s.Job);}catch(e){error=e;}
            if(!this.bound(c,owner,p,flags,s))return O.Service.message("The company or target changed during assignment. Do not repeat acceptance.");
            local confirmed=false;try{confirmed=flags.has(this.Marker) && flags.get(this.Marker)==s.Job;}catch(e){}
            if(!confirmed) {
                this.quarantine(c,s,"The camp marker could not be verified. The reserved field report needs review; no Tallies were paid.");
                return O.Service.message(s.Notice);
            }
            s.JobStatus="active";s.Notice="Scout "+s.JobTargetName+", "+s.JobPlace+". Confirm that it is occupied, then enter "+s.JobTownName+" before day "+s.JobDeadline+". Reward on return: 2 Tallies.";
            O.Core.advance(s);O.Store.save(c,s);return {OK=true,Message=s.Notice};
        }.bindenv(this);
        O.Busy++;try{local result=run();O.Busy--;return result;}catch(e){O.Busy--;throw e;}
    },
    function observe(c,s) {
        local O=::OldExchangeRuntime,N=O.Native;
        if(s.JobKind!="verification" || s.JobStatus!="active" || s.ProofResult=="occupied" || !N.idle())return false;
        local owner=this.context(c),p=this.target(s),flags=p==null ? null:p.getFlags();
        if(p==null || !flags.has(this.Marker) || flags.get(this.Marker)!=s.Job)return O.Core.closeJob(s,"failed");
        if(!this.seen(p,owner.Player))return false;
        if(!this.bound(c,owner,p,flags,s) || !this.ordinary(p) || !flags.has(this.Marker) || flags.get(this.Marker)!=s.Job || !this.seen(p,owner.Player))throw "Field evidence changed";
        return O.Core.proveVerification(s,N.day());
    },
    function cleanup(c,s,remove=true) {
        local O=::OldExchangeRuntime,N=O.Native;
        if(s.JobKind!="verification" || !s.CleanupPending || ["active","spawning","blocked"].find(s.JobStatus)!=null)return false;
        local owner=this.context(c),p=N.unwrap(::World.getEntityByID(s.JobTarget)),flags=null;
        if(p!=null && p.isAlive()) {
            if(this.target(s,false,false)!=p)return this.quarantine(c,s,"The field report's marker owner changed. Cleanup needs review.");
            flags=p.getFlags();
            if(flags.has(this.Marker)) {
                if(flags.get(this.Marker)!=s.Job)return this.quarantine(c,s,"A different camp marker is present. Nothing was removed.");
                if(!remove || s.Blocked)return false; // Unknown earlier removal is never replayed.
                local run=function() {
                    // A persisted quarantine precedes the one removal attempt. Only
                    // confirmed absence in this operation lifts our own quarantine.
                    s.Blocked=true;O.Core.advance(s);O.Store.save(c,s);
                    if(!this.bound(c,owner,p,flags,s) || !flags.has(this.Marker) || flags.get(this.Marker)!=s.Job)throw "Cleanup owner changed";
                    try{flags.remove(this.Marker);}catch(e){}
                    if(!this.bound(c,owner,p,flags,s))throw "Cleanup owner changed after removal";
                    if(flags.has(this.Marker)) {
                        return this.quarantine(c,s,"Camp marker removal was not confirmed. It will not be repeated automatically.");
                    }
                    s.CleanupPending=false;s.Blocked=false;O.Core.advance(s);O.Store.save(c,s);return true;
                }.bindenv(this);
                O.Busy++;try{local result=run();O.Busy--;return result;}catch(e){O.Busy--;throw e;}
            }
        }
        if(!this.current(c,owner))throw "Field cleanup company changed";
        // A missing/dead original target or positively absent exact marker needs no write.
        s.CleanupPending=false;O.Core.advance(s);O.Store.save(c,s);return true;
    }
};
