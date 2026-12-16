/* Production UI/core/controller; native visibility, marker and town presentation
 * are explicit browser CLI edges, independently exercised in release_07.nut. */
'use strict';
const fs=require('fs'),path=require('path');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const checks=[],failures=[],errors=[];
function check(n,v){checks.push(n);if(!v){failures.push(n);console.log('FIELD REPORT07 FAIL '+n);}}
(async()=>{
 const browser=await chromium.launch({executablePath:config.browser,headless:true});
 const page=await browser.newPage();page.on('pageerror',e=>errors.push(e.stack));page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 async function command(n){return page.evaluate(async n=>{const r=await rpc(n);screen.refresh(r.View);return r;},n);}
 async function fits(selector){return page.locator(selector).evaluate(el=>{
  const box=document.querySelector('.oe-panel'),r=document.createRange();r.selectNodeContents(el);
  const lines=[...r.getClientRects()].filter(x=>x.width>0&&x.height>0),bounds=box.getBoundingClientRect();
  const wraps=el.scrollWidth<=el.clientWidth+1&&lines.every(x=>x.left>=bounds.left-1&&x.right<=bounds.right+1);
  if(lines.length)box.scrollTop+=lines[lines.length-1].bottom-bounds.bottom+10;
  const last=[...r.getClientRects()].filter(x=>x.width>0&&x.height>0).pop();return wraps&&last&&last.bottom<=bounds.bottom+1&&last.top>=bounds.top-1;
 });}
 try{
  await page.goto(config.url);await page.waitForFunction(()=>window.ready===true);await page.evaluate(()=>document.fonts.ready);
  for(const size of [{w:1280,h:720,r:10},{w:640,h:480,r:20}]){
   const label=size.w+'x'+size.h+'-'+size.r;await page.setViewportSize({width:size.w,height:size.h});await command('reset');await command('verification');
   await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(lastResponse.View);screen.selectTab('trade');},size.r);
   const card=page.locator('.oe-job').nth(2),accept=card.locator('.oe-accept');
   check('third finite quote '+label,await card.locator('h3').innerText()==='Dated Field Report'&&await accept.isEnabled());
   const terms=await card.locator('p').innerText();
   check('two stages and original contact/reward explained '+label,terms.includes('Old Watch Camp')&&terms.includes('Feld')&&terms.includes('Observation alone pays nothing')&&terms.includes('2 Tallies'));
   await card.locator('p').evaluate(e=>e.setAttribute('data-field-terms','yes'));check('whole terms wrap/reachable '+label,await fits('[data-field-terms]'));
   await accept.click();check('actual native confirmation names two stages '+label,(await page.locator('.oe-confirm-box').innerText()).includes('Dated Field Report'));
   const rawRevision=await page.evaluate(()=>lastResponse.View.Revision);await page.locator('.oe-confirm-actions button:not(.oe-primary)').click();
   check('declining review consumes no opportunity '+label,await page.evaluate(r=>lastResponse.View.Revision===r&&lastResponse.View.JobStatus==='none',rawRevision));
   await accept.click();await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');
   await page.locator('#oe-account-tab').click();check('observe stage is explicit '+label,(await page.locator('.oe-obligation').innerText()).includes('See Old Watch Camp')&&await page.evaluate(()=>lastResponse.View.JobStage==='observe'&&lastResponse.View.Balance===3));
   await page.screenshot({path:path.join(config.output,'observe-'+label+'.png')});
   await command('reload');check('same-build reload retains observe stage '+label,await page.evaluate(()=>lastResponse.View.JobStage==='observe'&&lastResponse.View.JobName==='Dated Field Report'));
   await command('verifysee');check('occupied proof directs return without payment '+label,(await page.locator('.oe-obligation').innerText()).includes('Seen occupied on day 13. Enter Feld')&&await page.evaluate(()=>lastResponse.View.JobStage==='return'&&lastResponse.View.Balance===3));
   check('whole return text wraps/reachable '+label,await fits('.oe-obligation'));await page.screenshot({path:path.join(config.output,'return-'+label+'.png')});
   await command('verifyreturn');check('confirmed return pays actual core once '+label,await page.evaluate(()=>lastResponse.View.JobStatus==='won'&&lastResponse.View.Balance===5&&lastResponse.View.Receipts[0].Amount===2));
   check('whole completed dated result readable '+label,(await page.locator('.oe-obligation').innerText()).includes('marks when the camp was seen occupied')&&await fits('.oe-obligation'));
   await page.screenshot({path:path.join(config.output,'completed-'+label+'.png')});await command('verifyreturn');check('duplicate return cannot add another reward '+label,await page.evaluate(()=>lastResponse.View.Balance===5));
   await command('reset');await command('verification');await page.evaluate(()=>{screen.show(lastResponse.View);screen.selectTab('trade');});await page.locator('.oe-accept[data-job="verification"]').click();
   await command('destinationgone');check('changed camp disables still-open confirmation '+label,await page.locator('.oe-primary').isDisabled());await page.locator('.oe-confirm-actions button:not(.oe-primary)').click();
   check('changed opening does not accept a job '+label,await page.evaluate(()=>lastResponse.View.JobStatus==='none'));
   await command('reset');await command('verification');await page.evaluate(()=>{screen.show(lastResponse.View);screen.selectTab('trade');});await page.locator('.oe-accept[data-job="verification"]').click();await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');
   await command('verifyexpire');await page.locator('#oe-account-tab').click();check('expired field report remains unpaid and readable '+label,await page.evaluate(()=>lastResponse.View.JobStatus==='expired'&&lastResponse.View.Balance===3)&&(await page.locator('.oe-obligation').innerText()).includes('no Tallies are due'));
   const expiredCopy=await page.locator('.oe-obligation').innerText();check('expired report retains its single original unpaid sentence '+label,expiredCopy.split('no Tallies are due').length===2&&!expiredCopy.includes('No Tallies were paid.'));
   await page.screenshot({path:path.join(config.output,'expired-'+label+'.png')});
   for(const broker of ['The Factor','The Wayfinder']){
    await command('reset');if(broker==='The Wayfinder')await command('next');await command('verification');
    await page.evaluate(()=>{screen.show(lastResponse.View);screen.selectTab('trade');});
    const quote=await page.locator('.oe-job').nth(2).locator('p').innerText();
    check('report briefing fits actual broker '+broker+' '+label,await page.evaluate(b=>lastResponse.View.Broker===b,broker)&&quote.includes("the broker's contact in the original town")&&!/\b(?:he|his)\b/.test(quote));
    await page.locator('.oe-accept[data-job="verification"]').click();await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');
    await page.locator('.oe-abandon').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='abandoned');await page.locator('#oe-account-tab').click();
    const result=await page.locator('.oe-obligation').innerText();
    check('abandoned report retains its single original unpaid sentence '+broker+' '+label,result.split('no Tallies are due').length===2&&!result.includes('No Tallies were paid.'));
    check('early abandonment is unpaid without inventing a missed deadline '+broker+' '+label,await page.evaluate(()=>lastResponse.View.Day<lastResponse.View.JobDeadline&&lastResponse.View.Balance===3)&&result.includes('no Tallies are due')&&!result.includes('in time'));
    check('closed report promises no replacement opportunity '+broker+' '+label,await page.evaluate(()=>!lastResponse.View.Notice.includes('Another broker can offer work later'))&&await fits('.oe-obligation'));
    await page.screenshot({path:path.join(config.output,'abandoned-'+broker.replaceAll(' ','-')+'-'+label+'.png')});
    await command('reload');check('report outcome survives exact-build reload '+broker+' '+label,await page.evaluate(()=>lastResponse.View.JobStatus==='abandoned'&&lastResponse.View.Balance===3)&&(await page.locator('.oe-obligation').innerText())===result);
   }
  }
  check('no UI/RPC errors',errors.length===0&&await page.locator('#test-error').innerText()==='');
  if(failures.length)throw new Error(failures.length+' field-report UI regressions');
  console.log('FIELD REPORT07 PASS '+checks.length+' checks; actual production UI/core/controller with declared engine edges');
 }finally{fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,failures,errors,game_launched:false,native_gameplay_tested:false},null,2));await browser.close();}
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
