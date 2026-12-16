// Native descriptor adapter. The named fields mirror inspected native serializers.
local N=::OldExchangeRuntime.Native;
N.stockRenown <- function(){return ::World.Assets.getBusinessReputation();};
N.stockDLC <- function(){return {Unhold=::Const.DLC.Unhold,Wildmen=::Const.DLC.Wildmen,Desert=::Const.DLC.Desert,Lindwurm=::Const.DLC.Lindwurm};};
N.stockCreate <- function(script) {
    local item=::new(script);
    if(item.m.Name=="" && this.hasMethod(item,"createRandomName"))item.setName(item.createRandomName());
    return item;
};
N.stockText <- function(text,limit){return ::OldExchangeRuntime.Refit.text(text,limit);};
N.stockDetails <- function(item) {
    local details="";
    foreach(row in item.getTooltip())if("text" in row && typeof row.text=="string" && (!("id" in row) || [1,2,65,66].find(row.id)==null)) {
        local line=this.plain(row.text);if(details.len()+line.len()+1<=380)details+=line+"\n";
    }
    if(this.hasMethod(item,"getAmmoID") && ["ammo.bolts","ammo.arrows"].find(item.getAmmoID())!=null)
        details="Requires a separate quiver of "+(item.getAmmoID()=="ammo.bolts" ? "bolts":"arrows")+"; none is included.\n"+details;
    return details;
};
N.stockRoll <- function(item,adapter) {
    local fields=::OldExchangeRuntime.Refit.fields(item.m),out={};
    foreach(k in ["Name","ConditionMax","StaminaModifier","RegularDamage","RegularDamageMax","ArmorDamageMult","ChanceToHitHead",
        "ShieldDamage","AdditionalAccuracy","DirectDamageAdd","DirectDamageMult","FatigueOnSkillUse","AmmoMax","MeleeDefense","RangedDefense"])
        if(k in fields) {
            local v=fields[k];
            if(k!="Name") {
                if(typeof v!="integer" && typeof v!="float")throw "Non-numeric native roll field";
                if(["ConditionMax","ArmorDamageMult","DirectDamageAdd","DirectDamageMult"].find(k)!=null)v=v.tofloat();
                else {if(v!=v.tointeger())throw "Non-integral native roll field";v=v.tointeger();}
            }
            out[k] <- v;
        }
    return out;
};
N.stockRestore <- function(item,spec,adapter) {
    if(adapter=="named") {
        if(this.namedCategory(item)=="")throw "Named adapter rejected this native class";
        local expected=this.stockRoll(item,adapter);
        if(expected.len()!=spec.Roll.len())throw "Named descriptor layout mismatch";
        foreach(k,v in spec.Roll){if(!(k in expected) || typeof expected[k]!=typeof v)throw "Named descriptor field mismatch";item.m[k]=v;}
        item.m.Condition=item.m.ConditionMax;
        if(this.hasMember(item.m,"Ammo"))item.m.Ammo=item.m.AmmoMax;
    }
    item.setVariant(spec.Variant);
    if(!this.stockMatches(item,spec,adapter))throw "Reconstructed item differs from the saved quote";
};
N.stockMatches <- function(item,spec,adapter) {
    return item!=null && item.getID()==spec.ID && !item.isConsumed() && item.getVariant()==spec.Variant
        && ::OldExchangeRuntime.Codec.pack(this.stockRoll(item,adapter))==::OldExchangeRuntime.Codec.pack(spec.Roll)
        && (!this.hasMethod(item,"getConditionMax") || item.getCondition()==item.getConditionMax());
};
