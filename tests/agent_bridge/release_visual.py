"""One warm process: paired native background/transport and Exchange UI checks.

The companion scenario is copied and SHA-bound before execution. Its first
ClassLearning checkpoint includes the settled Exchange account and native gear.
"""
import importlib.util
from pathlib import Path
import time
from bb_agent_bridge.files import read,write,sha,copy_verified


def component(session,key):
    config=read(session/'session.json');source=Path(config[key])
    assert sha(source)==config[key+'_sha256']
    target=session/(key+'.py');copy_verified(source,target)
    spec=importlib.util.spec_from_file_location(key,target)
    module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    return module


def exchange(client,session):
    cases=[]
    def js(code):return client.call('dev.js',{'Code':code})
    def wait(code):
        end=time.monotonic()+60
        while time.monotonic()<end:
            if js(code):return
            time.sleep(.25)
        raise TimeoutError('Native Exchange UI did not settle: '+code)
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'exchange-progress.json',{'cases':cases})
    def review(label):
        # Return only bounded primitive projections, never Coherent/DOM objects.
        wait('return Screens.OldExchangeScreen.mIsVisible;')
        wait('return Screens.OldExchangeScreen.mContainer.find("img:visible").toArray().every(function(i){return !!i.complete&&i.naturalWidth>0;});')
        facts=js('var s=Screens.OldExchangeScreen,p=s.mPanel[0],r=p.getBoundingClientRect();return {panel:getComputedStyle(p).backgroundImage,font:getComputedStyle(p).fontFamily,clipped:p.scrollWidth>p.clientWidth+1,left:r.left,right:r.right,width:window.innerWidth,images:s.mContainer.find("img:visible").map(function(){return {src:String(this.src),loaded:!!this.complete&&this.naturalWidth>0};}).get()};')
        assert 'popup_background_600x300.png' in facts['panel'] and not facts['clipped'] and facts['left']>=0 and facts['right']<=facts['width']
        assert all(row['loaded'] for row in facts['images'])
        write(session/('review-exchange-'+label+'.json'),facts)
        print('REVIEW Exchange '+label,flush=True)
        ack=session/('review-exchange-'+label+'-ack.json');end=time.monotonic()+900
        while not ack.exists():
            if time.monotonic()>end:raise TimeoutError('Exchange screenshot review missing: '+label)
            time.sleep(.3)
        actual=read(ack);assert actual['verified'];return {'dom':facts,'review':actual}
    for visit in (1,2):
        setup=client.call('oe_release.setup',{'Visit':visit});assert setup['Balance']==9 and setup['Broker']==visit-1
        assert client.call('oe_release.open')
        wait('return Screens.OldExchangeScreen.mIsVisible && Screens.OldExchangeScreen.mData.Visit=='+str(visit)+';')
        record('native_broker_'+str(visit)+'_market_skin_and_layout',review('factor' if visit==1 else 'wayfinder'))
        if visit==1:
            js('Screens.OldExchangeScreen.mOffers.find("[data-offer=1]").trigger("click");return true;')
            record('native_merchandise_confirmation_skin',review('purchase'))
            js('Screens.OldExchangeScreen.mCancel.trigger("click");Screens.OldExchangeScreen.mContainer.find(".oe-close").trigger("click");return true;')
            client.wait_ready(60)
        else:
            js('Screens.OldExchangeScreen.mOffers.find("[data-offer=2]").trigger("click");return true;')
            wait('return Screens.OldExchangeScreen.mRefit.find(".oe-refit-piece:enabled").length>=2;')
            js('var s=Screens.OldExchangeScreen;s.mRefit.find("[data-refit-role=Donor]:enabled").first().trigger("click");s.mRefit.find("[data-refit-role=Recipient]:enabled").last().trigger("click");return {enabled:!s.mCommit.prop("disabled")};')
            record('native_refitting_picker_skin_and_real_armor_layers',review('refit'))
            before=client.call('oe_release.snapshot');assert len(before['Gear'])==2
            js('Screens.OldExchangeScreen.mCommit.trigger("click");return true;')
            wait('return Screens.OldExchangeScreen.mData.Offers[2].Status=="sold" && Screens.OldExchangeScreen.mData.Balance==7;')
            after=client.call('oe_release.snapshot');gear={r['Role']:r for r in after['Gear']}
            assert gear['donor']['Upgrade']=='' and gear['recipient']['Upgrade']=='armor_upgrade.bone_platings'
            js('var s=Screens.OldExchangeScreen;s.mOffers.find("[data-offer=2]").trigger("click");return true;')
            assert js('return Screens.OldExchangeScreen.mCommit.prop("disabled");')
            js('Screens.OldExchangeScreen.mCommit.trigger("click");return true;');assert client.call('oe_release.snapshot')==after
            record('native_ui_refit_once_only_two_tallies_and_duplicate_refusal',{'before':before,'after':after})
            js('var s=Screens.OldExchangeScreen;s.mCancel.trigger("click");s.mAccountButton.trigger("click");s.mPanel.scrollTop(0);return true;')
            record('native_company_account_receipts_and_reports_skin',review('account'))
            js('Screens.OldExchangeScreen.mContainer.find(".oe-close").trigger("click");return true;');client.wait_ready(60)
    expected=client.call('oe_release.snapshot');write(session/'expected-exchange-cold.json',expected)
    return cases


