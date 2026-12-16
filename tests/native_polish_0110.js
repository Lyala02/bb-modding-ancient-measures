/* Actual quoted terms, production UI/native lists/assets; engine and RPC are CLI fixtures. */
'use strict';
const fs=require('fs'),path=require('path'),assert=require('assert');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const checks=[],errors=[],metrics={};
function check(name,value){assert.ok(value,name);checks.push(name);}
(async()=>{
 const browser=await chromium.launch({executablePath:config.browser,headless:true});
 const page=await browser.newPage({viewport:{width:800,height:600}});
 page.on('pageerror',e=>errors.push(e.stack));page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 async function command(name){return page.evaluate(async n=>{const r=await rpc(n);screen.refresh(r.View);return r;},name);}
 async function geometry(){return page.evaluate(()=>{var v=screen.mConfirmList.aciScrollBar('container')[0],r=screen.mConfirmText[0].getBoundingClientRect(),b=v.getBoundingClientRect();return {top:v.scrollTop,height:v.clientHeight,scroll:v.scrollHeight,termsBottom:r.bottom,viewportBottom:b.bottom,focus:document.activeElement.outerHTML};});}
 async function localKey(key,modifiers){return page.evaluate(args=>{var event=$.Event('keydown',Object.assign({keyCode:args[0]},args[1]));$(document).trigger(event);return event.isDefaultPrevented();},[key,modifiers||{}]);}
 try {
  await page.goto(config.url);await page.waitForFunction(()=>window.ready);await page.evaluate(()=>document.fonts.ready);
  await command('collectionquote');await page.evaluate(()=>{screen.show(lastResponse.View);screen.selectTab('trade');document.documentElement.style.fontSize='16px';screen.layout();});
  await page.locator('.oe-thread summary').click();await page.locator('.oe-thread-choice').first().click();await page.waitForFunction(()=>lastResponse.View.Thread.Stage==='claim'&&!screen.mBusy);
  await page.locator('.oe-thread summary').click();await page.locator('.oe-accept[data-plan="carry"]').click();await page.mouse.move(0,0);
  const rpcBefore=await page.evaluate(()=>rpcCount),rawBefore=fs.readFileSync(path.join(config.output,'state.txt'),'utf8');
  metrics.before=await geometry();
  check('actual Carry back terms overflow at 800x600/rem16',metrics.before.scroll>metrics.before.height+1&&metrics.before.top===0);
  check('terms initially own heading focus',await page.evaluate(()=>document.activeElement===screen.mConfirmation.find('h2')[0]));
  const originalText=await page.locator('.oe-confirm-content').innerText();
  check('complete terms retain deadline and final failure line',originalText.includes('Finish before day ')&&originalText.includes('Failure pays nothing.'));
  await page.keyboard.press('PageDown');metrics.pageDown=await geometry();check('PageDown advances the existing native viewport',metrics.pageDown.top>0);
  await page.keyboard.press('End');metrics.end=await geometry();
  check('End reveals the last failure line',metrics.end.top+metrics.end.height>=metrics.end.scroll-2&&metrics.end.termsBottom<=metrics.end.viewportBottom+1);
  // Native refresh calls layout even when the authoritative view is unchanged.
  // Width remeasurement must not clamp the user's current reading position.
  for(let i=0;i<3;i++){
   await page.evaluate(()=>screen.refresh(lastResponse.View));
   await page.waitForTimeout(80);
   const afterRefresh=await geometry();
   check('unchanged refresh preserves End and final failure line '+i,Math.abs(afterRefresh.top-metrics.end.top)<=1&&afterRefresh.termsBottom<=afterRefresh.viewportBottom+1);
  }

  await page.screenshot({path:path.join(config.output,'terms-end.png')});
  await page.keyboard.press('PageUp');check('PageUp moves back through the terms',(await geometry()).top<metrics.end.top);
  await page.keyboard.press('Home');check('Home returns to the start',(await geometry()).top===0);
  for(const modifier of ['ctrlKey','altKey','metaKey','shiftKey']) {
   check('modified reading key retains native ownership '+modifier,!(await localKey(35,{[modifier]:true}))&&(await geometry()).top===0);
  }
  await page.evaluate(()=>screen.mContainer.focus());check('focus outside confirmation does not consume End',!(await localKey(35))&&(await geometry()).top===0);
  await page.evaluate(()=>screen.mConfirmation.find('h2').focus());await page.keyboard.press('Tab');
  check('Tab from heading enters Back first',await page.evaluate(()=>document.activeElement===screen.mCancel[0]));
  await page.keyboard.press('End');check('focused Back reads terms without moving focus',await page.evaluate(()=>document.activeElement===screen.mCancel[0])&&(await geometry()).top>0);
  await page.keyboard.press('Tab');check('Tab reaches Accept second',await page.evaluate(()=>document.activeElement===screen.mCommit[0]));
  await page.keyboard.press('Home');check('focused Accept can return to the first line without committing',(await geometry()).top===0&&await page.evaluate(()=>document.activeElement===screen.mCommit[0]));
  await page.keyboard.press('Tab');check('Tab wraps Accept to Back',await page.evaluate(()=>document.activeElement===screen.mCancel[0]));
  await page.keyboard.press('Shift+Tab');check('Shift+Tab wraps Back to Accept',await page.evaluate(()=>document.activeElement===screen.mCommit[0]));
  check('Back and Accept stay visible outside scrolling content',await page.locator('.oe-confirm-actions button').evaluateAll(es=>es.length===2&&es.every(e=>{const a=e.getBoundingClientRect(),p=e.closest('.oe-confirm-panel').getBoundingClientRect();return a.top>=p.top&&a.bottom<=p.bottom&&!e.closest('.oe-confirm-box');})));
  // A focused help owner inside the dialog must retain first refusal of reading keys.
  await page.evaluate(()=>{screen.tip(screen.mCancel,screen.mConfirmText.text());screen.mCancel.focus();screen.showTip(screen.mCancel);screen.mConfirmList.trigger('scroll',{top:0});});
  const tipOverflow=await page.locator('.oe-tooltip').evaluate(e=>e.scrollHeight>e.clientHeight+1);
  check('actual terms also provide overflowing focused help',tipOverflow);
  await page.keyboard.press('End');check('focused tooltip has precedence over confirmation scrolling',await page.locator('.oe-tooltip').evaluate(e=>e.scrollTop+e.clientHeight>=e.scrollHeight-2)&&(await geometry()).top===0);
  await page.keyboard.press('Home');check('tooltip Home still works',await page.locator('.oe-tooltip').evaluate(e=>e.scrollTop===0));
  await page.evaluate(()=>{screen.mCancel.removeAttr('data-oe-tip');screen.mTooltip.hide();screen.mConfirmation.find('h2').focus();screen.mConfirmList.trigger('mousewheel',[-1]);});
  check('native wheel remains available',(await geometry()).top>0);
  check('reading never changes quoted terms',await page.locator('.oe-confirm-content').innerText()===originalText);
  await page.keyboard.press('Escape');check('Escape cancels and restores the original Carry back action',await page.locator('.oe-confirm-shade').isHidden()&&await page.evaluate(()=>document.activeElement.getAttribute('data-plan')==='carry'));
  await page.keyboard.press('Enter');check('Enter opens the focused existing review',await page.locator('.oe-confirm-shade').isVisible());
  await page.keyboard.press('Tab');await page.keyboard.press('Space');check('Space on Back cancels normally',await page.locator('.oe-confirm-shade').isHidden());
  await page.keyboard.press('Enter');await page.keyboard.press('Tab');await page.keyboard.press('Enter');check('Enter on Back cancels normally',await page.locator('.oe-confirm-shade').isHidden());
  check('reading/cancel controls issue no acceptance or purchase RPC',await page.evaluate(n=>rpcCount===n,rpcBefore)&&fs.readFileSync(path.join(config.output,'state.txt'),'utf8')===rawBefore);
  // Short terms and nested refit selectors keep their existing keyboard ownership.
  await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>{document.documentElement.style.fontSize='10px';screen.layout();});
  await page.locator('.oe-accept[data-plan="carry"]').click();check('short confirmation is not made scrollable',(await geometry()).scroll<=(await geometry()).height+1);
  check('short confirmation does not consume reading keys',!(await localKey(35)));await page.keyboard.press('Escape');
  await command('refitcrowded');await page.evaluate(()=>{screen.show(lastResponse.View);screen.selectTab('trade');});await page.locator('[data-offer="2"]').click();
  await page.locator('[data-refit-role="Donor"]:enabled').first().focus();
  await page.evaluate(()=>{screen.mTooltip.hide();screen.mConfirmList.trigger('scroll',{top:0});});
  check('nested native refit selector retains End ownership',!(await localKey(35))&&(await geometry()).top===0);
  await page.keyboard.press('Escape');
  check('browser and RPC remain error free',errors.length===0&&(await page.locator('#test-error').innerText())==='');
  console.log('RELEASE POLISH0109 UI PASS '+checks.length+' checks');
 } finally {
  fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,errors,metrics,game_launched:false,native_gameplay_tested:false,fixtures:['CLI campaign/town/case projections','focused native help owner for tooltip precedence']},null,2));
  await browser.close();
 }
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
