// Registration/closure preflight only; engine behavior is tested by the live batch.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/api_examples_05.nut");
::OldExchangeRuntime.Stock.Frozen=false;
::AgentBridge <- {Actions={},function register(id,fn,scope="world"){
    if(id in this.Actions || typeof fn!="function" || ["world","owned","any"].find(scope)==null)throw "Invalid native fixture registration";
    this.Actions[id] <- {Fn=fn,Scope=scope};
}};
dofile(ROOT+"/tests/agent_bridge/catalogue_05.nut");
if(::AgentBridge.Actions.len()<15 || !::OldExchangeRuntime.Stock.Definitions.rawin("mod_exchange_order_example:free_native"))throw "Missing native batch capabilities";
local pressure=::OE050Audit.pressureState(::OldExchangeRuntime.Store.capture().State),raw=::OldExchangeRuntime.Store.encode(pressure);
if(raw.len()<=32768 || raw.len()>49152 || ::OldExchangeRuntime.Store.encode(::OldExchangeRuntime.Store.decode(raw))!=raw)throw "Invalid native pressure fixture";
print("NATIVE PREFLIGHT05 PASS 3 checks; standalone plugin registration, public provider and "+raw.len()+"-byte UTF-8 pressure fixture, no engine execution\n");
