// Exact installed native/MSU methods; detached class/actor/container seams.
// No engine, hit roll, AP, save, native victory or paid-action claim.
local root=vargv[0],reference=vargv[1],checks=0;
function check(v,m){if(!v)throw "BLACKWOOD MSU01013: "+m;checks++;}
function readSource(path){local f=file(path,"rb"),b=f.readblob(f.len()),s="";f.close();for(local i=0;i<b.len();i++)s+=format("%c",b[i]);return s;}
function sourceFunction(text,marker,original=null){
    local start=text.find(marker);if(start==null)throw "Missing source method: "+marker;
    local f=text.find("function",start),args=text.find("(",f),brace=text.find("{",args),depth=0,quote=null,escape=false,comment=null,end=null;
    for(local i=brace;i<text.len();i++){
        local c=text[i],n=i+1<text.len() ? text[i+1]:0;
        if(comment=="line"){if(c==10)comment=null;continue;}
        if(comment=="block"){
            if(c==42 && n==47){comment=null;i++;}
            continue;
        }
        if(quote!=null){
            if(escape)escape=false;
            else if(c==92)escape=true;
            else if(c==quote)quote=null;
            continue;
        }
        if(c==34 || c==39){quote=c;continue;}
        if(c==47 && n==47){comment="line";i++;continue;}
        if(c==47 && n==42){comment="block";i++;continue;}
        if(c==123)depth++;else if(c==125){depth--;if(depth==0){end=i+1;break;}}
    }
    if(end==null)throw "Unterminated source function: "+marker;
    local declaration="function"+text.slice(args,end);
    return original==null ? compilestring("return "+declaration+";")():compilestring("return function(__original){return "+declaration+";};")()(original);
}
::Const <- {ProjectileType={None=0,Arrow=1},SkillType={None=0,Active=1,StatusEffect=2},SkillOrder={Any=0,OffensiveTargeted=1},Injury={PiercingBody=[],PiercingHead=[]},Combat={WeaponSpecFatigueMult=0.75}};
::MSU <- {isIn=function(k,m,deep){try{local value=m[k];return true;}catch(e){return false;}},isNull=function(v){return v==null;}};
dofile(reference+"/framework/msu/utils/skills.nut");
function inherit(path,body){return body;}
dofile(reference+"/vanilla/scripts/skills/skill.nut");
dofile(reference+"/vanilla/scripts/skills/actives/aimed_shot.nut");
dofile(reference+"/vanilla/scripts/skills/actives/quick_shot.nut");
dofile(root+"/mod/scripts/items/weapons/oe_blackwood_bow.nut");
local nativeItem=readSource(reference+"/vanilla/scripts/items/item.nut"),nativeWeapon=readSource(reference+"/vanilla/scripts/items/weapons/weapon.nut");
local msuSkill=readSource(reference+"/framework/msu/hooks/skills/skill.nut"),msuContainer=readSource(reference+"/framework/msu/hooks/skills/skill_container.nut"),msuWeapon=readSource(reference+"/framework/msu/hooks/items/weapons/weapon.nut");
local saveBase=sourceFunction(msuSkill,"q.saveBaseValues <-"),resetField=sourceFunction(msuSkill,"q.resetField <-"),setBase=sourceFunction(msuSkill,"q.setBaseValue <-"),softReset=sourceFunction(msuSkill,"q.softReset <-");
local setContainer=sourceFunction(msuSkill,"q.setContainer =",::skill.setContainer);
local itemAdd=sourceFunction(nativeItem,"function addSkill("),weaponAdd=sourceFunction(nativeWeapon,"function addSkill(");
weaponAdd=sourceFunction(msuWeapon,"q.addSkill =",weaponAdd);
local build=sourceFunction(msuContainer,"q.buildProperties <-"),buildUse=sourceFunction(msuContainer,"q.buildPropertiesForUse =");
local getAccuracy=sourceFunction(nativeWeapon,"function getAdditionalAccuracy("),getRange=sourceFunction(nativeWeapon,"function getRangeMax(");
local mn=function(a,b){return a<b ? a:b;},mx=function(a,b){return a>b ? a:b;};
::Math <- {max=mx,min=mn,minf=mn,ceil=ceil,round=function(v){return floor(v+0.5);}};
local makeSkill=function(kind){
    local proto=kind=="aimed" ? ::aimed_shot : ::quick_shot,parent={ClassName="skill",m=clone ::skill.m};parent.m.IsBaseValuesSaved <- false;parent.m.AIBehaviorID <- null;
    local a={ClassName=kind=="aimed" ? "aimed_shot":"quick_shot",SuperName="skill",skill=parent,m=clone proto.m,Const=::Const,Math=::Math,WeakTableRef=function(v){return v;}};a.m.setdelegate(parent.m);
    foreach(k,v in ::skill)if(k!="m")a[k] <- v;foreach(k,v in proto)if(k!="m")a[k] <- v;
    a.saveBaseValues <- saveBase;a.resetField <- resetField;a.setBaseValue <- setBase;a.softReset <- softReset;a.setContainer=setContainer;a.create();return a;
};
local properties={RangedSkill=110,HitChanceAdditionalWithEachTile=0,DamageRegularMult=1.0,IsSharpshooter=false,IsSpecializedInBows=false,IsProficientWithHeavyWeapons=false,FatigueOnSkillUse=0,SkillCostAdjustments=[],FatigueEffectMult=1.0,getClone=function(){return clone this;}};
local makeBow=function(custom=true,itemAccuracy=0,addOverride=null){
    local props=clone properties,container={m={Skills=[],Actor=null,IsUpdating=false},buildProperties=build,buildPropertiesForUse=buildUse};
    local actor={getCurrentProperties=function(){return props;},getSkills=function(){return container;},isPlacedOnMap=function(){return false;}};container.m.Actor=actor;
    container.getActor <- function(){return this.m.Actor;};container.add <- function(s,order){this.m.Skills.push(s);s.setContainer(this);};
    container.update <- function(){foreach(s in this.m.Skills)s.softReset();foreach(s in this.m.Skills)s.onAfterUpdate(props);};
    local inventory={getActor=function(){return actor;}},w={m={AdditionalAccuracy=itemAccuracy,RangeMax=7,FatigueOnSkillUse=0,SkillPtrs=[]},Math=::Math,Const=::Const,getContainer=function(){return inventory;},getAdditionalAccuracy=getAccuracy,getRangeMax=getRange};
    w.item <- {addSkill=itemAdd.bindenv(w)};w.weapon <- {addSkill=weaponAdd.bindenv(w)};
    local aimed=makeSkill("aimed"),quick=makeSkill("quick"),add=addOverride!=null ? addOverride:custom ? ::oe_blackwood_bow.addSkill:weaponAdd;
    add.call(w,aimed);add.call(w,quick);return {Bow=w,Aimed=aimed,Quick=quick,Container=container,Properties=props};
};
// The exact old program loses only the advertised +5 at MSU's real reset.
local oldText=readSource(root+"/mod/scripts/items/weapons/oe_blackwood_bow.nut"),seed="skill.m.AdditionalAccuracy <- skill.m.AdditionalAccuracy+5;",pos=oldText.find(seed);check(pos!=null,"Generated production owns base accuracy before MSU registration");
local oldAdd=sourceFunction(oldText.slice(0,pos)+oldText.slice(pos+seed.len()),"function addSkill(");
local old=makeBow(true,0,oldAdd);check(old.Aimed.m.AdditionalAccuracy==5 && old.Aimed.b.AdditionalAccuracy==0,"Old displayed bonus differs from MSU saved base");
local oldUse=old.Container.buildPropertiesForUse(old.Aimed,null);check(oldUse.RangedSkill==120 && old.Aimed.getFatigueCost()==22,"Old exact MSU/native consumer reproduces paid +10 with costly22 base");
foreach(itemAccuracy in [0,2]){
    local fixed=makeBow(true,itemAccuracy),ordinary=makeBow(false,itemAccuracy);
    check(fixed.Aimed.b.AdditionalAccuracy==itemAccuracy+5 && fixed.Quick.b.AdditionalAccuracy==itemAccuracy,"MSU weapon wrapper adds item accuracy exactly once and custom only to Aimed");
    check(ordinary.Aimed.b.AdditionalAccuracy==itemAccuracy && ordinary.Quick.b.AdditionalAccuracy==itemAccuracy,"Ordinary sibling saved accuracy unchanged");
    check(fixed.Aimed.b.FatigueCost==22 && ordinary.Aimed.b.FatigueCost==20 && fixed.Quick.b.FatigueCost==15,"Native/MSU registration captures custom Fatigue without sibling mutation");
    foreach(mastery in [false,true]){
        fixed.Properties.IsSpecializedInBows=mastery;ordinary.Properties.IsSpecializedInBows=mastery;
        for(local n=0;n<5;n++){
            fixed.Container.update();ordinary.Container.update();
            local aimed=fixed.Container.buildPropertiesForUse(fixed.Aimed,null),quick=fixed.Container.buildPropertiesForUse(fixed.Quick,null),regular=ordinary.Container.buildPropertiesForUse(ordinary.Aimed,null);
            check(aimed.RangedSkill==125+itemAccuracy && quick.RangedSkill==110+itemAccuracy && regular.RangedSkill==120+itemAccuracy,"Exact native paid-property consumers stay distinct after MSU reset/repeated updates");
            check(aimed.HitChanceAdditionalWithEachTile== -2 && quick.HitChanceAdditionalWithEachTile== -4,"Native aimed/quick distance modifiers unchanged");
            check(fixed.Aimed.m.AdditionalAccuracy==itemAccuracy+5 && fixed.Aimed.b.AdditionalAccuracy==itemAccuracy+5,"Own accuracy current/base stable, no accumulation");
            check(fixed.Aimed.getFatigueCost()==(mastery ? 17:22) && ordinary.Aimed.getFatigueCost()==(mastery ? 15:20) && fixed.Quick.getFatigueCost()==(mastery ? 12:15),"Native mastery cost rounding unaffected");
            check(fixed.Aimed.m.MaxRange==(mastery ? 8:7) && fixed.Quick.m.MaxRange==(mastery ? 7:6),"Native bow range/mastery updates unaffected");
        }
    }
    local other=makeBow(false,itemAccuracy);check(other.Aimed.b.FatigueCost==20 && other.Aimed.b.AdditionalAccuracy==itemAccuracy,"Fresh ordinary sibling after custom instances is untouched");
}
// Re-equipping reconstructs a fresh skill and repeats the actual MSU capture.
local fresh=makeBow();check(fresh.Aimed.b.AdditionalAccuracy==5 && fresh.Aimed.b.FatigueCost==22 && fresh.Container.buildPropertiesForUse(fresh.Aimed,null).RangedSkill==125,"Fresh equipment reconstruction retains functional profile");
print("BLACKWOOD MSU01013 PASS "+checks+" checks\n");
