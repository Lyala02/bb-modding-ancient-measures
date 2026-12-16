"""Six native combat branches plus real world wait-order reload and expiry."""
import time
from bb_agent_bridge.files import write


def run(client,session):
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'scenario-progress.json',{'cases':cases})
    def wait(predicate,timeout=240):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (FileNotFoundError,TimeoutError):time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if s.get('Stopped'):raise RuntimeError(client.call('jobs.status'))
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    def advance(day):
        client.call('audit.wait_day',{'Day':day});queued=client.last_response['Context']['Jobs']
        wait(lambda s:s['Ready'] and s['Day']>=day and s['Index']==s['Jobs']==queued)
    wait(lambda s:s['Mode']=='menu');client.call('campaign.start',{'Ironman':True,'Seed':'COMBATBOUNDARY'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});wait(lambda s:s['Ready'])
    client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    client.script('::World.Assets.addMoney(200000);::World.State.getPlayer().setVisibilityMult(0.0);::World.State.m.AIEngageCallback=null;return true;')
    for day,mode in ((31,'escape'),(31,'retreat'),(31,'unrelated'),(31,'allied'),(40,'victory'),(100,'victory')):
        advance(day);setup=client.call('audit.combat_setup');tier=0 if day<40 else 1 if day<100 else 2
        assert setup['Tier']==tier and setup['Troops']==(4,5,6)[tier]
        client.call('audit.combat_start',{'Mode':mode});wait(lambda s:s['Mode']=='tactical')
        wait(lambda s:client.call('audit.combat_phase')==1)
        if day==100:
            write(session/'review-combat.json',{'surface':'Native day-100 recovery tier with six real hostile troops'})
            print('REVIEW combat',flush=True);end=time.monotonic()+900
            while not (session/'review-combat-ack.json').exists():
                if time.monotonic()>end:raise TimeoutError('Native screenshot not acknowledged')
                time.sleep(.3)
        client.call('audit.combat_finish');wait(lambda s:s['Mode']=='world' and s['Ready'])
        result=client.call('audit.combat_result');before,after=result['Before'],result['After']
        won=mode in ('allied','victory')
        assert after['Balance']==before['Balance']+(2 if won else 0)
        assert after['Earned']==before['Earned']+(2 if won else 0)
        if won:assert after['JobStatus']=='won' and after['RetiredJob']==after['Job']
        elif mode=='escape':assert after['JobStatus']=='failed'
        else:assert after['JobStatus']=='active' and result['TargetAlive'] and result['TargetTroops']==setup['Troops']
        epoch=client.status()['Epoch'];name=client.call('campaign.autosave')['Name'];time.sleep(2)
        client.call('campaign.load_native',{'Name':name});client.wait_ready(180,after_epoch=epoch)
        assert client.call('audit.observe')['Account']==after
        client.script('::World.State.getPlayer().setVisibilityMult(0.0);::World.State.m.AIEngageCallback=null;return true;')
        record('native_recovery_'+mode+'_day_'+str(day)+'_actual_ironman_reload',result)
    # A fresh actual escort, with ambient world AI enabled, retains its native
    # wait order over a day and a save/load; expiry retires it without payment.
    setup=client.call('audit.combat_setup')
    client.script('::AgentBridge.IsolateAI=false;return true;');advance(101)
    waiting=client.call('audit.combat_wait_state');assert waiting['Alive'] and len(waiting['Orders'])==1 and waiting['Orders'][0]['Start']>0
    epoch=client.status()['Epoch'];name=client.call('campaign.autosave')['Name'];time.sleep(2)
    client.call('campaign.load_native',{'Name':name});client.wait_ready(180,after_epoch=epoch)
    assert client.call('audit.combat_wait_state')==waiting
    record('native_world_ai_wait_order_started_and_retained_by_actual_save_load',waiting)
    advance(107);expired=client.call('audit.combat_wait_state')
    assert not expired['Alive'] and expired['Account']['JobStatus']=='expired' and expired['Account']['Balance']==setup['Account']['Balance']
    record('native_world_ai_waiting_escort_deadline_cleanup_without_reward',expired)
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Fresh explicitly supplied account and dated appointment per branch, isolated native deployment and controlled deaths/edge retreats. Actual native results, troop identity, cleanup and Ironman files. Ambient world AI is enabled only for the wait/expiry phase. Not combat difficulty, earned economy or organic broker-frequency acceptance.'}
