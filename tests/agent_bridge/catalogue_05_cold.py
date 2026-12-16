"""Exact composition cold continuation: native item/effect/quote readback and review saves."""
import time
from pathlib import Path
from bb_agent_bridge.files import read,write


def run(client,session):
    config=read(session/'session.json');parent=Path(config['catalogue_warm_session']);cases=[]
    environment=client.call('oe050.environment');assert environment['Version']=='0.6.0' and all(v==0 for v in environment['Audio'].values())
    print('REVIEW work environment',flush=True);end=time.monotonic()+900
    while not (session/'work-environment-ack.json').exists():
        if time.monotonic()>end:raise TimeoutError('Cold display placement pending')
        time.sleep(.3)
    assert read(session/'work-environment-ack.json')['verified']
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'BeforeBattle'});client.wait_ready(180,after_epoch=epoch)
    actual=client.call('oe050.snapshot');assert actual==read(parent/'expected-catalogue-cold.json')
    cases.append({'case':'independent_exact_composition_cold_item_rolls_attachments_provider_and_draught_state','passed':True,'facts':{'Items':len(actual['Items']),'Brothers':len(actual['Brothers'])}})
    assert client.script('return !::OEReview.Enabled && ::OEReview.EnableSetting.getValue()==false;')
    cases.append({'case':'cold_review_companion_defaults_disabled','passed':True})
    write(session/'scenario-progress.json',{'cases':cases})
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Independent source-bound process loading the warm BeforeBattle file. Exact package/plugin/framework composition is enforced by host preparation.'}
