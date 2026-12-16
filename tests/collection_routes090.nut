// Production selection/acceptance over the measured 22-town native map's complete
// <=18-hex pair list (26 October 2026), then production route traversal.
// Native distances/path admission below are explicitly recorded engine readbacks;
// the interpreter does not generate a map or certify native pathfinding.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];dofile(ROOT+"/tests/fixture.nut");::Fixture.reset();
::Checks <- 0;function check(v,n){if(!v)throw "COLLECTION ROUTES090 FAIL: "+n;::Checks++;}
dofile(ROOT+"/mod/old_exchange/native.nut");
local N=::OldExchangeRuntime.Native,actualRoute=N.route,probes=[];
// Indices retain the observed settlement order; all omitted pairs exceed18.
local pairs=[[3,6,18,false],[4,6,18,false],[4,11,16,true],[4,14,14,true],
    [5,10,15,false],[5,18,18,false],[6,14,12,true],[7,13,18,true],
    [10,18,18,true],[12,18,14,false],[15,17,16,true],[16,17,18,false]];
::RecordedDistances <- {};::RecordedRoutes <- {};::RouteTowns <- {};
foreach(p in pairs) {
    ::RecordedDistances[p[0]+":"+p[1]] <- p[2];::RecordedDistances[p[1]+":"+p[0]] <- p[2];
    ::RecordedRoutes[p[0]+":"+p[1]] <- p[3];::RecordedRoutes[p[1]+":"+p[0]] <- p[3];
}
function town(id) {
    return {ID=id,Alive=true,Allied=true,Mapped=true,
        getID=function(){return this.ID;},getName=function(){return "Recorded town "+this.ID;},
        isAlive=function(){return this.Alive;},isAlliedWithPlayer=function(){return this.Allied;},isDiscovered=function(){return this.Mapped;},
        getTile=function(){return {ID=this.ID,getDistanceTo=function(other){if(this.ID==other.ID)return 0;local key=this.ID+":"+other.ID;return key in ::RecordedDistances ? ::RecordedDistances[key]:99;}};}};
}
for(local i=0;i<22;i++)::RouteTowns[i] <- town(i);
::World.EntityManager <- {getSettlements=function(){local a=[];foreach(id,t in ::RouteTowns)a.push(t);return a;}};
::World.getEntityByID <- function(id){return id in ::RouteTowns ? ::RouteTowns[id]:null;};
N.route=function(a,b,d=18,steps=64){
    probes.push([a.ID,b.ID,d,steps]);local key=a.ID+":"+b.ID;
    return d==18 && steps==64 && key in ::RecordedRoutes && ::RecordedRoutes[key];
};
local minimum=999,oldCandidates=0,good=0;
foreach(p in pairs){if(p[2]<minimum)minimum=p[2];if(p[2]>=4 && p[2]<=10)oldCandidates++;if(p[3])good++;}
check(minimum==12 && oldCandidates==0 && good==6,"captured native map exposes impossible old bound and six actually admitted routes");
local expected={};expected[4] <- 11;expected[6] <- 14;expected[7] <- 13;expected[10] <- 18;expected[15] <- 17;
foreach(anchor,target in expected) {
    probes=[];local chosen=N.selectCollection(::RouteTowns[anchor]);
    check(chosen!=null && chosen.ID==target,"actual map has bounded reachable pickup for town "+anchor);
    check(probes.len()>0 && probes.len()<=8,"candidate path calls remain bounded");
    check(N.collectionPlan({Anchor=anchor,CollectTown=target}),"saved native-distance plan remains acceptable");
}
check(::RouteTowns.len()==22,"admission does not create or replace towns");
check(N.selectCollection(::RouteTowns[0])==null,"genuinely isolated town still offers no collection");
check(!N.collectionPlan({Anchor=4,CollectTown=6}),"nearby but actually blocked native route still refuses");
check(!N.collectionPlan({Anchor=4,CollectTown=4}),"same-town shortcut refuses");
foreach(flag in ["Alive","Allied","Mapped"]) {
    ::RouteTowns[11][flag]=false;
    check(!N.collectionPlan({Anchor=4,CollectTown=11}),"saved pickup must retain "+flag);
    local chosen=N.selectCollection(::RouteTowns[4]);check(chosen!=null && chosen.ID==14,"unavailable pickup is skipped without retargeting saved plan");
    ::RouteTowns[11][flag]=true;
}
// More candidates do not expand the finite navigator workload.
::RouteTowns={};::RecordedDistances={};::RecordedRoutes={};
for(local i=1;i<=10;i++) {
    ::RouteTowns[i] <- town(i);
    if(i!=1){::RecordedDistances["1:"+i] <- 12;::RecordedRoutes["1:"+i] <- i==10;}
}
probes=[];check(N.selectCollection(::RouteTowns[1])==null && probes.len()==8,"ninth candidate cannot exceed eight route probes");
::RecordedRoutes["1:2"]=true;probes=[];
check(N.selectCollection(::RouteTowns[1]).ID==2 && probes.len()==1,"first valid bounded route ends the search");
::RecordedDistances["1:2"]=19;probes=[];
check(!N.collectionPlan({Anchor=1,CollectTown=2}) && probes.len()==0,"over-budget straight distance refuses before navigation");
// Exercise the actual route method, with explicit engine navigator/path stand-ins.
::Const <- {World={TerrainType={Ocean=1,Mountains=9},TerrainTypeNavCost=[1],MovementSettings={RoadMult=1.0}}};
local nodes=[],nodeType=2;
::World.getTile <- function(id){return {ID=id,Type=nodeType,getDistanceTo=function(other){return abs(this.ID-other.ID);}};};
::World.getNavigator <- function(){return {createSettings=function(){return {ActionPointCosts=null,RoadMult=0.0};},findPath=function(a,b,s,f){
    return {Nodes=clone nodes,isEmpty=function(){return this.Nodes.len()==0;},getCurrent=function(){return this.Nodes[0];},pop=function(){this.Nodes.remove(0);}};
}};};
N.route=actualRoute;
local origin={ID=0,getDistanceTo=function(other){return abs(other.ID);}},target={ID=18};
for(local i=1;i<=18;i++)nodes.push(i);
check(N.route(origin,target,18,64),"real traversal admits an eighteen-step land route");
check(!N.route(origin,target,10,24),"real old ten-hex route budget rejects the same native-spacing path");
nodes.push(19);check(!N.route(origin,{ID=19},18,64),"real traversal retains total travel bound");nodes.pop();
nodeType=1;check(!N.route(origin,target,18,64),"ocean route refuses");
nodeType=9;check(!N.route(origin,target,18,64),"mountain route refuses");nodeType=2;
nodes=[];for(local i=0;i<64;i++)nodes.push(0);nodes.push(1);
check(!N.route(origin,{ID=1},18,64),"incomplete path cannot exceed traversal step budget");
nodes=[];check(!N.route(origin,target,18,64),"missing path remains unavailable");
nodes=[1,2];check(!N.route(origin,target,18,64),"path must finish at the accepted target");
local quote=::OldExchangeRuntime.Core.jobQuote(::OldExchangeRuntime.Core.defaults(),"collection");
check(quote.Terms.find("No reachable contact. This job is unavailable.")!=null && quote.Terms.find("eighteen hexes")==null,"unavailable quote says no reachable contact without engine route metadata");
print("COLLECTION ROUTES090 PASS "+Checks+" checks\n");
