::OldExchangeRuntime <- {
    ID="mod_old_exchange",Version="0.12.1",MH=null,Mod=null,
    Epoch=0,Ready=false,State=null,Busy=0,ScreenOpen=false,PendingOpen=false,LastWarning="",
    function warn(message) {
        message=message.tostring();if(message!=this.LastWarning){::logWarning("[OldExchange] "+message);this.LastWarning=message;}
    }
};
local O=::OldExchangeRuntime;
O.MH=::Hooks.register(O.ID,O.Version,"Old Exchange");
O.MH.require("mod_modern_hooks >= 0.6.0","mod_msu >= 1.9.0");
O.MH.queue(">mod_msu",function() {
    local O=::OldExchangeRuntime;
    O.Mod=::MSU.Class.Mod(O.ID,O.Version,"Old Exchange");
    foreach(file in ["core","codec","catalogue","store","refit","service","native","field_report","bonded","stock","stock_market","stock_native","patterns","stock_builtin","ui","events","hooks"])::include("old_exchange/"+file);
    ::Hooks.registerJS("ui/mods/old_exchange/old_exchange.js");
    ::Hooks.registerCSS("ui/mods/old_exchange/old_exchange.css");
    ::OldExchange <- {
        APIVersion=1,
        isReady=function(){return ::OldExchangeRuntime.Ready;},
        getBalance=function(){return this.isReady() ? ::OldExchangeRuntime.Store.capture().State.Balance:null;},
        canSpend=function(n){
            if(!::OldExchangeRuntime.Core.integer(n,1) || !this.isReady())return false;
            local s=::OldExchangeRuntime.Store.capture().State;return !::OldExchangeRuntime.Core.isBlocked(s) && s.Balance>=n;
        },
        isUnlocked=function(){return this.isReady() && ::OldExchangeRuntime.Store.capture().State.Unlocked;}
    };
    ::OldExchange.Stock <- {APIVersion=1};
    foreach(method in ["registerProvider","registerOffer","getCapabilities","listDefinitions","publishOrder","getOrderStatus","getAccessState"])
        ::OldExchange.Stock[method] <- O.Stock[method].bindenv(O.Stock);
    ::logInfo("[OldExchange] Loaded "+O.Version+"; new campaigns only; see the source-bound native audit for tested scope.");
});
O.MH.queue(">mod_msu",function(){
    ::include("old_exchange/io_guard");
},::Hooks.QueueBucket.VeryLate);
