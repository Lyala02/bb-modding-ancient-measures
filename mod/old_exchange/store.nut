// One bounded string in native World.Flags. A checkpoint owns the entire economy.
::OldExchangeRuntime.Store <- {
    Key="OldExchange01.State", MaximumBytes=49152,
    function keys(){local a=[];foreach(k,v in ::OldExchangeRuntime.Core.defaults())a.push(k);a.sort();return a;},
    function encode(s) {
        ::OldExchangeRuntime.Core.validate(s);local out="OE8:";
        foreach(k in this.keys()) {
            local v=typeof s[k]=="bool" ? (s[k] ? "1":"0"):s[k].tostring();
            out+=v.len()+":"+v;
        }
        if(out.len()>this.MaximumBytes)throw "Old Exchange state is too large";
        return out;
    },
    function decode(raw) {
        if(typeof raw!="string" || raw.len()>this.MaximumBytes || raw.len()<4 || raw.slice(0,4)!="OE8:")
            throw "Unsupported or damaged Old Exchange state";
        local s=::OldExchangeRuntime.Core.defaults(),at=4;
        foreach(k in this.keys()) {
            local end=raw.find(":",at);if(end==null || end==at || end-at>5)throw "Invalid state length";
            local digits=raw.slice(at,end);
            foreach(c in digits)if(c<48 || c>57)throw "Invalid state length";
            local n=digits.tointeger();if(n.tostring()!=digits)throw "Noncanonical state length";at=end+1;
            if(n>::OldExchangeRuntime.Core.fieldLimit(k) || at+n>raw.len())throw "Truncated Old Exchange state";
            local v=raw.slice(at,at+n);at+=n;
            switch(typeof s[k]) {
                case "string":s[k]=v;break;
                case "bool":if(v!="0" && v!="1")throw "Invalid saved bool";s[k]=v=="1";break;
                case "integer":
                    if(v.len()==0 || v.len()>10)throw "Invalid saved integer";
                    foreach(c in v)if(c<48 || c>57)throw "Invalid saved integer";
                    local value=v.tointeger();if(value.tostring()!=v)throw "Noncanonical saved integer";
                    s[k]=value;break;
            }
        }
        if(at!=raw.len())throw "Trailing Old Exchange data";
        return ::OldExchangeRuntime.Core.validate(s);
    },
    function owner(){return {Epoch=::OldExchangeRuntime.Epoch,Flags=::World.Flags};},
    function current(c){return c.Epoch==::OldExchangeRuntime.Epoch && c.Flags==::World.Flags;},
    // Ready, epoch, world flags, and the saved blob. Sites with extra checks keep them.
    function campaignCurrent(c) {
        return ::OldExchangeRuntime.Ready && this.current(c) && c.Flags.get(this.Key)==c.Raw;
    },
    function capture() {
        if(!::OldExchangeRuntime.Ready)throw "Old Exchange campaign is unavailable";
        local c=this.owner();c.Raw <- c.Flags.get(this.Key);c.State <- this.decode(c.Raw);
        if(!this.current(c))throw "Old Exchange campaign changed";return c;
    },
    function save(c,s) {
        local raw=this.encode(s);
        if(!this.current(c) || c.Flags.get(this.Key)!=c.Raw)throw "Stale Old Exchange transaction";
        if(!this.current(c))throw "Old Exchange campaign changed before commit";
        local error=null;
        try{c.Flags.set(this.Key,raw);}catch(e){error=e;}
        local committed=c.Flags.get(this.Key);
        if(!this.current(c) || committed!=raw)throw "Old Exchange commit interrupted";
        c.Raw=raw;c.State=clone s;
        if(error!=null && "logWarning" in getroottable())::logWarning("[OldExchange] State committed despite callback: "+error);
        return s;
    },
    function initialize(seed,accountToken) {
        ::OldExchangeRuntime.Ready=false;
        if("Refit" in ::OldExchangeRuntime)::OldExchangeRuntime.Refit.clear();
        local c=this.owner();
        if(c.Flags.has(this.Key))throw "Old Exchange new-campaign state already exists";
        if(!::OldExchangeRuntime.Core.token(accountToken,true))throw "Invalid new account identity";
        local s=::OldExchangeRuntime.Core.defaults();s.Seed=::OldExchangeRuntime.Core.seed(seed);s.CaseToken=accountToken;
        local raw=this.encode(s),error=null,exists=c.Flags.has(this.Key);
        if(!this.current(c) || exists)throw "Old Exchange initialization changed campaign";
        try{c.Flags.set(this.Key,raw);}catch(e){error=e;}
        local committed=c.Flags.get(this.Key);
        if(!this.current(c) || committed!=raw)throw "Old Exchange initialization interrupted";
        if(error!=null && "logWarning" in getroottable())::logWarning("[OldExchange] State initialized despite callback: "+error);
        ::OldExchangeRuntime.Ready=true;return s;
    },
    function load() {
        ::OldExchangeRuntime.Ready=false;
        if("Refit" in ::OldExchangeRuntime)::OldExchangeRuntime.Refit.clear();
        local c=this.owner(),raw=c.Flags.get(this.Key),s=this.decode(raw);
        if(!this.current(c))throw "Old Exchange load changed campaign";
        // An earlier checkpoint has no completed delivery. Require a new real presentation.
        if(s.EntryJob!=0){::OldExchangeRuntime.Core.clearEntry(s);::OldExchangeRuntime.Core.advance(s);}
        // A persisted pending native operation is deliberately not replayed.
        if("Stock" in ::OldExchangeRuntime)::OldExchangeRuntime.Stock.recover(s);
        for(local i=0;i<3;i++)if(s["O"+i+"_Status"]=="pending") {
            s.Blocked=true;s["O"+i+"_Status"]="blocked";
            s.Notice="An interrupted purchase needs review. Further payments are disabled.";
        }
        if(s.JobStatus=="spawning") {s.JobStatus="blocked";s.Blocked=true;s.Notice="An interrupted job placement needs review.";}
        if(s.CollectIntent!=""){s.Blocked=true;if(s.JobStatus=="active" || s.JobStatus=="spawning")s.JobStatus="blocked";s.Notice="An interrupted collection needs review. Nothing was paid or replaced.";}
        c.Raw <- raw;c.State <- s;
        if(this.encode(s)!=raw)this.save(c,s);
        local committed=c.Flags.get(this.Key);
        if(!this.current(c) || committed!=this.encode(s))throw "Old Exchange load interrupted";
        ::OldExchangeRuntime.Ready=true;return s;
    }
};
