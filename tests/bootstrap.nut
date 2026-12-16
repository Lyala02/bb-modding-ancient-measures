::ROOT <- vargv[0];::REFERENCE <- vargv[1];
::Checks <- 0;::Loaded <- [];::Registered <- [];
function check(v,name){if(!v)throw "BOOTSTRAP FAIL: "+name;::Checks++;}
function logInfo(text){}
function include(path){::Loaded.push(path);dofile(ROOT+"/mod/"+path+".nut");}
::Hooks <- {
    QueueBucket={VeryLate="very-late"},
    register=function(id,version,name){
        check(id=="mod_old_exchange" && version==::OldExchangeRuntime.Version,"stable mod identity");
        return {
            require=function(...){check(vargv.len()==2 && vargv[0]=="mod_modern_hooks >= 0.6.0" && vargv[1]=="mod_msu >= 1.9.0","frameworks-only dependencies");},
            queue=function(order,callback,...){
                check(order==">mod_msu","explicit MSU ordering");
                if(vargv.len()>0)check(vargv.len()==1 && vargv[0]==::Hooks.QueueBucket.VeryLate,"I/O guards outside MSU markers");
                callback();
            },
            hook=function(path,callback){::Registered.push(path);}
        };
    },
    registerJS=function(path){check(path=="ui/mods/old_exchange/old_exchange.js","owned JS registration");},
    registerCSS=function(path){check(path=="ui/mods/old_exchange/old_exchange.css","owned CSS registration");}
};
::MSU <- {Class={Mod=function(id,version,name){return {};}}};
dofile(ROOT+"/mod/scripts/!mods_preload/mod_old_exchange.nut");
local O=::OldExchangeRuntime,A=::OldExchange;
check(::Loaded.len()==18 && ::Registered.len()==5,"complete module and hook registration");
check(A.APIVersion==1 && !A.isReady() && A.getBalance()==null && !A.canSpend(1) && !A.isUnlocked(),"read facade safe outside supported campaign");
dofile(REFERENCE+"/vanilla/scripts/tools/tag_collection.nut");
local flags=clone ::tag_collection;flags.m={};::World <- {Flags=flags};
O.Store.initialize("seed","c3-7");local c=O.Store.capture();O.Core.intro(c.State,10,true);O.Store.save(c,c.State);
check(A.isReady() && A.getBalance()==3 && A.canSpend(3) && !A.canSpend(4),"wallet read facade");
foreach(n in [0,-1,true,1.0,"1",null])check(!A.canSpend(n),"invalid external amount rejected");
c=O.Store.capture();O.Core.open(c.State,13,7,"Feld",0);O.Store.save(c,c.State);
check(A.isUnlocked(),"access read facade");
c=O.Store.capture();c.State.O0_Status="pending";O.Store.save(c,c.State);
check(!A.canSpend(1) && A.getBalance()==3,"pending effect blocks affordability facade without resetting wallet");
print("BOOTSTRAP PASS "+::Checks+" checks; framework registration fakes, production preload and read API\n");
