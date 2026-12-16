"""Standalone busy I/O must preserve both file bytes and native MSU markers."""
import time
from pathlib import Path
from bb_agent_bridge.files import read,sha,write


def run(client,session):
    def wait(predicate,timeout=180):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (TimeoutError,FileNotFoundError):time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    wait(lambda s:s['Mode']=='menu');client.call('campaign.start',{'Ironman':True,'Seed':'STANDALONEEXCHANGE'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});wait(lambda s:s['Ready'])
    client.call('world.pause',{'Paused':True});versions=client.call('audit.old_initialize')
    assert versions=={'OldExchange':'0.4.2','DCD':False,'DCP':False,'NE':False}
    name=client.call('campaign.autosave')['Name'];time.sleep(3);profile=Path(read(session/'session.json')['profile'])
    file=profile/'savegames'/(name+'.sav');before=sha(file);cases=[]
    for operation in ('save','load'):
        result=client.call('audit.old_busy_io',{'Operation':operation,'Name':name});time.sleep(1)
        result['FilePreserved']=sha(file)==before
        passed=result['Caught'] and result['Prior']==result['After'] and result['EpochPreserved'] and result['AccountPreserved'] and result['FilePreserved']
        cases.append({'case':'standalone_busy_'+operation+'_preserves_file_epoch_account_and_msu_markers','passed':passed,'facts':result})
        write(session/'scenario-progress.json',{'cases':cases})
    expected=client.call('audit.old_account');epoch=client.status()['Epoch'];client.call('campaign.load_native',{'Name':name})
    wait(lambda s:s['Ready'] and s['Epoch']>epoch);actual=client.call('audit.old_account')
    cases.append({'case':'standalone_valid_native_file_load_after_busy_refusals','passed':actual==expected,'facts':{'NativeSave':name}})
    return {'schema':1,'all_passed':all(c['passed'] for c in cases),'cases':cases,'fixtures':'Synthetic Busy scope models the existing item callback transaction. Actual native save/load entry, existing Ironman file hashes and MSU flags are checked. No optional mod recovery wrapper is present.'}
