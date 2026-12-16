/* Production frontend/controllers, native fonts/assets. Engine movement/case I/O are explicit CLI fixtures. */
'use strict';
const fs=require('fs'),path=require('path'),assert=require('assert');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const checks=[],errors=[],metrics={};
function check(n,v){assert.ok(v,n);checks.push(n);}
(async()=>{
 const browser=await chromium.launch({executablePath:config.browser,headless:true});
 const page=await browser.newPage({viewport:{width:1280,height:720}});
 page.on('pageerror',e=>errors.push(e.stack));page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 async function command(n,d){return page.evaluate(async x=>{const r=await rpc(x[0],x[1]);screen.refresh(r.View);return r;},[n,d]);}
 async function show(tab){await page.evaluate(t=>{screen.show(lastResponse.View);if(t)screen.selectTab(t);},tab);}
 async function money(){return page.evaluate(()=>JSON.stringify({Balance:lastResponse.View.Balance,Earned:lastResponse.View.Earned,Spent:lastResponse.View.Spent,Receipts:lastResponse.View.Receipts}));}
 async function settled(){await page.waitForFunction(()=>!screen.mBusy && !document.querySelector('#test-error').textContent);}
 async function repaint(){await page.evaluate(()=>screen.render(screen.mData));}
 async function counts(p){return p.locator('.oe-panel').evaluate(e=>({words:e.innerText.trim().split(/\s+/).length,buttons:[...e.querySelectorAll('button')].filter(b=>b.getClientRects().length && b.offsetWidth>0).length}));}
 async function fit(label){
  await page.waitForFunction(()=>[...document.querySelectorAll('.oe-screen img')].filter(e=>e.offsetWidth).every(e=>e.complete&&e.naturalWidth>0));
  check('panel wraps '+label,await page.locator('.oe-panel').evaluate(e=>e.scrollWidth<=e.clientWidth+1));
  check('tabs fit without overlap '+label,await page.locator('.oe-tabs button').evaluateAll(es=>es.filter(e=>e.offsetWidth).every((e,i,a)=>i===0||e.getBoundingClientRect().left>=a[i-1].getBoundingClientRect().right-1)));
  check('all visible images loaded '+label,await page.locator('.oe-screen img').evaluateAll(es=>es.filter(e=>e.offsetWidth).every(e=>e.complete&&e.naturalWidth>0)));
  check('overflowing main view has a native scrollbar '+label,await page.evaluate(()=>{var l=screen.mBodyList,v=l.aciScrollBar('container');return v[0].scrollHeight<=v[0].clientHeight+1||l.aciScrollBar('vertical').is(':visible');}));
 }
 async function shot(n){await page.evaluate(async()=>{for(const el of document.querySelectorAll(".oe-tooltip")){if(!el.getClientRects().length)continue;const match=/url\("?([^")]+)"?\)/.exec(getComputedStyle(el).backgroundImage);if(match)await new Promise((resolve,reject)=>{const image=new Image();image.onload=resolve;image.onerror=reject;image.src=match[1];});}});await page.waitForFunction(()=>[...document.querySelectorAll('.oe-screen img')].filter(e=>e.offsetWidth).every(e=>e.complete&&e.naturalWidth>0));await page.screenshot({path:path.join(config.output,n+'.png')});}
 try{
  await page.goto(config.url);await page.waitForFunction(()=>window.ready);await page.evaluate(()=>document.fonts.ready);
  if(process.env.OE_SURFACE_ONLY==='1'){
   await page.setViewportSize({width:3840,height:2160});await page.evaluate(()=>{document.documentElement.style.fontSize='20px';screen.layout();});
   const priorRaw=fs.readFileSync(process.env.OE_BEFORE_CSS,'utf8');
   const prior=priorRaw.replace(/coui:\/\//g,config.url+'/')+'\n.oe-panel,.oe-confirm-panel{border:0;} .oe-frame{display:none;}';
   const oldStyle=await page.addStyleTag({content:prior});
   async function surface(){return page.evaluate(async()=>{
    var panel=document.querySelector('.oe-panel'),confirm=document.querySelector('.oe-confirm-panel'),s=getComputedStyle(document.querySelector('.oe-screen')),c=getComputedStyle(document.querySelector('.oe-confirm-shade'));
    var alpha=css=>css==='transparent'?0:css.startsWith('rgba')?Number(css.slice(css.lastIndexOf(',')+1,-1)):1;
    var style=getComputedStyle(panel),src=/url\(["']?([^"')]+)/.exec(style.backgroundImage),asset=null;
    if(src){var img=new Image();await new Promise((resolve,reject)=>{img.onload=resolve;img.onerror=reject;img.src=src[1];});asset={width:img.naturalWidth,height:img.naturalHeight};}
    var frames=[panel,confirm].filter(p=>p.offsetWidth).map(p=>({pieces:p.querySelectorAll('.oe-frame-piece').length,hidden:getComputedStyle(p.querySelector('.oe-frame')).display==='none',pointerEvents:getComputedStyle(p.querySelector('.oe-frame')).pointerEvents,art:[...p.querySelectorAll('.oe-frame-art')].every(i=>i.complete&&i.naturalWidth===600&&i.naturalHeight===300),fits:[...p.querySelectorAll('.oe-frame-piece')].every(e=>{var b=e.getBoundingClientRect(),q=p.getBoundingClientRect();return b.left>=q.left-.1&&b.top>=q.top-.1&&b.right<=q.right+.1&&b.bottom<=q.bottom+.1&&getComputedStyle(e).overflow==='hidden';})}));
    return {mainAlpha:alpha(s.backgroundColor),childAlpha:alpha(c.backgroundColor),combinedAlpha:1-(1-alpha(s.backgroundColor))*(1-alpha(c.backgroundColor)),mainBox:{width:panel.offsetWidth,height:panel.offsetHeight},mainTexture:asset,mainImage:style.backgroundImage,mainImageSize:style.backgroundSize,borderImage:style.borderImageSource,frames:frames,shadow:style.boxShadow,confirmShadow:getComputedStyle(confirm).boxShadow};
   });}
   await command('reset');await show('trade');await shot('surface-before-work-3840');metrics.surface={before:await surface(),beforeSourceCssSha256:require('crypto').createHash('sha256').update(priorRaw).digest('hex'),beforeRenderedCssSha256:require('crypto').createHash('sha256').update(prior).digest('hex')};
   await command('refit');await show('trade');await page.locator('[data-offer="2"]').click();await page.locator('[data-refit-role="Donor"]:enabled').first().click();await page.locator('[data-refit-role="Recipient"]:enabled').first().click();await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('surface-before-refit-3840');
   await oldStyle.evaluate(e=>e.remove());await page.evaluate(()=>screen.layout());metrics.surface.after=await surface();await shot('surface-after-refit-3840');
   check('nested modal does not compound native dimming',metrics.surface.after.mainAlpha<=.3001&&metrics.surface.after.childAlpha===0&&metrics.surface.after.combinedAlpha<=.3001);
   check('native frames use no extra black glow',metrics.surface.after.shadow==='none'&&metrics.surface.after.confirmShadow==='none');
   check('larger native wood uses no unsupported border image',metrics.surface.after.mainTexture.width===1024&&metrics.surface.after.mainTexture.height===768&&metrics.surface.after.borderImage==='none');
   check('native popup frames use eight loaded clipped images without blocking actions',metrics.surface.after.frames.length===2&&metrics.surface.after.frames.every(f=>f.pieces===8&&!f.hidden&&f.pointerEvents==='none'&&f.art&&f.fits));
   await page.keyboard.press('Escape');await command('reset');await show('trade');await shot('surface-after-work-3840');
   await fit('4K-surface');
   for(const size of [{w:1066,h:600,r:6.667},{w:1280,h:720,r:10},{w:640,h:480,r:20}]){
    await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.layout();},size.r);await fit('surface-'+size.w+'-'+size.r);await shot('surface-after-work-'+size.w+'-'+size.r);
    await command('refit');await show('trade');await page.locator('[data-offer="2"]').click();check('composed confirmation keeps content readable '+size.w,await page.locator('.oe-confirm-box').evaluate(e=>e.scrollWidth<=e.clientWidth+1));await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('surface-after-refit-'+size.w+'-'+size.r);check('native frame remains fitted after resize '+size.w,(await surface()).frames.every(f=>f.pieces===8&&!f.hidden&&f.pointerEvents==='none'&&f.art&&f.fits));await page.keyboard.press('Escape');await command('reset');await show('trade');
   }
   check('no browser or RPC errors',errors.length===0&&(await page.locator('#test-error').innerText())==='');return;
  }
  await require('./independent_critic_fixes.js').run({page,check,shot,command,show,metrics});
  if(process.env.OE_INDEPENDENT_ONLY==='1'){check('no focused browser or RPC errors',errors.length===0&&(await page.locator('#test-error').innerText())==='');return;}
  await require('./tooltip_bug_audit.js').run({page,check,shot,command,show});
  check('three terse tab labels',await page.locator('.oe-tabs button').allTextContents().then(a=>a.join('|')==='Goods|Work|Ledger'));
  check('new currency has one short label',await page.locator('.oe-balance span').innerText()==='3'&&await page.locator('.oe-balance-label').innerText()==='Tallies'&&await page.locator('.oe-balance img').count()===1);
  check('heading uses native Cinzel',await page.locator('.oe-head h1').evaluate(e=>getComputedStyle(e).fontFamily.includes('Cinzel-Bold')));
  check('item names retain readable native body type',await page.locator('.oe-offer h3').first().evaluate(e=>getComputedStyle(e).fontFamily.includes('FreeUniversal-Regular')));
  check('meeting expiry is visible and exact',await page.locator('.oe-meeting-expiry').innerText()==='Leaves day '+await page.evaluate(()=>lastResponse.View.Expires));
  check('review payouts are identified beside their actions',await page.locator('.oe-job-action > .oe-price .oe-reward-label').allTextContents().then(a=>a.length===2&&a.every(v=>v==='Reward:')));
  check('purchase costs are not labelled rewards',await page.locator('.oe-offer .oe-reward-label').count()===0);
  check('unavailable jobs have no dead cards',await page.locator('.oe-job').count()===2 && await page.locator('.oe-accept[data-job="verification"]').count()===0);
  check('no overview prose paragraphs',await page.locator('.oe-offer-copy p,.oe-job p,.oe-totals,.oe-motto,.oe-account-note').count()===0);
  check('offer inspection has an image and accessible name',await page.locator('.oe-offer').evaluateAll(es=>es.every(e=>e.getAttribute('role')==='button'&&e.getAttribute('tabindex')==='0'&&e.getAttribute('aria-label').indexOf('Inspect ')===0&&e.querySelector('img'))));
  metrics.currentWork=await counts(page);await shot('factor-work-1280');
  // Record density, but preserve useful explanations rather than impose a word quota.
  const h=page.locator('.oe-offer h3').first(),wallet=await money(),rpcs=await page.evaluate(()=>rpcCount);
  await page.locator('.oe-offer').first().hover();check('real hover reveals offer copy',await page.locator('.oe-tooltip').isVisible()&&(await page.locator('.oe-tooltip').innerText()).length>10);
  check('hover uses native parchment',await page.locator('.oe-tooltip').evaluate(e=>getComputedStyle(e).backgroundImage.includes('tooltip_315_bottom.png')&&getComputedStyle(e).color==='rgb(30, 30, 30)'));await shot('offer-tooltip-parchment-1280');
  await page.mouse.move(0,0);check('hover leaves no mutation',wallet===await money()&&rpcs===await page.evaluate(()=>rpcCount));
  await page.locator('[data-offer="0"]').click();check('inspect is read-only',wallet===await money()&&await page.locator('.oe-primary').isEnabled());check('inspection begins at the title',await page.locator('#oe-confirm-title').evaluate(e=>document.activeElement===e&&e.getBoundingClientRect().top>=e.parentElement.getBoundingClientRect().top));
  check('inspection title uses native Cinzel',await page.locator('#oe-confirm-title').evaluate(e=>getComputedStyle(e).fontFamily.includes('Cinzel-Bold')));
  await page.keyboard.press('Escape');check('cancel restores original focus',await page.evaluate(()=>document.activeElement.getAttribute('data-offer')==='0'));
  await page.locator('[data-offer="0"]').focus();await page.keyboard.press('Enter');check('whole-card Enter opens inspection',await page.locator('.oe-confirm-shade').isVisible());await page.keyboard.press('Escape');await page.locator('[data-offer="0"]').focus();await page.keyboard.press('Space');check('whole-card Space opens inspection',await page.locator('.oe-confirm-shade').isVisible());await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.Balance===2);await settled();
  check('purchase removes sold action without duplicate payment',await page.locator('[data-offer="0"]').count()===0&&await page.evaluate(()=>lastResponse.View.Spent===1));
  const duplicate=await command('purchase',Object.assign(await page.evaluate(()=>screen.request()),{Index:0}));check('sold offer cannot pay twice',!duplicate.Result.OK&&duplicate.View.Balance===2);
  const balance=page.locator('.oe-balance');
  async function checkBalance(amount,unit){
   check('completed payments display '+amount+' '+unit,
    await balance.locator('span').innerText()===String(amount)&&await balance.locator('.oe-balance-label').innerText()===unit);
  }
  await checkBalance(2,'Tallies');
  for(const [amount,unit] of [[1,'Tally'],[0,'Tallies']]){
   if(amount===0){await command('next');await show('trade');}
   await page.locator('[data-offer="2"]').click();
   await page.locator('.oe-primary').click();
   await page.waitForFunction(n=>lastResponse.View.Balance===n,amount);await settled();
   await checkBalance(amount,unit);
  }
  await shot('balance-after-final-payment');
  await command('reset');await command('full');await show('trade');await page.locator('[data-offer="2"]').click();check('full stash can inspect but not buy',await page.locator('.oe-primary').isDisabled()&&(await page.locator('.oe-confirm-reason').innerText()).length>0);await page.keyboard.press('Escape');
  await page.locator('.oe-accept[data-job="dispatch"]').click();const terms=await page.locator('.oe-confirm-box').innerText();
  check('short terms preserve destination reward deadline and failure',terms.includes('Hohen')&&terms.includes('1 Tally')&&terms.includes('deadline day')&&terms.includes('hostile')&&terms.includes('one job per visit'));
  await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');await settled();
  check('active job shows route and deadline',await page.locator('.oe-route').innerText()==='Hohen'&&(await page.locator('.oe-deadline').innerText()).startsWith('Before day '));
  check('active payout is an explicit reward',await page.locator('.oe-active-job .oe-reward-label').innerText()==='Reward:'&&await page.locator('.oe-active-job .oe-price').getAttribute('aria-label')==='Reward: 1 Tally');
  await command('wrongtown');check('wrong town pays nothing',await page.evaluate(()=>lastResponse.View.Balance===3));
  await command('deliver');check('dispatch pays once',await page.evaluate(()=>lastResponse.View.Balance===4&&lastResponse.View.JobStatus==='won'));await command('deliver');check('duplicate handover pays nothing',await page.evaluate(()=>lastResponse.View.Balance===4));
  await page.locator('#oe-account-tab').click();check('ledger hides total-earned metadata',await page.locator('.oe-totals,.oe-account-note,.oe-voice').count()===0);check('claims drawer begins closed',await page.locator('.oe-claims').evaluate(e=>!e.open));
  await page.locator('.oe-claims summary').click();await repaint();check('claims stays open with focus after same-visit refresh',await page.locator('.oe-claims').evaluate(e=>e.open&&document.activeElement===e.querySelector('summary')));await page.locator('.oe-claims summary').click();
  await page.locator('.oe-obligation').hover();check('result lives on hover',(await page.locator('.oe-tooltip').innerText()).includes('Completed'));await page.mouse.move(0,0);await shot('ledger-1280');
  await command('reset');await show('trade');await page.locator('.oe-accept[data-job="recovery"]').click();await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');await settled();await page.locator('.oe-abandon').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='abandoned');await settled();await page.locator('#oe-account-tab').click();
  check('closure uses one status without implying an outstanding debt',await page.locator('.oe-obligation > span').last().innerText()==='Abandoned'&&await page.locator('.oe-unpaid,.oe-status-separator').count()===0&&await page.evaluate(()=>lastResponse.View.Balance===3));await page.locator('.oe-obligation').hover();check('unpaid exact result remains available',(await page.locator('.oe-tooltip').innerText()).includes('No Tallies were paid.'));await page.mouse.move(0,0);
  await command('reset');await command('verification');await show('trade');await page.locator('.oe-accept[data-job="verification"]').click();
  check('field report inspection names camp original town and deferred reward',(await page.locator('.oe-confirm-box').innerText()).includes('Old Watch Camp')&&(await page.locator('.oe-confirm-box').innerText()).includes('Feld')&&(await page.locator('.oe-confirm-box').innerText()).includes('Scouting alone pays nothing'));
  await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');await settled();check('field report observe stage is visible',await page.locator('.oe-route').innerText()==='Old Watch Camp');
  await command('verifysee');check('field report directs return and remains unpaid',await page.locator('.oe-route').innerText()==='Feld'&&await page.evaluate(()=>lastResponse.View.Balance===3));
  await command('verifyreturn');check('field report pays once on confirmed return',await page.evaluate(()=>lastResponse.View.Balance===5&&lastResponse.View.JobStatus==='won'));await command('verifyreturn');check('duplicate field report cannot pay twice',await page.evaluate(()=>lastResponse.View.Balance===5));
  for(const broker of [0,1])for(const size of [{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:800,h:600,r:16},{w:640,h:480,r:20}])for(const chosenPlan of ['carry','onward']){
   const label=[broker,size.w,size.h,size.r,chosenPlan].join('-');await page.setViewportSize({width:size.w,height:size.h});await command('reset');if(broker)await command('next');await command('collectionquote');await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(lastResponse.View);screen.selectTab('trade');},size.r);await page.waitForTimeout(60);
   await fit(label);await shot('work-'+label);const before=await money(),stage=await page.evaluate(()=>JSON.stringify(lastResponse.View.Thread));
   await page.locator('.oe-thread summary').click();check('opening dialogue does not progress '+label,stage===await page.evaluate(()=>JSON.stringify(lastResponse.View.Thread))&&before===await money());
   check('conversation owns the view '+label,await page.locator('.oe-offer:visible,.oe-job:visible').count()===0);check('full authored dialogue is retained '+label,await page.locator('.oe-thread > p').first().innerText()===await page.evaluate(()=>lastResponse.View.Thread.Prompt));check('available conversation has no wait warning '+label,await page.locator('.oe-thread-wait').count()===0);await page.locator('.oe-thread').scrollIntoViewIfNeeded();await shot('conversation-'+label);
   await page.locator('.oe-thread-choice').first().click();await page.waitForFunction(()=>lastResponse.View.Thread.Stage==='claim');await settled();check('ACK progresses once without payment '+label,before===await money()&&await page.evaluate(()=>!lastResponse.View.Thread.CanAdvance&&lastResponse.View.JobAvailable));
   check('same-meeting refusal explains when to continue '+label,await page.locator('.oe-thread-wait').innerText()==='Continue this conversation when this broker next visits.'&&await page.locator('.oe-thread-choice').first().isDisabled());check('waiting keeps the full dilemma '+label,await page.locator('.oe-thread > p').first().innerText()===await page.evaluate(()=>lastResponse.View.Thread.Prompt));await shot('conversation-wait-'+label);
   if(await page.locator('.oe-thread').evaluate(e=>e.open)) await page.locator('.oe-thread summary').click();
   for(const plan of ['onward','carry']){await page.locator('.oe-accept[data-plan="'+plan+'"]').focus();await repaint();check('collection refresh retains exact '+plan+' plan '+label,await page.evaluate(p=>document.activeElement.getAttribute('data-plan')===p,plan));check('collection '+plan+' payout is a reward '+label,await page.locator('.oe-accept[data-plan="'+plan+'"]').locator('..').locator('.oe-reward-label').innerText()==='Reward:');}
   await page.locator('.oe-accept[data-plan="'+chosenPlan+'"]').click();const c=await page.locator('.oe-confirm-box').innerText();check('selected plan terms remain exact '+label,c.includes('Hohen')&&c.includes('Feld')&&c.includes('Finish before day')&&(chosenPlan==='carry'?c.includes('one free inventory slot')&&c.includes('2 Tallies')&&c.includes('You are paid on return, not at pickup'):c.includes('1 Tally')&&c.includes('You carry no case and need no free inventory slot')));check('terms and actions remain inside a bounded frame '+label,await page.evaluate(()=>{var panel=screen.mConfirmPanel[0].getBoundingClientRect(),pad=parseFloat(screen.mConfirmPanel.css('padding-bottom'));return panel.height<=window.innerHeight*.84+1&&screen.mConfirmActions.find('button').toArray().every(e=>{var b=e.getBoundingClientRect();return b.top>=panel.top&&b.bottom<=panel.bottom-pad+1;});}));await shot(chosenPlan+'-terms-'+label);
   await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');await settled();
   const pickupAction=chosenPlan==='carry'?'Collect in Hohen':'Go to Hohen';
   check('selected plan names the next action '+label,await page.locator('.oe-route').innerText()===pickupAction);check('selected plan retains exact production reward '+label,await page.evaluate(plan=>lastResponse.View.JobReward===(plan==='carry'?2:1)&&lastResponse.View.CollectPlan===plan,chosenPlan));await fit('pickup-'+label);await shot('collection-'+(chosenPlan==='carry'?'pickup':'onward')+'-'+label);
   if(chosenPlan==='carry'){
    await command('collectioncarried');
    // A later native stage refresh has no old acceptance notice. Remove only
    // that transient frontend message from this CLI transition's screenshot.
    await page.evaluate(()=>screen.mStatus.text(''));
    check('carried stage names the return action '+label,await page.locator('.oe-route').innerText()==='Return to Feld');check('return tooltip uses production handover rules '+label,await page.evaluate(()=>screen.mData.JobTerms.indexOf('Return the sealed case to Feld')===0&&screen.mData.JobTerms.indexOf('receive 2 Tallies automatically')>=0));await fit('carried-'+label);await shot('collection-return-'+label);
   }
   await page.locator('#oe-account-tab').click();check('ledger retains the next action and deadline '+label,(await page.locator('.oe-ledger-route').innerText()).startsWith((chosenPlan==='carry'?'Return to Feld':pickupAction)+'. Before day '));const saved=await page.locator('.oe-obligation').getAttribute('data-oe-tip');await command('expire');await command('reload');check('expiry and reload retain accepted handover '+label,await page.locator('.oe-obligation').getAttribute('data-oe-tip')===saved&&before===await money());
  }
  await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');await command('refit');await show('trade');await page.locator('[data-offer="2"]').click();
  check('refit starts with one selection prompt',await page.locator('.oe-refit-preview').innerText()==='Choose both armors.'&&await page.locator('.oe-confirm-reason').innerText()===''&&await page.locator('.oe-primary').isDisabled());
  await page.locator('[data-refit-role="Donor"]:enabled').first().click();await page.locator('[data-refit-role="Recipient"]:enabled').first().click();
  check('refit shows only changed fatigue values',await page.locator('.oe-refit-delta').count()===2&&await page.locator('.oe-refit-delta img').count()===2&&await page.locator('.oe-refit-delta img').evaluateAll(es=>es.every(e=>e.src.endsWith('/fatigue.png'))));check('refit uses a named cost without duplicate introduction',(await page.locator('.oe-confirm-content > p').first().innerText()).replace(/\s+/g,' ')==='Cost: 1 Tally'&&await page.locator('.oe-confirm-box .oe-native-details').isHidden());await page.locator('.oe-refit-terms').focus();check('refit terms remain on hover or keyboard focus',(await page.locator('.oe-tooltip').innerText()).includes('Fully repaired stash armors; bare recipient. Both stay yours. Once per visit.'));const refitMoney=await money();
  for(const size of [{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:640,h:480,r:20}]){
   const label=[size.w,size.h,size.r].join('-');await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.layout();screen.mConfirmation.find('.oe-confirm-box').scrollTop(0);screen.mTooltip.hide();},size.r);await page.mouse.move(0,0);check('refit has no horizontal overflow '+label,await page.locator('.oe-confirm-box').evaluate(e=>e.scrollWidth<=e.clientWidth+1));check('refit keeps transparent native choices '+label,await page.locator('.oe-refit-piece').evaluateAll(es=>es.every(e=>getComputedStyle(e).backgroundColor==='rgba(0, 0, 0, 0)'&&getComputedStyle(e).backgroundImage==='none')));check('refit reveals armor art before scrolling '+label,await page.locator('.oe-refit-art').first().evaluate(e=>e.getBoundingClientRect().bottom<e.closest('.oe-confirm-box').getBoundingClientRect().bottom-4));await shot('refit-'+label);await page.locator('.oe-primary').scrollIntoViewIfNeeded();check('refit action remains inside its bounded frame '+label,await page.locator('.oe-primary').evaluate(e=>{const a=e.getBoundingClientRect(),b=e.closest('.oe-confirm-panel').getBoundingClientRect(),pad=parseFloat(getComputedStyle(e.closest('.oe-confirm-panel')).paddingBottom);return a.top>=b.top-1&&a.bottom<=b.bottom-pad+1;}));
   check('overflowing confirmation has a native scrollbar '+label,await page.evaluate(()=>{var l=screen.mConfirmList,v=l.aciScrollBar('container');return v[0].scrollHeight<=v[0].clientHeight+1||l.aciScrollBar('vertical').is(':visible');}));
   check('overflowing confirmation wheel moves its viewport '+label,await page.evaluate(()=>{var l=screen.mConfirmList,v=l.aciScrollBar('container');if(v[0].scrollHeight<=v[0].clientHeight+1)return true;l.trigger('scroll',{top:0});l.trigger('mousewheel',[-1]);return v.scrollTop()>0;}));
  }
  await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.Spent===1);await settled();check('refit transaction unchanged',refitMoney!==await money()&&await page.evaluate(()=>lastResponse.View.Balance===2));await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
  await command('refitcrowded');await show('trade');await page.locator('[data-offer="2"]').click();
  check('both crowded armor pickers have native unframed scrollbars',await page.locator('.oe-refit-native-list').evaluateAll(es=>es.length===2&&es.every(e=>{var l=$(e),v=l.aciScrollBar('container');return !l.hasClass('has-frame')&&v[0].scrollHeight>v[0].clientHeight&&l.aciScrollBar('vertical').is(':visible');})));
  check('native wheel moves the donor viewport',await page.evaluate(()=>{var l=$('.oe-refit-native-list').first(),v=l.aciScrollBar('container');l.trigger('mousewheel',[-1]);return v.scrollTop()>0;}));
  check('native track scroll reaches the requested donor row',await page.evaluate(()=>{var l=$('.oe-refit-native-list').first();l.trigger('scroll',{top:100});return Math.abs(l.aciScrollBar('container').scrollTop()-100)<=1;}));
  const donorTop=await page.locator('.oe-refit-list').first().evaluate(e=>e.scrollTop);
  await page.evaluate(()=>{window.oldOERefitLists=$('.oe-refit-native-list');$('.oe-refit-piece[data-refit-role="Recipient"]:enabled').first().trigger('click');});
  check('recipient choice retains independent donor position',await page.locator('.oe-refit-list').first().evaluate((e,t)=>Math.abs(e.scrollTop-t)<=1,donorTop));
  check('selector redraw destroys previous native widgets',await page.evaluate(()=>oldOERefitLists.toArray().every(e=>!$(e).aciScrollBar('skinned')&&!$.contains(document.documentElement,e))));
  await shot('refit-native-scrollbars-1280');
  await page.evaluate(()=>{window.oldOERefitLists=$('.oe-refit-native-list');screen.cancel();});
  check('cancel releases both native widgets and wheel handlers',await page.evaluate(()=>oldOERefitLists.toArray().every(e=>!$(e).aciScrollBar('skinned')&&!$.contains(document.documentElement,e)&&Object.keys($._data(e,'events')||{}).every(k=>($._data(e,'events')[k]||[]).every(h=>h.namespace!=='oe-scroll')))));
  await command('reports');await show('account');await page.locator('.oe-claims summary').click();check('claims override native black table styling',await page.locator('.oe-receipts td').evaluateAll(es=>es.length>0&&es.every(e=>getComputedStyle(e).color==='rgb(223, 209, 177)')));await page.locator('.oe-claims summary').click();await shot('reports-1280');
  for(const size of [{w:1280,h:720,r:18},{w:640,h:480,r:20}]){const label=[size.w,size.h,size.r].join('-');await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.layout();},size.r);await fit('ledger-'+label);await page.locator('.oe-claims summary').click();check('ledger claims wrap within the body '+label,await page.locator('.oe-body').evaluate(e=>e.scrollWidth<=e.clientWidth+1));await shot('ledger-'+label);await page.locator('.oe-claims summary').click();}
  // Explicit detached public stock rows test layout/identity; not backend stock delivery evidence.
  await command('reset');await page.evaluate(()=>{
   window.publicStock=JSON.parse(JSON.stringify(lastResponse.View));
   publicStock.Goods=['narrowblade','blackwood_bow','mail_gussets','stillhand_draught','close_cast_net','rivet_hammer'].map((id,i)=>({Channel:'goods',Index:i,Kind:'item',Name:id.replace(/_/g,' '),Icon:'ui/items/old_exchange/'+id+'_70x70.png',Price:3,Status:'open',Text:'',Details:'Exact saved equipment.',Slots:1,Reason:'',CanBuy:true,CanInspect:true}));
   window.reservedOrder={Channel:'order',Index:'mod_example:sealed_compass',Kind:'item',Name:'Sealed Compass',Icon:'ui/items/misc/inventory_ledger_item.png',Price:0,Status:'open',Text:'Reserved for the company.',Details:'A sealed case.',Slots:1,Reason:'',CanBuy:true,CanInspect:true};publicStock.Orders=[];
   screen.show(publicStock);window.stockRequests=[];SQ.call=function(h,m,d){if(m==='onPurchase')stockRequests.push(d);};
  });
  for(const size of [{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:640,h:480,r:20}]){
   const label=[size.w,size.h,size.r].join('-');await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(publicStock);},size.r);await page.waitForTimeout(60);await fit('goods-'+label);check('first goods image is visible before scrolling '+label,await page.locator('.oe-goods-offers .oe-item').first().evaluate(e=>e.getBoundingClientRect().bottom<document.querySelector('.oe-body').getBoundingClientRect().bottom-4));check('six items in one visual table '+label,await page.locator('.oe-goods-offers .oe-offer').count()===6&&await page.locator('.oe-pages').isHidden());await shot('goods-'+label);
  }
  await page.locator('[data-stock-row="2"]').focus();await repaint();check('stock refresh retains the exact item card',await page.evaluate(()=>document.activeElement.getAttribute('data-stock-channel')==='goods'&&document.activeElement.getAttribute('data-stock-row')==='2'));
  await page.locator('[data-stock-row="2"]').click();check('item inspection names the cost without consignment boilerplate',await page.locator('.oe-confirm-content > p').first().innerText()==='Cost: 3 Tallies.');await page.keyboard.press('Escape');
  await page.evaluate(()=>{publicStock.Orders=[reservedOrder];screen.show(publicStock);});await page.locator('[data-stock-channel="order"]').focus();await repaint();check('reserved claim focus retains its string identity',await page.evaluate(()=>document.activeElement.getAttribute('data-stock-row')==='mod_example:sealed_compass'));
  await page.evaluate(()=>{const moved=JSON.parse(JSON.stringify(screen.mData));moved.Visit++;screen.render(moved);});check('stock focus does not cross visit identities',await page.evaluate(()=>document.activeElement===screen.mContainer[0]));
  await page.evaluate(()=>{publicStock.Orders=[reservedOrder];screen.show(publicStock);});await page.locator('[data-stock-channel="order"]').click();await page.locator('.oe-primary').click();check('string order identity remains exact',await page.evaluate(()=>stockRequests[0].Channel==='order'&&stockRequests[0].Index==='mod_example:sealed_compass'&&!('Price'in stockRequests[0])));
  await page.evaluate(()=>{var d=JSON.parse(JSON.stringify(screen.mData));d.Thread.Closed=false;d.Thread.CanAdvance=false;d.Blocked=true;screen.render(d);});check('blocked account does not promise next-meeting continuation',await page.locator('.oe-thread-wait').count()===0);
  await page.evaluate(()=>{var d=JSON.parse(JSON.stringify(screen.mData));d.Blocked=false;d.Thread.Closed=true;screen.render(d);});check('closed conversation does not promise more stages',await page.locator('.oe-thread-wait').count()===0);
  await require('./final_ui_critic.js').run({page,check,shot,command,show,metrics});
  check('no browser or RPC errors',errors.length===0&&(await page.locator('#test-error').innerText())==='');
  await page.evaluate(()=>{window.oldOEFrames=screen.mBodyList.add(screen.mConfirmList);screen.destroyDIV();});check('screen destruction releases native frame widgets and wheel handlers',await page.evaluate(()=>oldOEFrames.toArray().every(e=>!$(e).aciScrollBar('skinned')&&!$.contains(document.documentElement,e)&&Object.keys($._data(e,'events')||{}).every(k=>($._data(e,'events')[k]||[]).every(h=>h.namespace!=='oe-scroll')))));
  console.log('MINIMAL UI 010 PASS '+checks.length+' checks '+JSON.stringify(metrics));
 }finally{fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,errors,metrics,coverage:['goods','permissions','field_report','bonded','threads','refit','ledger','scaled_layout'],game_launched:false,native_gameplay_tested:false,fixtures:['CLI town/case projections','detached public stock layout rows']},null,2));await browser.close();}
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
