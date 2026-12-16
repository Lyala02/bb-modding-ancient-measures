/* Production controllers/frontend with declared CLI town and carried-stage
 * fixtures. No native movement, case insertion or native town proof claimed. */
'use strict';
const fs=require('fs'),path=require('path'),assert=require('assert');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const checks=[],errors=[];
function check(name,value){assert.ok(value,name);checks.push(name);}
(async()=>{
 const browser=await chromium.launch({executablePath:config.browser,headless:true});
 const page=await browser.newPage();page.on('pageerror',e=>errors.push(e.stack));
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 async function command(name,data){return page.evaluate(async arg=>{const r=await rpc(arg[0],arg[1]);screen.refresh(r.View);return r;},[name,data]);}
 async function money(){return page.evaluate(()=>JSON.stringify({Balance:lastResponse.View.Balance,Earned:lastResponse.View.Earned,Spent:lastResponse.View.Spent,Receipts:lastResponse.View.Receipts}));}
 async function settled(){await page.waitForFunction(()=>!screen.mBusy&&document.querySelector('#test-error').textContent==='');}
 try{
  await page.goto(config.url);await page.waitForFunction(()=>window.ready);await page.evaluate(()=>document.fonts.ready);
  for(const size of [{w:1280,h:720,r:10},{w:640,h:480,r:20}])for(const visit of [1,2])for(const plan of ['onward','carry']){
   const label=[size.w,size.r,visit,plan].join('-');await page.setViewportSize({width:size.w,height:size.h});
   await command('reset');if(visit===2)await command('next');await command('collectionquote');
   if(plan==='onward')await command('full');
   await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(lastResponse.View);screen.selectTab('trade');},size.r);
   check('old job families coexist with collection '+label,await page.locator('.oe-accept[data-job="recovery"]').count()===1&&await page.locator('.oe-accept[data-job="dispatch"]').count()===1&&await page.locator('.oe-accept[data-job="collection"]').count()===2);
   const before=await money();
   const stage=await page.evaluate(()=>JSON.stringify(lastResponse.View.Thread));
   await page.locator('.oe-thread summary').click();
   check('opening conversation is a pure presentation '+label,stage===await page.evaluate(()=>JSON.stringify(lastResponse.View.Thread))&&before===await money());
   await page.evaluate(()=>screen.render(lastResponse.View));
   check('read-only refresh preserves open conversation '+label,await page.locator('.oe-thread').evaluate(e=>e.open));
   await page.locator('.oe-accept[data-plan="'+plan+'"]').click();
   const terms=await page.locator('.oe-confirm-box > p').first().innerText();
   check('selected plan and saved towns are explicit '+label,terms.includes(plan==='carry'?'Carry it back':'Authorize onward carriage')&&terms.includes('Hohen')&&terms.includes('Feld'));
   check('selected payout appears in confirmation '+label,terms.includes(plan==='carry'?'2 Tallies':'1 Tally'));
   check('confirmation keeps all text inside its scrollable box '+label,await page.locator('.oe-confirm-box').evaluate(e=>e.scrollWidth<=e.clientWidth+1));
   await page.screenshot({path:path.join(config.output,'terms-'+label+'.png')});
   await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');await settled();
   check('real controller accepts selected plan without paying '+label,before===await money()&&await page.evaluate(p=>lastResponse.View.CollectPlan===p,plan));
   if(plan==='carry'){const stageResult=await command('collectioncarried');check('production carried-stage projection '+label,stageResult.Result.OK&&stageResult.View.CollectStage==='carried');}
   await page.locator('#oe-account-tab').click();
   const account=await page.locator('.oe-obligation').innerText();
   check('active case instructions name correct stage without recovery escort '+label,!account.includes('marked escort')&&account.includes(plan==='carry'?'Feld':'Hohen')&&account.includes(plan==='carry'?'2 Tallies':'1 Tally'));
   check('terms say handover does not require the broker '+label,account.toLowerCase().includes('broker'));
   await command('expire');
   check('broker expiration does not terminate ten-day obligation '+label,await page.evaluate(()=>!lastResponse.View.ActiveVisit&&lastResponse.View.JobStatus==='active'&&lastResponse.View.Day<lastResponse.View.JobDeadline));
   check('expired meeting retains identical accepted terms '+label,(await page.locator('.oe-obligation').innerText())===account);
   await command('reload');check('reload retains stage copy and money '+label,(await page.locator('.oe-obligation').innerText())===account&&before===await money());
   check('account wraps without horizontal loss '+label,await page.locator('.oe-obligation').evaluate(e=>e.scrollWidth<=e.clientWidth+1));
   await page.locator('.oe-obligation').scrollIntoViewIfNeeded();await page.screenshot({path:path.join(config.output,'account-'+label+'.png')});
  }
  for(const broker of [0,1]){
   await command('reset');if(broker===1)await command('next');
   await page.evaluate(()=>{document.documentElement.style.fontSize='10px';screen.show(lastResponse.View);screen.selectTab('trade');});
   const balance=await money();
   for(const choice of ['hear','continue',broker===0?'exception':'publish']){
    const before=await page.evaluate(()=>({Stage:lastResponse.View.Thread.Stage,Visit:lastResponse.View.Visit,Revision:lastResponse.View.Revision}));
    await page.locator('.oe-thread summary').click();
    await page.locator('.oe-thread-choice').filter({hasText:choice==='hear'?'Hear':choice==='continue'?'Go on':broker===0?'exception':'correction'}).click();
    await page.waitForFunction(s=>lastResponse.View.Thread.Stage!==s,before.Stage);await settled();
    check('explicit conversation ACK advances once '+broker+' '+choice,await money()===balance);
    check('acknowledged scene stays open to read '+broker+' '+choice,await page.locator('.oe-thread').evaluate(e=>e.open));
    const after=await page.evaluate(()=>({Thread:lastResponse.View.Thread,Revision:lastResponse.View.Revision}));
    check('same meeting prevents another ACK '+broker+' '+choice,after.Thread.Closed||after.Thread.CanAdvance===false);
    check('conversation does not consume job opportunity '+broker+' '+choice,await page.evaluate(()=>lastResponse.View.JobAvailable));
    const stale=await command('acknowledge',{Epoch:await page.evaluate(()=>lastResponse.View.Epoch),Visit:before.Visit,Revision:before.Revision,Choice:choice});
    check('stale ACK cannot advance or pay '+broker+' '+choice,!stale.Result.OK&&await money()===balance&&stale.View.Thread.Stage===after.Thread.Stage);
    await command('reload');check('conversation survives same-build reload '+broker+' '+choice,JSON.stringify(after.Thread)===await page.evaluate(()=>JSON.stringify(lastResponse.View.Thread)));
    if(!after.Thread.Closed){await command('next');await command('next');}
   }
   await page.locator('.oe-thread summary').click();await page.screenshot({path:path.join(config.output,'thread-closed-'+broker+'.png')});
  }
  const imageResponse=await page.request.get(config.url+'/gfx/ui/items/old_exchange/bonded_case_70x70.png');
  check('owned case icon is an actual PNG',imageResponse.status()===200&&(await imageResponse.body()).subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])));
  check('no frontend or controller errors',errors.length===0&&(await page.locator('#test-error').innerText())==='');
  console.log('BONDED09 BROWSER PASS '+checks.length+' checks');
 }finally{fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,errors,game_launched:false,native_gameplay_tested:false,fixtures:['supplied discovered allied route quote','supplied carried-stage state; no native item insertion']},null,2));await browser.close();}
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
