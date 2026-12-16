this.oe_exchange_screen <- this.inherit("scripts/mods/msu/ui_screen", {
    m={ID="OldExchangeScreen"},
    function create(){this.m.ID="OldExchangeScreen";},
    function onOpenPressed(){
        if(::OldExchangeRuntime.UI.Screen!=this)return;
        try{::OldExchangeRuntime.UI.open();}catch(e){::OldExchangeRuntime.warn(e);}
    },
    function onClosePressed(){if(::OldExchangeRuntime.UI.Screen==this)::OldExchangeRuntime.UI.close();},
    function respond(operation,data) {
        local O=::OldExchangeRuntime;
        if(!O.ScreenOpen || O.UI.Screen!=this)return;
        try{local r=operation.call(O.Service,data);O.UI.update(true,r.Message);}
        catch(e){O.warn(e);O.UI.update(true,"The request was interrupted. Review the current offer before continuing.");}
    },
    function onPurchase(data){this.respond(::OldExchangeRuntime.Service.purchase,data);},
    function onAcceptJob(data){this.respond(::OldExchangeRuntime.Service.acceptJob,data);},
    function onAbandonJob(data){this.respond(::OldExchangeRuntime.Service.abandon,data);},
    function onAcknowledgeThread(data){this.respond(::OldExchangeRuntime.Service.acknowledge,data);},
    function onScreenDisconnected(){if(::OldExchangeRuntime.UI.Screen==this)::OldExchangeRuntime.UI.close();}
});
