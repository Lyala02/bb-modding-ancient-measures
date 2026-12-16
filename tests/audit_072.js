/* Actual production controller/view and installed MSU/native resources.
 * CLI world edges are supplied; synthetic goods only exercise pagination. */
'use strict';
const fs=require('fs'),path=require('path'),assert=require('assert'),crypto=require('crypto');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const checks=[],errors=[],resources=[];
function check(name,value){assert.ok(value,name);checks.push(name);}
(async()=>{
 const browser=await chromium.launch({executablePath:config.browser,headless:true});
 const page=await browser.newPage();page.on('pageerror',e=>errors.push(e.stack));page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 async function command(name){return page.evaluate(async n=>{const r=await rpc(n);screen.refresh(r.View);return r;},name);}
 async function money(){return page.evaluate(()=>JSON.stringify({Balance:lastResponse.View.Balance,Earned:lastResponse.View.Earned,Spent:lastResponse.View.Spent,Receipts:lastResponse.View.Receipts}));}
 async function fits(selector){return page.locator(selector).evaluate(el=>{
  const panel=document.querySelector('.oe-panel'),bounds=panel.getBoundingClientRect(),range=document.createRange();range.selectNodeContents(el);
  const lines=[...range.getClientRects()].filter(r=>r.width>0&&r.height>0),wraps=el.scrollWidth<=el.clientWidth+1&&lines.every(r=>r.left>=bounds.left-1&&r.right<=bounds.right+1);
  if(lines.length)panel.scrollTop+=lines[lines.length-1].bottom-bounds.bottom+10;
  const last=[...range.getClientRects()].filter(r=>r.width>0&&r.height>0).pop();return wraps&&last&&last.top>=bounds.top-1&&last.bottom<=bounds.bottom+1;
 });}
 try{
  await page.goto(config.url);await page.waitForFunction(()=>window.ready);await page.evaluate(()=>document.fonts.ready);
  for(const size of [{w:1280,h:720,r:10},{w:640,h:480,r:20}])for(const visit of [1,2])for(const wallet of [0,3])for(const kind of ['recovery','dispatch']){
   const label=[size.w,size.h,size.r,visit,wallet,kind].join('-');await page.setViewportSize({width:size.w,height:size.h});await command('reset');if(visit===2)await command('next');if(wallet===0)await command('drain');
   await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(lastResponse.View);screen.selectTab('trade');},size.r);
   const before=await money(),terms=await page.locator('.oe-accept[data-job="'+kind+'"]').locator('..').innerText();
   await page.locator('.oe-accept[data-job="'+kind+'"]').click();check('review retains exact saved terms '+label,(await page.locator('.oe-confirm-box').innerText()).includes(kind==='recovery'?'2 Tallies':'1 Tally'));
   await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');
   const accepted=await page.evaluate(()=>({Name:lastResponse.View.JobName,Result:lastResponse.View.JobResult,Deadline:lastResponse.View.JobDeadline}));
   check('acceptance consumes no money '+label,await money()===before);
   await page.locator('.oe-abandon').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='abandoned');
   const notice=await page.locator('.oe-notice').innerText();
   check('actual UI abandonment names the accepted brief and says unpaid once '+label,notice.includes(accepted.Name)&&notice.split('No Tallies were paid.').length===2&&notice.includes(await page.evaluate(()=>lastResponse.View.JobResult)));
   check('accepted financial terms and existing receipts remain unchanged '+label,await money()===before&&await page.evaluate(d=>lastResponse.View.JobDeadline===d,accepted.Deadline));
   check('unresolved cleanup receives no future-work promise '+label,!notice.includes('offer work'));
   check('whole banner wraps and remains reachable '+label,await fits('.oe-notice'));
   await page.locator('#oe-account-tab').click();const account=await page.locator('.oe-obligation').innerText();
   check('account keeps accepted context and existing lost result '+label,account.includes(accepted.Name)&&account.includes(await page.evaluate(()=>lastResponse.View.JobResult))&&await fits('.oe-obligation'));
   check('primary account explicitly says unpaid exactly once '+label,account.split('No Tallies were paid.').length===2);
   await command('reload');check('same-build reload preserves unpaid account and banner '+label,await money()===before&&(await page.locator('.oe-obligation').innerText())===account&&(await page.locator('.oe-notice').innerText())===notice);
   check('reloaded primary account explicitly says unpaid exactly once '+label,(await page.locator('.oe-obligation').innerText()).split('No Tallies were paid.').length===2);
   await page.screenshot({path:path.join(config.output,'unpaid-'+label+'.png')});
  }
  await page.setViewportSize({width:1280,height:720});await command('reset');
  await page.evaluate(()=>{
   document.documentElement.style.fontSize='10px';window.pagerView=JSON.parse(JSON.stringify(lastResponse.View));
   pagerView.Goods=Array.from({length:6},(_,i)=>({Channel:'goods',Index:i,Kind:'item',Name:'Pager fixture '+i,Icon:'ui/items/old_exchange/butted_plates_70x70.png',Price:2,Status:'open',Text:'Synthetic public rows for pagination only.',Details:'No purchase is sent.',Slots:1,Reason:'',CanBuy:true,CanInspect:true}));
   screen.show(pagerView);screen.selectTab('goods');
  });
  for(const end of ['first','last']){
   if(end==='last')await page.locator('.oe-pages button').last().click();
   const disabled=page.locator('.oe-pages button').nth(end==='first'?0:1),before=await page.evaluate(()=>({Page:screen.mGoodsPage,RPC:rpcCount}));
   check('boundary pager is disabled '+end,await disabled.isDisabled());
   const skin=await disabled.evaluate(el=>getComputedStyle(el).backgroundImage.match(/url\(["']?(.*?)["']?\)/)[1]);
   const response=await page.request.get(skin),data=await response.body();
   check('real disabled skin returns an actual PNG '+end,response.status()===200&&data.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])));
   check('real disabled skin decodes with positive native dimensions '+end,await page.evaluate(async src=>{const image=new Image();image.src=src;await image.decode();return image.naturalWidth>1&&image.naturalHeight>1;},skin));
   resources.push({boundary:end,url:new URL(skin).pathname,sha256:crypto.createHash('sha256').update(data).digest('hex'),bytes:data.length});
   await disabled.evaluate(el=>el.click());
   check('disabled native-faced pager sends no RPC and cannot change page '+end,await page.evaluate(b=>screen.mGoodsPage===b.Page&&rpcCount===b.RPC&&screen.mConfirm===null,before));
   await disabled.scrollIntoViewIfNeeded();await page.screenshot({path:path.join(config.output,'pager-'+end+'.png')});
  }
  check('no frontend or RPC errors',errors.length===0&&(await page.locator('#test-error').innerText())==='');
  console.log('AUDIT072 BROWSER PASS '+checks.length+' checks; generic unpaid UI and actual native disabled-pager pixels');
 }finally{
  fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,errors,resources,game_launched:false,native_gameplay_tested:false},null,2));await browser.close();
 }
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
