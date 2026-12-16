// Proposed Tallies 0.8 regressions. Not executed in the implementation session.
::ROOT <- vargv[0];::REFERENCE <- vargv[1];
dofile(ROOT+"/tests/fixture.nut");
dofile(ROOT+"/mod/old_exchange/bonded.nut");
::Checks <- 0;
function check(v,n){if(!v)throw "BONDED080 FAIL: "+n;::Checks++;}
local O=::OldExchangeRuntime,C=O.Core,B=O.Bonded,F=::Fixture;
F.reset();local c=O.Store.capture(),s=c.State;
check(s.Schema==8 && s.CaseToken.len()>1,"fresh account has schema 8 and a stable case token");
s.CollectTown=44;s.CollectName="Ostel";check(B.begin(s,F.Day,"carry") && s.JobKind=="collection" && s.CollectStage=="awaiting_pickup" && s.JobDeadline==F.Day+10,"carry acceptance is saved before any case exists");
check(B.prepare(s,44,F.Day+1) && B.armCarry(s) && s.CollectIntent=="collecting","collecting intent is saved before insertion");
local mark={Token=s.CaseToken,Job=s.Job,Plan="carry",Rev=1};
local item={getID=function(){return "misc.oe_bonded_case";},getFlags=function(){return {has=function(k){return true;},get=function(k){return k=="OE.Token" ? mark.Token:k=="OE.Job" ? mark.Job:k=="OE.Plan" ? mark.Plan:mark.Rev;}};}};
local balance=s.Balance;check(B.matches(item,s) && B.carried(s,item) && s.CollectStage=="carried" && s.CollectIntent=="" && s.Balance==balance,"readback can commit carried without payment");
local flags={Token=s.CaseToken,Job=s.Job,Plan="carry",Rev=1};
local flagged={getID=function(){return "misc.oe_bonded_case";},getFlags=function(){return {has=function(k){return k=="OE.Token"||k=="OE.Job"||k=="OE.Plan"||k=="OE.Rev";},get=function(k){return k=="OE.Token"?flags.Token:k=="OE.Job"?flags.Job:k=="OE.Plan"?flags.Plan:flags.Rev;}};}};
check(B.matches(flagged,s),"a saved case is identified from item flags");
check(B.prepare(s,s.Anchor,F.Day+2) && B.armReturn(s) && s.CollectIntent=="returning","return intent is saved before removal");
check(B.returned(s) && s.JobStatus=="won" && s.Balance==balance+2 && s.LastOutcome=="won","return pays two Tallies once, after the case is gone");
check(!B.returned(s) && s.Balance==balance+2,"the same return cannot pay again");
check(B.finishCleanup!=null,"cleanup helper exists for abandon, expiry and failure");
print("BONDED080 HELPERS PASS "+::Checks+" checks; helper data stand-ins, not native gameplay\n");
