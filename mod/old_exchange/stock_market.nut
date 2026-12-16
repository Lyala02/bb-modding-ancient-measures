local S=::OldExchangeRuntime.Stock;
S.prepareVisit <- function(s,port) {
    local O=::OldExchangeRuntime;
    if(O.Busy>0)throw "The Exchange is occupied";
    this.Frozen=true;local pool=[],chosen={},seed=O.Core.visitSeed(s),previous=s.PreviousPrimary;
    O.Busy++;local error=null;
    try {
        local definitions=this.listDefinitions();
        foreach(metadata in definitions) {
            local d=this.Definitions[metadata.ID];if(d.Channel!="rotation")continue;
            try{if(this.eligible(d,s,port))pool.push(d);}catch(e){O.warn("Offer eligibility refused: "+d.ID);}
        }
        // Category positions are deliberate. Providers join their category, never overwrite a row.
        local categories=["weapon","weapon","attachment","preparation","tool","special"];
        for(local i=0;i<6;i++) {
            local candidates=[],category=categories[i];
            if(i==5 && seed%3!=0)category="attachment";
            foreach(d in pool)if(!(d.ID in chosen) && d.Category==category && (i!=0 || (d.ID!=previous && d.Group!="ranged"))
                && (i!=1 || d.Group=="ranged") && ((i!=3 && i!=4) || d.Price<=3))candidates.push(d);
            if(candidates.len()==0)foreach(d in pool)if(!(d.ID in chosen) && d.Category==category)candidates.push(d);
            if(candidates.len()==0)foreach(d in pool)if(!(d.ID in chosen) && (i!=4 || d.Price<=3))candidates.push(d);
            s["Goods"+i]="";
            while(candidates.len()>0) {
                local weight=0;foreach(d in candidates)weight+=d.Weight;
                seed=(seed*173+37)%65521;local ticket=seed%weight,pick=0;
                foreach(index,d in candidates){ticket-=d.Weight;if(ticket<0){pick=index;break;}}
                local d=candidates[pick];candidates.remove(pick);
                try {
                    local q=this.prepare(d,s,port);s["Goods"+i]=this.bounded(q);chosen[d.ID] <- true;
                    if(i==0)s.PreviousPrimary=d.ID;break;
                }catch(e){O.warn("Offer preparation refused: "+d.ID+": "+e);}
            }
        }
    }catch(e){error=e;}O.Busy--;
    if(error!=null)throw error;
};
S.compatible <- function(q) {
    if(!(q.ID in this.Definitions))return false;
    local d=this.Definitions[q.ID];
    if(d.Owner!=q.Owner || d.Revision!=q.Revision || d.Price!=q.Price || d.Category!=q.Category || d.Items.len()!=q.Items.len())return false;
    foreach(i,row in d.Items)if(row.Script!=q.Items[i].Script || row.ID!=q.Items[i].ID || row.Count!=q.Items[i].Count)return false;
    return true;
};
S.publicRow <- function(q,channel,index,s,port) {
    local O=::OldExchangeRuntime,day=port.day(),near=port.near(s),slots=0,reason="";
    foreach(row in q.Items)slots+=row.Count;
    if(!this.compatible(q))reason="The provider or definition version is unavailable";
    else if(q.Status=="sold")reason="Purchased";
    else if(q.Status!="open" || O.Core.isBlocked(s))reason="This claim requires review";
    else {
        local d=this.Definitions[q.ID];
        reason=this.staticRefusal(d,{Day=day,Broker=s.Broker==0 ? "factor":"wayfinder",DLC=d.DLC.len()==0 ? {}:port.stockDLC()});
        if(reason=="") {
            if(!O.Core.active(s,day))reason="This broker visit has ended";
            else if(!near)reason="Meet the broker near "+s.AnchorName;
            else if(s.Revision>O.Core.Maximum-2)reason="This visit's transaction sequence is exhausted";
            else if(s.Balance<q.Price)reason="Insufficient Tallies";
            else if(port.slots()<slots)reason="Not enough free inventory slots";
        }
    }
    return {Channel=channel,Index=index,Kind="item",Name=q.Name,Icon=q.Icon,Price=q.Price,Status=q.Status,Text="",
        Details=q.Details,Slots=slots,Reason=reason,CanBuy=reason=="",CanInspect=s.Unlocked && s.Visit>0 && day<s.Expires && near};
};
S.view <- function(s,port) {
    local goods=[],orders=[];
    for(local i=0;i<6;i++){local q=this.quote(s["Goods"+i]);if(q!=null)goods.push(this.publicRow(q,"goods",i,s,port));}
    foreach(q in this.orders(s))orders.push(this.publicRow(q,"order",q.ID,s,port));
    return {Goods=goods,Orders=orders};
};
S.recover <- function(s) {
    local O=::OldExchangeRuntime,orders=this.orders(s),changed=false;this.Frozen=true;
    for(local i=0;i<6;i++) {
        local q=this.quote(s["Goods"+i]);if(q!=null && q.Status=="pending"){q.Status="blocked";s["Goods"+i]=this.bounded(q);changed=true;}
    }
    foreach(q in orders)if(q.Status=="pending"){q.Status="blocked";changed=true;}
    if(changed){s.StockOrders=O.Codec.pack(orders);s.Blocked=true;s.Notice="An interrupted claim needs review. Further payments are disabled.";}
};
// One guarded item settlement path for goods and provider orders; no external financial callback.
S.purchase <- function(r) {
    local O=::OldExchangeRuntime,C=O.Core,service=O.Service,port=service.Port;
    if(!O.Ready || O.Busy>0)return service.message("The Exchange is not ready for a purchase.");
    local c=O.Store.capture(),s=c.State;
    if(!service.admission(r,c) || !("Channel" in r) || !("Index" in r) || ["goods","order"].find(r.Channel)==null
        || s.Revision>C.Maximum-2)return service.message("This claim has changed. Review the current visit.");
    local orders=this.orders(s),q=null,orderIndex=-1;
    if(r.Channel=="goods") {
        if(typeof r.Index!="integer" || r.Index<0 || r.Index>=6)return service.message("Unknown goods row.");
        q=this.quote(s["Goods"+r.Index]);
    } else foreach(i,row in orders)if(row.ID==r.Index){q=row;orderIndex=i;break;}
    if(q==null || !this.compatible(q) || q.Status!="open" || s.Balance<q.Price)return service.message("This claim is unavailable.");
    local d=this.Definitions[q.ID],delivery=port.delivery(),items=[],specs=[],failure=null,result=null;
    local writeQuote=function() {
        if(r.Channel=="goods")s["Goods"+r.Index]=this.bounded(q);
        else {orders[orderIndex]=q;s.StockOrders=O.Codec.pack(orders);}
    }.bindenv(this);
    local current=function(){return O.Store.current(c) && c.Flags.get(O.Store.Key)==c.Raw && port.sameDelivery(delivery);};
    local run=function() {
        // All foreign/native callbacks run inside the busy I/O/reentry guard.
        local context=this.context(s,port),reason=this.staticRefusal(d,context);
        if(reason!="")return service.message(reason);
        local admitted=false;
        try{admitted=this.providerAllows(d,context);}catch(e){}
        if(!admitted || !current()) {
            if(current()){q.Status="unavailable";writeQuote();C.advance(s);O.Store.save(c,s);}
            return service.message("The claim's conditions have changed. Nothing was charged.");
        }
        local count=0;foreach(spec in q.Items)count+=spec.Count;
        if(port.slots()<count)return service.message("Make room in the inventory before claiming this parcel.");
        try {
            foreach(spec in q.Items)for(local n=0;n<spec.Count;n++) {
                local item=port.stockCreate(spec.Script);
                if(!current())throw "Company changed during construction";
                if("Configure" in d)d.Configure.call({},item,O.Codec.copy(q.Data));
                if("Flags" in d)foreach(k,v in d.Flags)item.getFlags().set(k,v);
                port.stockRestore(item,spec,d.Adapter);items.push(item);specs.push(spec);
                if(!current())throw "Company changed during configuration";
            }
        }catch(e) {
            if(current()){q.Status="unavailable";writeQuote();C.advance(s);O.Store.save(c,s);}
            return service.message("This parcel could not be reconstructed. Nothing was charged.");
        }
        if(!current() || !service.admission(r,c) || port.slots()<items.len())return service.message("The company or inventory changed. Nothing was charged.");
        service.writeAhead(c,s,function(){q.Status="pending";writeQuote();}.bindenv(this));
        local duplicate=false,still=current;
        return service.settleBody(c,s,{
            insert=function(){
                foreach(item in items) {
                    if(!still())throw "Delivery owner changed";
                    port.insert(delivery,item);if(!still() || !port.contains(delivery,item))throw "Delivery not accepted";
                }
            }.bindenv(this),
            current=function(){return still();},
            again=function(){return still();},
            complete=function(){
                local ok=true;
                foreach(i,item in items)if(!port.contains(delivery,item) || !port.stockMatches(item,specs[i],d.Adapter))ok=false;
                local stash=delivery.Stash.getItems();
                foreach(i,item in items) {
                    local copies=0;foreach(slot in stash)if(slot==item)copies++;
                    if(copies>1)duplicate=true;
                    if(copies!=1)ok=false;
                }
                return ok;
            }.bindenv(this),
            pay=function(stopped){
                if(q.Price>0)C.pay(s,q.Price,port.day(),q.Name);
                if(r.Channel=="order") {
                    local done=this.fulfilled(s);done.push(q.ID);s.StockFulfilled=O.Codec.pack(done);
                    orders.remove(orderIndex);s.StockOrders=O.Codec.pack(orders);
                } else {q.Status="sold";writeQuote();}
                s.Notice=q.Name+(q.Price==0 ? " claimed.":" purchased for "+q.Price+(q.Price==1 ? " Tally.":" Tallies."));
            }.bindenv(this),
            quarantine=function(){
                local clean=!duplicate && port.sameDelivery(delivery);
                if(clean)foreach(item in items) {
                    if(port.contains(delivery,item))try{port.remove(delivery,item);}catch(e){}
                    if(!still())return service.message("The company changed during delivery recovery.");
                }
                if(!port.sameDelivery(delivery))clean=false;
                foreach(item in items)if(port.contains(delivery,item))clean=false;
                q.Status=clean ? "open":"blocked";if(!clean)s.Blocked=true;writeQuote();
                s.Notice=clean ? "The parcel was restored. No Tallies were charged.":"An incomplete claim needs review. Further payments are disabled.";
                return null;
            }.bindenv(this)
        });
    }.bindenv(this);
    try{result=service.guardBusy(run);}catch(e){failure=e;}
    if(result==null) {
        if(failure!=null)throw failure;
        throw "Claim interrupted";
    }
    return result;
};
