"""One warm process: catalogue, public provider, native equipment, UI and battle lifecycle."""
import time
from pathlib import Path
import zipfile
from bb_agent_bridge.files import read,write,sha,copy_verified


def run(client,session):
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'scenario-progress.json',{'cases':cases})
    def wait(predicate,timeout=180):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:state=client.status()
            except (FileNotFoundError,TimeoutError):time.sleep(.3);continue
            if state.get('Stopped'):raise RuntimeError(client.call('jobs.status'))
            if state.get('SettingsVisible') and not state.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if predicate(state):return state
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    def js(code):return client.call('dev.js',{'Code':code})
    def uiwait(code):
        end=time.monotonic()+60
        while time.monotonic()<end:
            if js(code):return
            time.sleep(.3)
        raise TimeoutError(code)
    def review(label,exchange=True):
        if exchange:
            uiwait('return Screens.OldExchangeScreen.mIsVisible && Screens.OldExchangeScreen.mContainer.find("img:visible").toArray().every(function(i){return i.complete&&i.naturalWidth>0;});')
            facts=js('var s=Screens.OldExchangeScreen,p=s.mPanel[0],r=p.getBoundingClientRect();return {skin:getComputedStyle(p).backgroundImage,font:getComputedStyle(p).fontFamily,overflow:p.scrollWidth>p.clientWidth+1,left:r.left,right:r.right,width:window.innerWidth,tab:s.mTab};')
            assert 'popup_background_600x300.png' in facts['skin'] and not facts['overflow'] and facts['left']>=0 and facts['right']<=facts['width']
        else:facts={'native_scene':label}
        if label=='account':
            colors=js('return Screens.OldExchangeScreen.mAccount.find("th,td").map(function(){return getComputedStyle(this).color;}).get();')
            assert colors and set(colors)=={'rgb(217, 206, 177)'},colors
            facts['ReceiptCellColors']=sorted(set(colors))
        write(session/('review-'+label+'.json'),facts);print('REVIEW '+label,flush=True)
        end=time.monotonic()+900;ack=session/('review-'+label+'-ack.json')
        while not ack.exists():
            if time.monotonic()>end:raise TimeoutError('Screenshot review pending: '+label)
            time.sleep(.3)
        assert read(ack)['verified'];return {'scene':facts,'review':read(ack)}
    def close_exchange():
        js('Screens.OldExchangeScreen.mContainer.find(".oe-close").trigger("click");return true;');client.wait_ready(90)
    environment=client.call('oe050.environment');assert environment['Version']=='0.6.0'
    assert not environment['Video']['Fullscreen'] and not environment['Video']['Borderless'] and all(v==0 for v in environment['Audio'].values())
    write(session/'work-environment.json',environment);print('REVIEW work environment',flush=True)
    end=time.monotonic()+3600
    while not (session/'work-environment-ack.json').exists():
        if time.monotonic()>end:raise TimeoutError('Display placement pending')
        time.sleep(.3)
    assert read(session/'work-environment-ack.json')['verified']
    record('muted_windowed_and_human_confirmed_left_display',environment)
    config=read(session/'session.json')
    if config.get('catalogue_prior_session'):
        # Deliberately distinct from --resume-session: explicit visual repairs changed the ZIP.
        # Every compiled gameplay/serializer byte must remain identical. The host's exact
        # composition guard is unchanged; this is a scoped visual-refresh compatibility case.
        parent=Path(config['catalogue_prior_session']);assert (parent/'restored.json').is_file()
        old=read(parent/'session.json')
        def package(c):return next(r for r in c['packages'] if r['name']=='mod_old_exchange.zip')
        prior,current=package(old),package(config)
        assert sha(Path(prior['path']))==prior['sha256'] and sha(Path(current['path']))==current['sha256']
        with zipfile.ZipFile(prior['path']) as a,zipfile.ZipFile(current['path']) as b:
            assert set(a.namelist())==set(b.namelist())
            changed=sorted(name for name in a.namelist() if a.read(name)!=b.read(name))
            css='ui/mods/old_exchange/old_exchange.css'
            visual_allowlist={css,'brushes/oe_050.brush','gfx/oe_050.png'}
            for asset in ('travellers_crossbow','broadhead_javelins','blackwood_bow'):
                visual_allowlist.update({'gfx/ui/items/old_exchange/'+asset+'.png','gfx/ui/items/old_exchange/'+asset+'_70x70.png'})
            visual_allowlist.add('gfx/ui/items/old_exchange/guards_cordial_70x70.png')
            expected=config.get('catalogue_prior_expected_changes',[css])
            assert expected and len(expected)==len(set(expected)) and set(expected)<=visual_allowlist,expected
            assert changed==sorted(expected),changed
        source=parent/'owned-profile/savegames'/(old['company']+' BeforeBattle.sav')
        assert sha(source)==config['catalogue_prior_checkpoint_sha256']
        destination=Path(config['profile'])/'savegames'/(config['company']+' ColdInput.sav');assert not destination.exists();copy_verified(source,destination)
        client.call('oe050.isolation',{'Enabled':True})
        epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'ColdInput'});client.wait_ready(180,after_epoch=epoch)
        actual=client.call('oe050.snapshot');assert actual==read(parent/'expected-catalogue-cold.json')
        assert client.script('return !::OEReview.Enabled && ::OEReview.EnableSetting.getValue()==false;')
        record('independent_cold_identical_gameplay_serializers_with_explicit_visual_refresh',{'ChangedPayload':changed,'CheckpointSHA256':sha(source),'Items':len(actual['Items']),'Brothers':len(actual['Brothers']),'WholeZipIdentical':False,'CompiledGameplayIdentical':True})
        client.call('campaign.exit');wait(lambda s:s['Mode']=='menu');client.call('oe050.isolation',{'Enabled':False})
    client.call('campaign.start',{'Ironman':False,'Seed':'OE050CATALOGUE','Origin':'scenario.southern_quickstart'})
    wait(lambda s:s['EventID']=='event.southern_quickstart_scenario_intro' and s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});client.wait_ready(180);client.call('world.pause',{'Paused':True})
    jobs=client.call('oe050.calendar');wait(lambda s:s['Ready'] and s['Day']>=90 and s['Index']==s['Jobs']==jobs,420)
    setup=client.call('oe050.setup');assert setup['Day']>=90 and setup['Definitions']>=38
    record('real_native_calendar_with_explicit_upkeep_and_appointment_fixtures',setup)
    goods=client.call('oe050.items',timeout=90);assert len(goods['Goods'])==36
    record('all_36_native_catalogue_purchases_quantities_tooltips_and_duplicate_refusals',goods)
    equipment=client.call('oe050.equipment',timeout=90);assert len(equipment['Weapons'])==12
    record('native_weapon_actives_riposte_binding_masteries_bag_and_two_tools',equipment)
    refits=client.call('oe050.refits',timeout=90);assert len(refits['Transfers'])==6
    record('six_native_new_attachment_transfers_one_tally_once',refits)
    client.call('oe050.ui_fixture',{'Broker':0});assert client.call('oe050.open')
    record('native_factor_goods_skin_and_owned_inventory_art',review('goods-first'))
    js('Screens.OldExchangeScreen.mNextGoods.trigger("click");return true;')
    record('native_second_goods_page_and_exact_famed_roll',review('goods-second'))
    js('Screens.OldExchangeScreen.mGoodsOffers.find("[data-stock-row=5]").trigger("click");return true;')
    record('native_saved_famed_item_confirmation',review('famed-confirmation'))
    price=js('return {Price:Screens.OldExchangeScreen.mData.Goods[5].Price,Balance:Screens.OldExchangeScreen.mData.Balance};')
    js('Screens.OldExchangeScreen.mCommit.trigger("click");return true;')
    uiwait('return Screens.OldExchangeScreen.mData.Goods[5].Status=="sold" && !Screens.OldExchangeScreen.mBusy;')
    assert js('return Screens.OldExchangeScreen.mData.Balance;')==price['Balance']-price['Price']
    record('actual_frontend_famed_purchase_settles_once',price)
    js('var s=Screens.OldExchangeScreen;s.mCancel.trigger("click");s.selectTab("trade");s.mOffers.find("[data-offer=2]").trigger("click");return true;')
    record('native_attachment_transfer_selector_and_armor_layers',review('refit-picker'))
    js('var s=Screens.OldExchangeScreen;s.mRefit.find("[data-refit-role=Donor]:enabled").first().trigger("click");s.mRefit.find("[data-refit-role=Recipient]:enabled").first().trigger("click");return true;')
    assert js('return !Screens.OldExchangeScreen.mCommit.prop("disabled");')
    before_transfer=js('return Screens.OldExchangeScreen.mData.Balance;')
    js('Screens.OldExchangeScreen.mCommit.trigger("click");return true;')
    uiwait('return Screens.OldExchangeScreen.mData.Offers[2].Status=="sold" && !Screens.OldExchangeScreen.mBusy;')
    assert js('return Screens.OldExchangeScreen.mData.Balance;')==before_transfer-1
    after_transfer=client.call('oe050.snapshot')
    js('Screens.OldExchangeScreen.mOffers.find("[data-offer=2]").trigger("click");return true;')
    assert js('return Screens.OldExchangeScreen.mCommit.prop("disabled");')
    js('Screens.OldExchangeScreen.mCommit.trigger("click");return true;')
    assert client.call('oe050.snapshot')==after_transfer
    record('actual_frontend_attachment_transfer_one_tally_and_repeat_refusal',{'Balance':before_transfer-1})
    js('var s=Screens.OldExchangeScreen;s.mCancel.trigger("click");s.selectTab("account");return true;')
    record('native_company_account_and_report_skin',review('account'));close_exchange()
    reserved=client.script('return ::OldExchange.Stock.publishOrder("mod_exchange_order_example:sealed_compass","chapter_three",{Chapter=3,Hidden="private native payload"});');assert reserved['OK']
    assert client.call('oe050.open');js('Screens.OldExchangeScreen.mOrderToggle.trigger("click");return true;')
    record('native_reserved_claim_outside_rotation',review('reserved-claim'));close_exchange()
    orders=client.call('oe050.orders');assert orders['Status']['Status']=='purchased'
    record('native_public_provider_configured_paid_and_free_company_once_claims',orders)
    client.call('oe050.ui_fixture',{'Broker':1});assert client.call('oe050.open')
    record('native_wayfinder_market_skin',review('wayfinder'));close_exchange()
    client.script('::World.State.showCharacterScreen();return true;');time.sleep(2)
    doses=client.call('oe050.draughts');assert len(doses)==5
    delta=[{'Ranged':5,'Melee':-5},{'Resolve':10,'Initiative':-5},{'Stamina':10,'Initiative':-5},{'Defense':3,'Initiative':-10},{'Ranged':5,'Melee':-5}]
    for row,expected in zip(doses,delta):
        assert all(row['After'][key]-row['Before'][key]==expected.get(key,0) for key in row['Before']),row
    record('native_character_inventory_consumption_drug_tracking_and_exact_four_effect_pairs',doses)
    record('native_character_inventory_new_art_and_draught_effects',review('inventory',False))
    client.script('::World.State.character_screen_onClosePressed();return true;');client.wait_ready(90)
    expected=client.call('oe050.snapshot');write(session/'expected-catalogue-cold.json',expected)
    client.call('campaign.save',{'Suffix':'BeforeBattle'});time.sleep(3)
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'BeforeBattle'});client.wait_ready(180,after_epoch=epoch)
    assert client.call('oe050.snapshot')==expected
    record('actual_binary_save_reload_gear_named_rolls_transfers_private_provider_and_prepared_doses',{'Items':len(expected['Items']),'Brothers':len(expected['Brothers'])})
    pressure=client.call('oe050.pressure');assert 32768<pressure['Bytes']<=49152
    client.call('campaign.save',{'Suffix':'Pressure'});time.sleep(3)
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'Pressure'});client.wait_ready(180,after_epoch=epoch)
    assert client.call('oe050.snapshot')['Raw']==pressure['Raw']
    record('actual_binary_large_utf8_envelope_six_goods_eight_orders_fiftysix_retirements_reports_and_receipts',{'Bytes':pressure['Bytes']})
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'BeforeBattle'});client.wait_ready(180,after_epoch=epoch)
    assert client.call('oe050.snapshot')==expected
    client.script('::AgentBridge.IsolateAI=true;::AgentBridge.IsolateEvents=true;::AgentBridge.SuppressAutosaves=true;return true;')
    for mode in ['victory','retreat','death']:
        if mode!='victory':
            epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'BeforeBattle'});client.wait_ready(180,after_epoch=epoch)
            assert client.call('oe050.snapshot')==expected
        client.call('oe050.combat_start',{'Mode':mode});wait(lambda s:s['Mode']=='tactical')
        end=time.monotonic()+90
        while client.call('oe050.combat_phase')['Phase']!=1:
            if time.monotonic()>end:raise TimeoutError('Native deployment did not settle')
            time.sleep(.4)
        observed=client.call('oe050.combat_phase');assert sum(r['Placed'] for r in observed['Observed'])==4
        if mode=='victory':
            for page in range(3):
                art=client.call('oe050.art',{'Page':page});assert all('icon_oe_' in row['Brush'] for row in art)
                end=time.monotonic()+60
                while not client.call('oe050.art_ready'):
                    if time.monotonic()>end:raise TimeoutError('Art lineup movement did not settle')
                    time.sleep(.3)
                time.sleep(1)
                record('native_tactical_owned_armaments_page_'+str(page),{'Art':art,'Review':review('tactical-art-'+str(page),False)})
        client.call('oe050.combat_finish');client.wait_ready(180)
        result=client.call('oe050.combat_result');rows={r['Role']:r['Dose'] for r in result['Rows']}
        assert rows['reserve'] and all(not value for key,value in rows.items() if key not in ['reserve']),result
        if mode=='death':assert 'guard' not in rows
        record('actual_'+mode+'_cleanup_deployed_doses_expire_reserve_preserved',result)
    # Restore pristine pre-battle samples, then author two normal-package human checkpoints.
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'BeforeBattle'});client.wait_ready(180,after_epoch=epoch)
    assert client.call('oe050.snapshot')==expected
    review_setup=client.call('oe050.review_prepare');assert review_setup['Review'] and not review_setup['Enabled'] and review_setup['Balance']==30
    client.call('campaign.save',{'Suffix':'ReviewBefore'});time.sleep(3)
    before=client.call('oe050.snapshot');write(session/'expected-review-before.json',before)
    client.call('oe050.art',{'Page':0});client.call('campaign.save',{'Suffix':'ReviewEquipped'});time.sleep(3)
    after=client.call('oe050.snapshot');write(session/'expected-review-equipped.json',after)
    for suffix,expected_review in [('ReviewBefore',before),('ReviewEquipped',after)]:
        epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':suffix});client.wait_ready(180,after_epoch=epoch)
        assert client.call('oe050.snapshot')==expected_review
        assert client.script('return !::OEReview.Enabled && ::OEReview.EnableSetting.getValue()==false;')
    record('both_final_review_files_native_roundtrip_and_default_disabled_controls',{'BeforeItems':len(before['Items']),'EquippedItems':len(after['Items'])})
    record('populated_normal_class_review_checkpoints_and_default_disabled_msu_companion',review_setup)
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Supplied resources, day-90 calendar acceleration, appointments, forced goods rows, review actors and controlled battle outcomes. Purchases, native class/perk/skill/equipment/save/Coherent paths are real; organic pacing and human artwork approval are separate.'}
