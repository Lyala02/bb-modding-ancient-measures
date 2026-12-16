::OldExchangeRuntime.UI <- {
    Screen=null,World=null,Session=null,NextAt=0.0,
    function create(world) {
        this.destroy();this.World=world;
        this.Screen=::new("scripts/ui/screens/oe_exchange_screen");this.Screen.connect();
    },
    function reset() {
        this.close();
        ::OldExchangeRuntime.Refit.clear();
        ::OldExchangeRuntime.PendingOpen=false;
        ::OldExchangeRuntime.Native.TownContext=null;::OldExchangeRuntime.Native.TownProof=null;
        if(this.Screen!=null && this.Screen.isConnected())try{this.Screen.m.JSHandle.asyncCall("reset",null);}catch(e){::OldExchangeRuntime.warn(e);}
        this.NextAt=0.0;
    },
    function destroy() {
        this.reset();if(this.Screen!=null)try{this.Screen.destroy();}catch(e){::OldExchangeRuntime.warn(e);}
        this.Screen=null;this.World=null;
    },
    function open() {
        local O=::OldExchangeRuntime;
        if(O.ScreenOpen || this.Screen==null || !this.Screen.isConnected() || !O.Native.idle())return false;
        local data=O.Service.view();if(!data.Available || !data.Visible)return false;
        local owner={World=this.World,Stack=this.World.m.MenuStack,PreviousPause=this.World.m.IsGamePaused,Entry=null};
        this.Session=owner;this.World.setPause(true);O.ScreenOpen=true;
        if(!owner.Stack.push(function(){::OldExchangeRuntime.UI.finishClose(owner);})) {
            this.finishClose(owner);return false;
        }
        owner.Entry=owner.Stack.m.Stack.top();
        try{this.Screen.m.JSHandle.asyncCall("show",data);}
        catch(e){this.close();O.warn(e);return false;}
        return true;
    },
    function close() {
        ::OldExchangeRuntime.Refit.clear();
        local owner=this.Session;if(owner==null)return;
        local entries=owner.Stack.m.Stack,index=entries==null ? null:entries.find(owner.Entry);
        if(index!=null) {
            if(index==entries.len()-1){owner.Stack.pop(true);return;}
            // Remove only our own backstep when another modal is above it.
            entries.remove(index);
        }
        this.finishClose(owner);
    },
    function isTop() {
        local owner=this.Session;if(owner==null || owner.World!=::OldExchangeRuntime.State)return false;
        local entries=owner.Stack.m.Stack;
        return entries!=null && entries.len()>0 && entries.top()==owner.Entry;
    },
    function finishClose(owner) {
        local O=::OldExchangeRuntime;if(this.Session!=owner)return;
        O.Refit.clear();
        local world=owner.World;this.Session=null;O.ScreenOpen=false;
        // Break the entry -> callback -> owner cycle and release the old world.
        owner.Entry=null;owner.Stack=null;owner.World=null;world.setPause(owner.PreviousPause);
        if(this.Screen!=null && this.Screen.isConnected())try{this.Screen.m.JSHandle.asyncCall("hide",null);}catch(e){O.warn(e);}
    },
    function update(force=false,message=null) {
        if(this.Screen==null || !this.Screen.isConnected())return;
        local now=::Time.getRealTimeF();if(!force && now<this.NextAt)return;this.NextAt=now+0.5;
        local O=::OldExchangeRuntime,data=O.Service.view();
        if(O.ScreenOpen && (!data.Available || !data.Visible || !this.isTop()))this.close();
        data.Launcher <- data.Available && data.Visible && (O.Native.idle() || O.ScreenOpen);
        if(message!=null)data.Message <- message;
        this.Screen.m.JSHandle.asyncCall("refresh",data);
    }
};
