this.oe_broker_event <- this.inherit("scripts/events/event", {
    m={OEEpoch=-1,OEFailed=false},
    function create() {
        this.m.ID="event.oe_broker";this.m.Title="The Old Exchange";
        this.m.Cooldown=18.0*this.World.getTime().SecondsPerDay;
        this.m.Screens.push({ID="A",Image="",List=[],Characters=[],
            Text="An Old Exchange contact has arranged a meeting at the roadside inn.",
            Options=[{Text="Show your goods.",function getResult(e){::OldExchangeRuntime.Events.choose(e,false,true);return 0;}},
                {Text="Later.",function getResult(e){return 0;}}],
            function start(e) {
                try {
                if(!::OldExchangeRuntime.Ready || e.m.OEEpoch!=::OldExchangeRuntime.Epoch)throw "Broker campaign changed";
                local s=::OldExchangeRuntime.Store.capture().State,b=::OldExchangeRuntime.Catalogue.broker(s);
                this.Text="[img]"+b.Event+"[/img]"+(s.Broker==0
                    ? "The Factor puts an empty cup over the spreading ale before moving his ledger. He matches your Tally to a cut, then notices you watching the cup.\n\n%SPEECH_ON%The table was already wet. My page wasn't. Goods, or a job if you want one. One assignment this meeting. Look before agreeing.%SPEECH_OFF%"
                    : "The Wayfinder moves a damp report off your seat and dries its corner on her sleeve. She asks which road you used, listens to the answer and turns one of her papers over.\n\n%SPEECH_ON%Goods, reports, or one job this meeting. Tell me you can finish the journey before telling me how fast.%SPEECH_OFF%")
                    +"\n\n"+b.Name+" stays near "+s.AnchorName+" for five days. Meet here to trade. Your ledger travels with you."
;
                }catch(error) {
                    ::OldExchangeRuntime.Native.disable(error);
                    this.Text="The meeting is no longer available. You can continue your journey.";
                    this.Options=[{Text="Continue.",function getResult(e){return 0;}}];
                }
            }
        });
        this.m.Screens.push({ID="Changed",Image="",List=[],Characters=[],Text="The meeting is no longer available. You can continue your journey.",
            Options=[{Text="Continue.",function getResult(e){return 0;}}],function start(e){}});
    },
    function onUpdateScore(){this.m.Score=::OldExchangeRuntime.Events.eligible(false) ? 6:0;},
    function onPrepare(){::OldExchangeRuntime.Events.prepareSafe(this,false);},
    function onDetermineStartScreen(){return this.m.OEFailed ? "Changed":"A";},
    function onClear(){this.m.OEEpoch=-1;this.m.OEFailed=false;}
});
