"""Independent exact-source cold checkpoint: backgrounds, lessons, account, gear."""
import importlib.util
from pathlib import Path
from bb_agent_bridge.files import read,write,sha,copy_verified


def run(client,session):
    config=read(session/'session.json');source=Path(config['integration_cold_component'])
    assert sha(source)==config['integration_cold_component_sha256']
    target=session/'integration_cold_component.py';copy_verified(source,target)
    spec=importlib.util.spec_from_file_location('paired_cold',target)
    module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    result=module.run(client,session)
    source=Path(config['exchange_expected']);assert sha(source)==config['exchange_expected_sha256']
    copy_verified(source,session/'expected-exchange-cold.json');expected=read(session/'expected-exchange-cold.json')
    actual=client.call('oe_release.snapshot');assert actual==expected
    result['cases'].append({'case':'independent_cold_exchange_account_and_native_transferred_attachment','passed':True,'facts':actual})
    return result
