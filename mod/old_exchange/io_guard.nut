// Installed after MSU in VeryLate. Refusal must precede MSU's I/O markers:
// an exception inside its wrapper skips the tail that clears those markers.
::OldExchangeRuntime.MH.hook("scripts/states/world_state",function(q) {
    // Native I/O can swallow later onSerialize exceptions after replacing the
    // file. A busy transaction must never reach native save/load entry.
    q.saveCampaign=@(__original) function(file,label=null) {
        if(::OldExchangeRuntime.Busy>0)throw "Cannot save during an Exchange transaction";
        return __original(file,label);
    };
    q.loadCampaign=@(__original) function(file) {
        if(::OldExchangeRuntime.Busy>0)throw "Cannot load during an Exchange transaction";
        return __original(file);
    };
});
