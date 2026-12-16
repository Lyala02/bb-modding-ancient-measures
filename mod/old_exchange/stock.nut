// Additive public Stock API 1. Definitions/functions are process-local; quotes are plain data.
::OldExchangeRuntime.Stock <- {
    APIVersion=1,Providers={},Definitions={},Frozen=false,
    Limits={Providers=16,Definitions=256,Goods=6,Orders=8,Fulfilled=64,PayloadBytes=512,PayloadFields=16,DescriptorBytes=1536},
    function result(ok,code,field=""){return {OK=ok,Code=code,Field=typeof field=="string" && field.len()<=160 ? field:"invalid value"};},
    function text(v,maximum=64){return typeof v=="string" && v.len()>0 && v.len()<=maximum;},
    function identifier(v,offer=false) {
        if(!this.text(v,offer ? 97:48))return false;
        local colons=0;foreach(c in v) {
            if(c==58){colons++;continue;}
            if(!((c>=97 && c<=122) || (c>=48 && c<=57) || c==95 || c==45 || c==46))return false;
        }
        return colons==(offer ? 1:0) && (!offer || (v.find(":")>0 && v.find(":")<v.len()-1));
    },
    function registerProvider(id,metadata) {
        if(this.Frozen)return this.result(false,"registry_closed");
        if(!this.identifier(id) || typeof metadata!="table" || !("Name" in metadata) || !("Version" in metadata)
            || !this.text(metadata.Name,80) || !this.text(metadata.Version,32))return this.result(false,"invalid_provider",id);
        if(id in this.Providers)return this.result(false,"duplicate_provider",id);
        if(this.Providers.len()>=this.Limits.Providers)return this.result(false,"provider_limit",id);
        this.Providers[id] <- {Name=metadata.Name,Version=metadata.Version};return this.result(true,"registered");
    },
    function registerOffer(id,definition) {
        if(this.Frozen)return this.result(false,"registry_closed");
        if(!this.identifier(id,true))return this.result(false,"invalid_id",id);
        local owner=id.slice(0,id.find(":"));if(!(owner in this.Providers))return this.result(false,"missing_provider",owner);
        if(id in this.Definitions)return this.result(false,"duplicate_definition",id);
        if(this.Definitions.len()>=this.Limits.Definitions)return this.result(false,"definition_limit",id);
        try {
            if(typeof definition!="table")throw "definition";
            local d={Revision=1,Channel="rotation",Category="special",Price=1,MinDay=13,Weight=5,
                Brokers=["factor","wayfinder"],DLC=[],Limit="visit",Free=false,Items=[],Adapter="fixed",Group="general"};
            foreach(k,v in definition) {
                if(!(k in d) && ["IsEligible","Configure","Flags"].find(k)==null)throw k;
                if(k=="IsEligible" || k=="Configure") {if(typeof v!="function")throw k;d[k] <- v;}
                else d[k] <- ::OldExchangeRuntime.Codec.copy(v);
            }
            foreach(k in ["Revision","Price","MinDay","Weight"])if(!::OldExchangeRuntime.Core.integer(d[k]))throw k;
            if(d.Revision<1 || d.Price>8 || d.MinDay>1000000 || d.Weight<1 || d.Weight>100)throw "bounds";
            if(["rotation","order"].find(d.Channel)==null || ["weapon","attachment","tool","preparation","special"].find(d.Category)==null)throw "channel/category";
            if(d.Channel=="order" ? d.Limit!="company_once":d.Limit!="visit")throw "Limit";
            if(["general","melee","ranged"].find(d.Group)==null || (d.Category!="weapon" && d.Group!="general"))throw "Group";
            if(typeof d.Free!="bool" || (d.Price==0 && !(d.Channel=="order" && d.Free)) || (d.Free && d.Price!=0))throw "Free";
            if(typeof d.Brokers!="array" || d.Brokers.len()<1 || d.Brokers.len()>2)throw "Brokers";
            local seen={};foreach(b in d.Brokers){if(["factor","wayfinder"].find(b)==null || b in seen)throw "Brokers";seen[b] <- true;}
            if(typeof d.DLC!="array" || d.DLC.len()>4)throw "DLC";
            foreach(k in d.DLC)if(["Unhold","Wildmen","Desert","Lindwurm"].find(k)==null)throw "DLC";
            if(typeof d.Items!="array" || d.Items.len()<1 || d.Items.len()>4)throw "Items";
            local quantity=0;
            foreach(row in d.Items) {
                if(typeof row!="table" || row.len()!=3 || !("Script" in row) || !("ID" in row) || !("Count" in row))throw "Items.shape";
                if(!this.text(row.Script,128) || row.Script.len()<15 || row.Script.slice(0,14)!="scripts/items/" || row.Script.find("..")!=null)throw "Items.Script";
                foreach(c in row.Script)if(!((c>=97 && c<=122) || (c>=48 && c<=57) || c==95 || c==47))throw "Items.Script";
                if(!this.text(row.ID,97) || !::OldExchangeRuntime.Core.integer(row.Count,1) || row.Count>8)throw "Items.ID/Count";
                quantity+=row.Count;
            }
            if(quantity>8)throw "Items.quantity";
            // Rich adapters are explicitly internal, never arbitrary factories.
            if(d.Adapter!="fixed" && !(owner=="mod_old_exchange" && d.Adapter=="named"))throw "Adapter";
            if("Flags" in d) {this.payload(d.Flags);foreach(k,v in d.Flags)if(k.len()<=owner.len()+1 || k.slice(0,owner.len()+1)!=owner+".")throw "Flags.namespace";}
            d.ID <- id;d.Owner <- owner;this.Definitions[id] <- d;return this.result(true,"registered");
        }catch(e){return this.result(false,"invalid_definition",e.tostring());}
    },
    function getCapabilities(){local out=::OldExchangeRuntime.Codec.copy(this.Limits);out.APIVersion <- 1;out.Channels <- ["rotation","order"];out.SaveSchema <- 8;out.MaximumStateBytes <- ::OldExchangeRuntime.Store.MaximumBytes;return out;},
    function listDefinitions(provider=null) {
        local out=[];foreach(id,d in this.Definitions)if(provider==null || d.Owner==provider)
            out.push({ID=id,Provider=d.Owner,Revision=d.Revision,Channel=d.Channel,Category=d.Category,Price=d.Price,MinDay=d.MinDay});
        out.sort(function(a,b){return a.ID<b.ID ? -1:a.ID>b.ID ? 1:0;});return out;
    },
    function payload(value) {
        if(typeof value!="table" || value.len()>this.Limits.PayloadFields)throw "Invalid payload fields";
        foreach(k,v in value)if(!this.text(k,64) || ["string","integer","bool","float"].find(typeof v)==null)throw "Invalid payload scalar";
        local raw=::OldExchangeRuntime.Codec.pack(value);if(raw.len()>this.Limits.PayloadBytes)throw "Payload byte limit";return raw;
    },
    function orders(s){return ::OldExchangeRuntime.Codec.unpack(s.StockOrders);},
    function fulfilled(s){return ::OldExchangeRuntime.Codec.unpack(s.StockFulfilled);},
    function quote(raw){return raw=="" ? null : ::OldExchangeRuntime.Codec.unpack(raw);},
    function compatible(q) {return q.ID in this.Definitions && this.Definitions[q.ID].Owner==q.Owner && this.Definitions[q.ID].Revision==q.Revision;},
    function context(s,port) {return {Day=port.day(),Visit=s.Visit,Broker=s.Broker==0 ? "factor":"wayfinder",Renown=port.stockRenown(),DLC=port.stockDLC()};},
    function staticRefusal(d,context) {
        if(context.Day<d.MinDay)return "This claim becomes available on day "+d.MinDay+".";
        if(d.Brokers.find(context.Broker)==null)return "Collect this claim from "+(d.Brokers[0]=="factor" ? "the Factor.":"the Wayfinder.");
        foreach(gate in d.DLC)if(!(gate in context.DLC) || !context.DLC[gate])return "This claim requires downloadable content that is unavailable.";
        return "";
    },
    function providerAllows(d,context) {
        return !("IsEligible" in d) || d.IsEligible.call({},::OldExchangeRuntime.Codec.copy(context))==true;
    },
    function eligible(d,s,port) {
        local context=this.context(s,port);
        return this.staticRefusal(d,context)=="" && this.providerAllows(d,context);
    },
    function bounded(q) {
        local raw=::OldExchangeRuntime.Codec.pack(q);if(raw.len()>this.Limits.DescriptorBytes)throw "Quote byte limit";return raw;
    },
    function prepare(d,s,port,data=null,source="") {
        local C=::OldExchangeRuntime.Codec,q={ID=d.ID,Owner=d.Owner,Revision=d.Revision,Price=d.Price,Status="open",Category=d.Category,
            Data=data==null ? {}:C.copy(data),Source=source,Items=[],Name="",Icon="",Details=""};
        foreach(row in d.Items) {
            local item=port.stockCreate(row.Script);
            if(item.getID()!=row.ID)throw "Constructor identity mismatch";
            if("Configure" in d)d.Configure.call({},item,C.copy(q.Data));
            if("Flags" in d)foreach(k,v in d.Flags)item.getFlags().set(k,v);
            if(item.getID()!=row.ID || item.isConsumed())throw "Configured identity mismatch";
            local spec={Script=row.Script,ID=row.ID,Count=row.Count,Variant=item.getVariant(),Roll=port.stockRoll(item,d.Adapter)};
            q.Items.push(spec);
            if(q.Name==""){q.Name=port.stockText(item.getName(),100);q.Icon="ui/items/"+item.getIcon();}
            local detail=port.stockDetails(item);if(q.Items.len()>1)q.Details+="\n";
            q.Details+=row.Count+" x "+port.stockText(item.getName(),100)+"\n"+detail;
        }
        q.Details=port.stockText(q.Details,500);
        this.bounded(q);return q;
    },
    function validateState(s) {
        local C=::OldExchangeRuntime.Codec,orders=this.orders(s),done=this.fulfilled(s);
        if(typeof orders!="array" || orders.len()>8 || typeof done!="array" || done.len()>64 || done.len()+orders.len()>64)throw "Stock account bounds";
        local seen={};foreach(id in done){if(!this.identifier(id,true) || id in seen)throw "Invalid retired order";seen[id] <- true;}
        local all=[];for(local i=0;i<6;i++){local q=this.quote(s["Goods"+i]);if(q!=null)all.push(q);}
        foreach(q in orders){if(q.ID in seen)throw "Duplicate saved order";seen[q.ID] <- true;all.push(q);}
        foreach(q in all) {
            if(typeof q!="table" || q.len()!=12 || !this.identifier(q.ID,true) || !this.identifier(q.Owner) || q.ID.slice(0,q.ID.find(":"))!=q.Owner
                || !::OldExchangeRuntime.Core.integer(q.Revision,1) || !::OldExchangeRuntime.Core.integer(q.Price) || q.Price>8
                || ["open","pending","sold","blocked","unavailable"].find(q.Status)==null || !this.text(q.Name,100)
                || !this.text(q.Icon,160) || typeof q.Details!="string" || typeof q.Source!="string" || q.Source.len()>97
                || ["weapon","attachment","tool","preparation","special"].find(q.Category)==null
                || typeof q.Items!="array" || q.Items.len()<1 || q.Items.len()>4)throw "Invalid quote";
            this.payload(q.Data);this.bounded(q);local count=0;
            foreach(row in q.Items) {
                if(typeof row!="table" || row.len()!=5 || !this.text(row.Script,128) || !this.text(row.ID,97)
                    || !::OldExchangeRuntime.Core.integer(row.Count,1) || row.Count>8 || !::OldExchangeRuntime.Core.integer(row.Variant)
                    || typeof row.Roll!="table")throw "Invalid quote component";count+=row.Count;
            }
            if(count>8)throw "Quote quantity limit";
        }
        return true;
    },
    function hasPending(s) {
        foreach(q in this.orders(s))if(q.Status=="pending" || q.Status=="blocked")return true;
        for(local i=0;i<6;i++){local q=this.quote(s["Goods"+i]);if(q!=null && (q.Status=="pending" || q.Status=="blocked"))return true;}
        return false;
    },
    function readOwner() {
        local O=::OldExchangeRuntime;
        local world=::World,flags=world.Flags,epoch=O.Epoch,native=O.State,store=O.Store,service=O.Service,p=service.Port,stock=this,core=O.Core;
        return function(){return ::OldExchangeRuntime==O && ::World==world && world.Flags==flags && O.Epoch==epoch
            && O.Ready && O.State==native && O.Store==store && O.Service==service && service.Port==p && O.Stock==stock && O.Core==core;};
    },
    function getAccessState() {
        local O=::OldExchangeRuntime,unavailable={OK=true,Code="no_campaign",Unlocked=false,ValidMeeting=false,NextOpportunity=null};
        if(!O.Ready)return unavailable;
        local store=O.Store,p=O.Service.Port,core=O.Core,current=this.readOwner();
        try {
            local c=store.capture(),s=c.State;
            // Native getters execute script. Never present an old meeting as current.
            if(!current())return unavailable;
            local day=p.day();if(!current())return unavailable;
            local valid=core.active(s,day);
            if(valid){valid=p.near(s);if(!current())return unavailable;}
            if(valid){valid=p.idle(true);if(!current())return unavailable;}
            if(!current())return unavailable;
            return {OK=true,Code="ready",Unlocked=s.Unlocked,ValidMeeting=valid,NextOpportunity=s.NextVisit};
        }catch(e){if(!current())return unavailable;throw e;}
    },
    function getOrderStatus(id) {
        local O=::OldExchangeRuntime,unavailable={OK=true,Code="no_campaign",Status="locked"};
        if(!this.identifier(id,true))return this.result(false,"invalid_id");
        if(!O.Ready)return unavailable;
        local store=O.Store,port=O.Service.Port,current=this.readOwner(),status="locked";
        try {
            local c=store.capture(),s=c.State;
            if(!current())return unavailable;
            if(this.fulfilled(s).find(id)!=null)status="purchased";
            else foreach(q in this.orders(s))if(q.ID==id) {
                if(!this.compatible(q))status="provider_unavailable";
                else if(["blocked","pending","unavailable"].find(q.Status)!=null)status="interrupted";
                else if(!s.Unlocked)status="waiting_for_contact";
                else {
                    local minDay=this.Definitions[id].MinDay,day=port.day();
                    if(!current() || c.Flags.get(store.Key)!=c.Raw || !current())return unavailable;
                    if(day>=minDay)status="available";
                }
                break;
            }
            return {OK=true,Code="ready",Status=status};
        }catch(e){if(!current())return unavailable;throw e;}
    },
    function publishOrder(id,source,data=null) {
        local O=::OldExchangeRuntime;
        if(!O.Ready)return this.result(false,"no_campaign");
        if(O.Busy>0)return this.result(false,"busy");
        if(!this.identifier(id,true) || !(id in this.Definitions) || this.Definitions[id].Channel!="order")return this.result(false,"unknown_order");
        if(!this.text(source,97))return this.result(false,"invalid_source");
        local d=this.Definitions[id],c=O.Store.capture(),s=c.State,orders=this.orders(s),done=this.fulfilled(s),raw=null;
        if(done.find(id)!=null)return this.result(true,"purchased");
        try{raw=this.payload(data==null ? {}:data);}catch(e){return this.result(false,"invalid_payload",e.tostring());}
        foreach(q in orders)if(q.ID==id)return this.result(q.Source==source && this.payload(q.Data)==raw,q.Source==source && this.payload(q.Data)==raw ? "already_published":"conflicting_order");
        if(orders.len()>=8 || done.len()+orders.len()>=64)return this.result(false,"order_limit");
        if(O.Core.isBlocked(s) || s.Revision>O.Core.Maximum-2)return this.result(false,"account_unavailable");
        local q=null,error=null;O.Busy++;
        try {
            this.Frozen=true;
            // Publishing before contact is allowed; constructors still respect actual DLC.
            local dlc=O.Service.Port.stockDLC();foreach(k in d.DLC)if(!(k in dlc) || !dlc[k])throw "Required DLC unavailable";
            q=this.prepare(d,s,O.Service.Port,O.Codec.unpack(raw),source);
            if(!O.Store.current(c) || c.Flags.get(O.Store.Key)!=c.Raw)throw "Campaign changed";
            orders.push(q);s.StockOrders=O.Codec.pack(orders);O.Core.advance(s);O.Store.save(c,s);
        }catch(e){error=e;}O.Busy--;
        return error==null ? this.result(true,"published"):this.result(false,"preparation_failed",error.tostring());
    }
};
