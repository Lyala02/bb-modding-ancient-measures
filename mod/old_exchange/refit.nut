// One native armor service. Selection references live only in this screen/campaign session.
::OldExchangeRuntime.Refit <- {
    Context=null,NextToken=0,
    ArmorChanges=["Upgrade","Condition","ConditionMax","StaminaModifier"],
    UpgradeChanges=["Armor","PreviousCondition","PreviousStamina","StaminaModifier"],
    function weight(upgrade,previous){return upgrade.getID()=="armor_upgrade.oe_balanced_strapping" ? (previous< -2 ? -2:previous<0 ? previous:0):this.identity(upgrade,::OldExchangeRuntime.Catalogue.RefitUpgrades)[3];},
    function clear(){this.Context=null;},
    function enabled() {
        return "Const" in getroottable() && "DLC" in ::Const
            && (::Const.DLC.Unhold || ::Const.DLC.Wildmen || ::Const.DLC.Desert);
    },
    function number(v){return (typeof v=="integer" || typeof v=="float") && v==v && v>=-1000000 && v<=1000000;},
    function text(v,limit=100) {
        v=::OldExchangeRuntime.Native.plain(v);if(v.len()<=limit)return v;
        local end=limit-3;while(end>0 && (v[end]&192)==128)end--;
        return v.slice(0,end)+"...";
    },
    function identity(item,rows) {
        if(item==null || !("m" in item) || !("ClassNameHash" in item) || !("IO" in getroottable()))return null;
        local script=::IO.scriptFilenameByHash(item.ClassNameHash);
        foreach(row in rows)if(item.getID()==row[0] && script==row[1])return row;
        return null;
    },
    function fields(m) {
        // Native item m tables inherit values through delegates. `in`, len and
        // foreach see direct members only; preserve the complete native state.
        local chain=[],values={};
        for(local current=m;current!=null;current=current.getdelegate()) {
            if(chain.len()>=16)throw "Unsupported native item field inheritance";
            chain.insert(0,current);
        }
        foreach(level in chain)foreach(k,v in level)values[k] <- v;
        return values;
    },
    function snapshot(item) {
        local fields=this.fields(item.m),arrays={};foreach(k,v in fields)if(typeof v=="array")arrays[k] <- clone v;
        return {Item=item,ClassNameHash=item.ClassNameHash,Fields=fields,Arrays=arrays,Flags=item.m.Flags==null ? null:this.flags(item.m.Flags)};
    },
    function flags(flags) {
        local values={};foreach(k,v in this.fields(flags.m)){if(v.Key!=k)throw "Malformed native item flags";values[k] <- v.Value;}return values;
    },
    function tableEqual(a,b) {
        if(a.len()!=b.len())return false;
        foreach(k,v in a)if(!(k in b) || b[k]!=v)return false;return true;
    },
    function same(s,skip=null) {
        local m=this.fields(s.Item.m);if(s.Item.ClassNameHash!=s.ClassNameHash || m.len()!=s.Fields.len())return false;
        foreach(k,v in s.Fields)if((skip==null || skip.find(k)==null) && (!(k in m) || m[k]!=v))return false;
        foreach(k,values in s.Arrays) {
            if(typeof m[k]!="array" || m[k].len()!=values.len())return false;
            foreach(i,v in values)if(m[k][i]!=v)return false;
        }
        return s.Flags==null ? m.Flags==null:m.Flags!=null && this.tableEqual(s.Flags,this.flags(m.Flags));
    },
    function armorReason(item) {
        local O=::OldExchangeRuntime;
        if(this.identity(item,O.Catalogue.RefitArmors)==null)return "This armor type is not supported for refitting.";
        if(item.isConsumed() || item.isGarbage() || item.m.CurrentSlotType!=::Const.ItemSlot.None || item.m.Container!=null)
            return "Move the armor into the company stash first.";
        if(!this.number(item.m.Condition) || !this.number(item.m.ConditionMax) || item.m.ConditionMax<=0
            || item.m.Condition!=item.m.ConditionMax)return "Fully repair this armor before refitting.";
        if(!this.number(item.m.StaminaModifier))return "This armor's native values need review.";
        return "";
    },
    function upgradeReason(item) {
        local O=::OldExchangeRuntime,u=item.getUpgrade(),row=this.identity(u,O.Catalogue.RefitUpgrades);
        if(u==null)return "This armor has no attachment to transfer.";
        if(row==null)return "This attachment type is not supported for refitting.";
        if(u.isConsumed() || u.isGarbage() || u.m.Container!=null || u.m.CurrentSlotType!=::Const.ItemSlot.None
            || O.Native.unwrap(u.getArmor())!=item
            || u.m.ConditionModifier!=row[2] || u.m.StaminaModifier!=this.weight(u,u.m.PreviousStamina)
            || !this.number(u.m.PreviousCondition) || u.m.PreviousCondition<=0 || !this.number(u.m.PreviousStamina)
            || item.m.ConditionMax!=u.m.PreviousCondition+u.m.ConditionModifier
            || item.m.StaminaModifier!=u.m.PreviousStamina-u.m.StaminaModifier)
            return "This attachment's native ownership or values need review.";
        return "";
    },
    function view(c,port) {
        if(!this.enabled()){this.clear();return {Donors=[],Recipients=[],Reason="Native armor attachments are unavailable."};}
        local d=port.delivery(),context=this.Context;
        if(context==null || context.Epoch!=c.Epoch || context.Flags!=c.Flags || context.Visit!=c.State.Visit
            || context.Revision!=c.State.Revision || context.Delivery.Assets!=d.Assets || context.Delivery.Stash!=d.Stash) {
            context={Epoch=c.Epoch,Flags=c.Flags,Visit=c.State.Visit,Revision=c.State.Revision,Delivery=d,Entries=[]};this.Context=context;
        }
        local donors=[],recipients=[],entries=[];
        foreach(position,item in d.Stash.getItems()) {
            if(item==null || !("m" in item) || !::OldExchangeRuntime.Native.hasMethod(item,"getSlotType") || item.getSlotType()!=::Const.ItemSlot.Body)continue;
            local donor=null,recipient=null;
            try {
                if(!this.number(item.m.Condition) || !this.number(item.m.ConditionMax) || !this.number(item.m.StaminaModifier))
                    throw "Unusable native armor preview";
                local reason=this.armorReason(item),u=item.getUpgrade(),dr=reason=="" ? this.upgradeReason(item):reason;
                local rr=reason!="" ? reason:u!=null ? "The receiving armor already has an attachment.":"";
                local entry=null;
                foreach(old in context.Entries)if(old.Item==item && this.same(old.Snapshot)
                    && (old.UpgradeSnapshot==null ? u==null:u==old.UpgradeSnapshot.Item && this.same(old.UpgradeSnapshot))){entry=old;break;}
                if(entry==null) {
                    this.NextToken=::OldExchangeRuntime.Core.next(this.NextToken);
                    entry={Token=this.NextToken,Item=item,Snapshot=this.snapshot(item),UpgradeSnapshot=u==null ? null:this.snapshot(u)};
                }
                local row={Token=entry.Token,Name=this.text(item.getName()),Icon="ui/icons/armor_body.png",Overlay="",Position=position+1,
                    Armor=item.m.Condition,Maximum=item.m.ConditionMax,Fatigue=item.m.StaminaModifier,
                    BaseArmor=item.m.ConditionMax,BaseFatigue=item.m.StaminaModifier,Upgrade="",BonusArmor=0,BonusFatigue=0};
                if(this.identity(item,::OldExchangeRuntime.Catalogue.RefitArmors)!=null) {
                    row.Icon="ui/items/"+item.getIcon();row.Overlay=item.getIconOverlay()=="" ? "":"ui/items/"+item.getIconOverlay();
                }
                if(dr=="") {
                    row.Upgrade=this.text(u.getName());row.BaseArmor=u.m.PreviousCondition;row.BaseFatigue=u.m.PreviousStamina;
                    row.BonusArmor=u.m.ConditionModifier;row.BonusFatigue=u.m.StaminaModifier;
                    row.ClampedWeight <- u.getID()=="armor_upgrade.oe_balanced_strapping";
                }
                donor=clone row;donor.Available <- dr=="";donor.Reason <- dr;
                recipient=clone row;recipient.Available <- rr=="";recipient.Reason <- rr;
                entries.push(entry);
            }catch(e) {
                donor={Token=0,Name="Unsupported armor",Icon="ui/icons/armor_body.png",Overlay="",Position=position+1,
                    Available=false,Reason="This armor could not be safely inspected."};recipient=clone donor;
            }
            donors.push(donor);recipients.push(recipient);
        }
        context.Entries=entries;
        local hasDonor=false,hasRecipient=false;
        foreach(row in donors)if(row.Available)hasDonor=true;
        foreach(row in recipients)if(row.Available)hasRecipient=true;
        return {Donors=donors,Recipients=recipients,Reason=!hasDonor ? "No repaired stash armor has an attachment this broker can move.":
            !hasRecipient ? "No repaired stash armor can receive an attachment.":""};
    },
    function plan(c,port,r) {
        local context=this.Context;
        if(!this.enabled() || context==null || context.Epoch!=c.Epoch || context.Flags!=c.Flags || context.Visit!=c.State.Visit
            || context.Revision!=c.State.Revision || !("Donor" in r) || !("Recipient" in r)
            || typeof r.Donor!="integer" || typeof r.Recipient!="integer" || r.Donor==r.Recipient)throw "Choose a current pair of armors.";
        local donor=null,recipient=null;
        foreach(entry in context.Entries) {
            if(entry.Token==r.Donor)donor=entry;
            if(entry.Token==r.Recipient)recipient=entry;
        }
        if(donor==null || recipient==null || donor.Item==recipient.Item || !this.same(donor.Snapshot) || !this.same(recipient.Snapshot)
            || donor.UpgradeSnapshot==null || !this.same(donor.UpgradeSnapshot)
            || this.armorReason(donor.Item)!="" || this.armorReason(recipient.Item)!="" || this.upgradeReason(donor.Item)!=""
            || recipient.Item.getUpgrade()!=null)throw "The selected armor or attachment changed. Choose again.";
        local p={Owner=c,Port=port,Delivery=context.Delivery,Donor=donor.Snapshot,Recipient=recipient.Snapshot,
            Upgrade=donor.UpgradeSnapshot,Day=port.day()};
        if(!this.graph(p) || !this.current(p))throw "The selected inventory changed.";
        return p;
    },
    function current(p) {
        local S=::OldExchangeRuntime.Store;
        if(!::OldExchangeRuntime.Ready || !S.current(p.Owner) || !p.Port.sameDelivery(p.Delivery))return false;
        local raw=p.Owner.Flags.get(S.Key),day=p.Port.day(),sameDelivery=p.Port.sameDelivery(p.Delivery);
        return ::OldExchangeRuntime.Ready && sameDelivery && raw==p.Owner.Raw && day==p.Day && S.current(p.Owner);
    },
    function graph(p) {
        if(!this.current(p))return false;
        local a=p.Donor.Item,b=p.Recipient.Item,u=p.Upgrade.Item,ac=0,bc=0,uc=0;
        foreach(item in p.Delivery.Stash.getItems()) {
            if(item==u)return false; // The attached component must never also exist as a loose stash item.
            if(item==a)ac++;if(item==b)bc++;
            if(item!=null && "m" in item) {
                local fields=this.fields(item.m);
                if("Upgrade" in fields && fields.Upgrade==u) {
                    if(item!=a && item!=b)return false;uc++;
                }
            }
        }
        local owner=::OldExchangeRuntime.Native.unwrap(u.getArmor());
        return ac==1 && bc==1 && uc<=1 && (owner==a || owner==b)
            && (a.getUpgrade()==null || a.getUpgrade()==u) && (b.getUpgrade()==null || b.getUpgrade()==u)
            && a.m.Container==null && b.m.Container==null && a.m.CurrentSlotType==::Const.ItemSlot.None && b.m.CurrentSlotType==::Const.ItemSlot.None;
    },
    function unchanged(p) {
        return this.same(p.Donor,this.ArmorChanges) && this.same(p.Recipient,this.ArmorChanges) && this.same(p.Upgrade,this.UpgradeChanges)
            && (p.Upgrade.Item.getID()=="armor_upgrade.oe_balanced_strapping" || p.Upgrade.Item.m.StaminaModifier==p.Upgrade.Fields.StaminaModifier);
    },
    function apply(p) {
        if(!this.enabled() || !this.graph(p) || !this.same(p.Donor) || !this.same(p.Recipient) || !this.same(p.Upgrade))throw "Refitting preflight changed";
        local a=p.Donor.Item,b=p.Recipient.Item,u=p.Upgrade.Item,old=p.Upgrade.Fields;
        a.setUpgrade(null);
        if(!this.enabled() || !this.graph(p) || !this.unchanged(p) || a.getUpgrade()!=null || b.getUpgrade()!=null
            || a.m.Condition!=old.PreviousCondition || a.m.ConditionMax!=old.PreviousCondition || a.m.StaminaModifier!=old.PreviousStamina
            || u.m.PreviousCondition!=0 || u.m.PreviousStamina!=0)throw "Native removal was not verified";
        b.setUpgrade(u);
    },
    function complete(p) {
        if(!this.enabled() || !this.graph(p) || !this.unchanged(p))return false;
        local a=p.Donor.Item,b=p.Recipient.Item,u=p.Upgrade.Item,old=p.Upgrade.Fields,target=p.Recipient.Fields;
        return a.getUpgrade()==null && b.getUpgrade()==u && ::OldExchangeRuntime.Native.unwrap(u.getArmor())==b
            && a.m.Condition==old.PreviousCondition && a.m.ConditionMax==old.PreviousCondition && a.m.StaminaModifier==old.PreviousStamina
            && b.m.Condition==target.Condition+old.ConditionModifier && b.m.ConditionMax==target.ConditionMax+old.ConditionModifier
            && u.m.StaminaModifier==this.weight(u,target.StaminaModifier)
            && b.m.StaminaModifier==target.StaminaModifier-u.m.StaminaModifier
            && u.m.PreviousCondition==target.ConditionMax && u.m.PreviousStamina==target.StaminaModifier;
    },
    function restore(p) {
        if(!this.graph(p) || !this.unchanged(p))return false;
        // Partial native callbacks can erase base bookkeeping. Restore only this operation's fields,
        // after exact ownership and all unrelated fields have been checked; never replace whole items.
        foreach(s in [p.Donor,p.Recipient])foreach(k in this.ArmorChanges)s.Item.m[k]=s.Fields[k];
        foreach(k in this.UpgradeChanges)p.Upgrade.Item.m[k]=p.Upgrade.Fields[k];
        try {
            p.Donor.Item.updateAppearance();
            if(!this.graph(p) || !this.unchanged(p))return false;
            p.Recipient.Item.updateAppearance();
        }catch(e){return false;}
        return this.graph(p) && this.same(p.Donor) && this.same(p.Recipient) && this.same(p.Upgrade);
    }
};
