"""Real Ironman disk checkpoint before confirmed town presentation, then delivery."""
import time
from pathlib import Path
from bb_agent_bridge.files import read,write,sha,copy_verified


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
    wait(lambda s:s['Mode']=='menu');client.call('campaign.start',{'Ironman':True,'Seed':'PENDINGTOWN'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});wait(lambda s:s['Ready'])
    client.call('world.pause',{'Paused':True});client.call('audit.initialize');client.call('audit.road')
    client.script('::World.State.getPlayer().setVisibilityMult(0.0);::World.State.m.AIEngageCallback=null;::World.Assets.addMoney(100000);return true;')
    client.call('audit.wait_day',{'Day':31});queued=client.last_response['Context']['Jobs']
    wait(lambda s:s['Ready'] and s['Day']>=31 and s['Jobs']==s['Index']==queued)
    setup=client.call('audit.pending_setup');assert client.call('audit.dispatch')['OK']
    before=client.call('audit.pending_state')['State'];assert before['JobStatus']=='active' and before['JobKind']=='dispatch'
    record('actual_reachable_native_dispatch_accepted',{'setup':setup,'before':before})
    name=client.call('campaign.autosave')['Name'];time.sleep(3)
    client.call('audit.pending_hold',{'Enabled':True});client.call('audit.deliver')
    wait(lambda s:client.call('audit.pending_state')['Held']>0)
    held=client.call('audit.pending_state');assert held['State']['JobStatus']=='active' and held['State']['Balance']==before['Balance'] and held['State']['EntryJob']==before['Job']
    saved=client.call('audit.pending_save');time.sleep(3);assert saved['Name']==name
    profile=Path(read(session/'session.json')['profile']);file=profile/'savegames'/(name+'.sav')
    copy_verified(file,session/'actual-unconfirmed-ironman.sav');record('unconfirmed_town_actual_ironman_file_written_without_reward',{'state':held,'file_sha256':sha(file)})
    client.call('audit.pending_hold',{'Enabled':False});epoch=client.status()['Epoch']
    client.call('campaign.load_native',{'Name':name});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    loaded=client.call('audit.pending_state')['State']
    assert loaded['JobStatus']=='active' and loaded['Balance']==before['Balance'] and loaded['Earned']==before['Earned']
    assert loaded['EntryJob']==0 and loaded['EntryTown']==0 and loaded['EntryDay']==0
    record('actual_unconfirmed_ironman_load_clears_provisional_entry_without_payout',loaded)
    client.call('audit.deliver');wait(lambda s:client.call('audit.pending_state')['State']['JobStatus']=='won')
    confirmed=client.call('audit.pending_state')['State'];assert confirmed['Balance']==before['Balance']+1 and confirmed['Earned']==before['Earned']+1
    client.call('audit.pending_town_exit');wait(lambda s:s['Ready']);time.sleep(3)
    epoch=client.status()['Epoch'];client.call('campaign.load_native',{'Name':name});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    final=client.call('audit.pending_state')['State'];assert final==confirmed
    record('actual_confirmed_entry_and_native_town_exit_ironman_save_pay_once',final)
    write(session/'pending-town-final.json',{'Name':name,'Account':final})
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Synthetic dated appointment/intro credit, supplied upkeep, discovery/positions. Actual native town frontend acknowledgement withheld to simulate interrupted presentation; actual engine autosave files, load and later confirmed native entry/exit. Not an earned economy or organic travel claim.'}
