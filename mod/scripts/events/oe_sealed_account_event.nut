this.oe_sealed_account_event <- this.inherit("scripts/events/event", {
    m={OEEpoch=-1,OEFailed=false},
    function create() {
        this.m.ID="event.oe_sealed_account";this.m.Title="The Sealed Account";
        this.m.Cooldown=7.0*this.World.getTime().SecondsPerDay;
        this.m.Screens.push({ID="A",Image="",List=[],Characters=[],
            Text="[img]gfx/ui/events/oe_broker.png[/img]The cart has gone over where the road narrows. Its driver is crawling after a broken box while two of your men inspect what might be worth carrying. He catches one by the boot.\n\n%SPEECH_ON%The book. You can leave the bloody box.%SPEECH_OFF%His trouser leg is wet above the knee. When a brother turns him over, he tries to roll back towards the scattered papers. The box held accounts and little split sticks, most now disappearing beneath the cart.\n\nHe says the book names men waiting for payment. Without it he will arrive at the watch with a ruined cart and a story about whose money he used to carry. Your brother points out that he will arrive with a wounded leg as well.\n\n%SPEECH_ON%They can see the leg.%SPEECH_OFF%He wants your men to guard him while he gathers the accounts and gets to the town watch. He offers three wooden Tallies for it. One of your brothers asks whether he is paying you in kindling. The driver drags a dry stick from beneath his coat and shows the paired cuts.\n\n%SPEECH_ON%Keep me breathing until the gate. Then you can argue with a man who honours them.%SPEECH_OFF%",
            Options=[{Text="Guard the ledger.",function getResult(e){return ::OldExchangeRuntime.Events.choose(e,true,true) ? "Paid":"Changed";}},
                {Text="Keep walking.",function getResult(e){::OldExchangeRuntime.Events.choose(e,true,false);return 0;}}],
            function start(e){}
        });
        this.m.Screens.push({ID="Paid",Image="",List=[],Characters=[],
            Text="[img]gfx/ui/events/oe_broker.png[/img]The last sheet is trapped beneath a wheel. Your men lift while the driver pulls, then spends the road to the watch smoothing the damaged corner against his coat. He refuses help carrying the book. He accepts help staying upright.\n\nAt the gate he puts three split wooden Tallies into your hand. Each has matching cuts down the edge.\n\n%SPEECH_ON%Against the Old Exchange. Ask their contacts at the roadside inns. Keep those dry.%SPEECH_OFF%A watchman begins asking what happened to the cart. The driver tells him about the accounts first. Your brother, who called the sticks kindling, has come over to look at them again. He asks whether the Exchange pays in anything useful. The driver points to the book and tells him that is the argument he has spent all morning trying to avoid.",
            Options=[{Text="Keep them dry.",function getResult(e){return 0;}}],
            function start(e){this.List.push({id=10,icon="ui/icons/oe_tally.png",text="You receive 3 Tallies"});}
        });
        this.m.Screens.push({ID="Changed",Image="",List=[],Characters=[],Text="The meeting is no longer available to this company.",
            Options=[{Text="Continue.",function getResult(e){return 0;}}],function start(e){}});
    },
    function onUpdateScore(){this.m.Score=::OldExchangeRuntime.Events.eligible(true) ? 6:0;},
    function onPrepare(){::OldExchangeRuntime.Events.prepareSafe(this,true);},
    function onDetermineStartScreen(){return this.m.OEFailed ? "Changed":"A";},
    function onClear(){this.m.OEEpoch=-1;this.m.OEFailed=false;}
});