def run(client,session):
    extra=[]
    cold_done=False
    check_exchange_reload=False
    def cold_previous_final_runtime():
        """Actual independent load, with the composition difference explicit.

        The input's NE package is byte-identical. The optional Exchange neighbor
        and developer plugins differ; this is not a strict whole-stack resume.
        """
        config=read(session/'session.json');source=Path(config['integration_owned_cold_save'])
        expected_source=Path(config['integration_owned_cold_expected'])
        assert sha(source)==config['integration_owned_cold_save_sha256']
        assert sha(expected_source)==config['integration_owned_cold_expected_sha256']
        parent=read(Path(config['integration_owned_cold_parent'])/'session.json')
        def package(c,name):return next(r['sha256'] for r in c['packages'] if r['name']==name)
        assert package(parent,'mod_narrative_expansion_stage1.zip')==package(config,'mod_narrative_expansion_stage1.zip')
        destination=Path(config['profile'])/'savegames'/(config['company']+' ColdProof.sav')
        assert not destination.exists()
        copy_verified(source,session/'owned-cold-input.sav');copy_verified(source,destination)
        facts={'input_sha256':sha(source),'ne_package_sha256':package(config,'mod_narrative_expansion_stage1.zip'),'source_company':parent['company'],
               'scope':'Identical final NE runtime in an independent process; final SDK and cosmetic Exchange refresh. Whole-stack composition/plugins differ, so not a strict resume or Exchange migration claim.'}
        write(session/'owned-cold-input.json',facts)
        client.call('campaign.load',{'Suffix':'ColdProof'});client.wait_ready(180,after_epoch=0)
        actual=client.call('integration.snapshot');assert actual==read(expected_source)
        extra.append({'case':'independent_cold_identical_final_ne_runtime_with_explicit_neighbor_refresh','passed':True,'facts':{**facts,'actual':actual}})
        write(session/'cold-prefix-report.json',{'whole_run_accepted':False,'cases':[extra[-1]]})
        client.call('campaign.exit');end=time.monotonic()+90
        while client.status()['Mode']!='menu':
            if time.monotonic()>end:raise TimeoutError('Cold proof exit did not settle')
            time.sleep(.3)
        client.call('integration.menu_reset')
    class Paired:
        def __getattr__(self,key):return getattr(client,key)
        def call(self,name,args=None,**kwargs):
            nonlocal cold_done,check_exchange_reload
            if name=='campaign.start' and not cold_done:
                if 'integration_owned_cold_save' in read(session/'session.json'):cold_previous_final_runtime()
                cold_done=True
            if name=='campaign.save' and args=={'Suffix':'ClassLearning'}:
                extra.extend(exchange(client,session))
            result=client.call(name,args,**kwargs)
            if name=='campaign.load' and args=={'Suffix':'ClassLearning'}:check_exchange_reload=True
            elif name=='integration.snapshot' and check_exchange_reload:
                actual=client.call('oe_release.snapshot');assert actual==read(session/'expected-exchange-cold.json')
                extra.append({'case':'final_exchange_native_file_reload_preserves_account_and_transferred_gear','passed':True,'facts':actual})
                check_exchange_reload=False
            return result
    result=component(session,'integration_warm_component').run(Paired(),session)
    assert extra
    result['cases'].extend(extra)
    result['fixtures']+=' Exchange appointments/dates, wallet and armor supplied; actual UI/native transaction and persisted gear tested.'
    return result
