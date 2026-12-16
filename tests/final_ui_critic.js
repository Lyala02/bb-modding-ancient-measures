'use strict';
exports.run=async function({page,check,shot,command,show,metrics}){
 const coverage=[];
 async function capture(name,state){
  await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());
  check(name+' has no horizontal panel overflow',await page.locator('.oe-panel').evaluate(e=>e.scrollWidth<=e.clientWidth+1));
  check(name+' actions use bounded native button widths',await page.locator('.oe-job-action button').evaluateAll(es=>es.every(e=>{var unit=parseFloat(getComputedStyle(document.documentElement).fontSize),r=e.getBoundingClientRect();return r.width<=17.5*unit+.5&&e.scrollWidth<=e.clientWidth+1;})));
  check(name+' reward remains outside its action',await page.locator('.oe-job-action').evaluateAll(es=>es.every(e=>!e.querySelector('button .oe-price')&&e.querySelector('button')&&e.querySelector(':scope > .oe-price .oe-reward-label'))));
  await shot('critic-'+name);coverage.push({surface:name,state,screenshot:'critic-'+name+'.png'});
 }
 await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
 for(const broker of [0,1]){
  await command('reset');if(broker)await command('next');await show('trade');
  await capture('broker-'+broker+'-work','production current work quote and broker portrait');
  await page.evaluate(()=>{screen.hide();screen.refresh(lastResponse.View);});
  check('broker '+broker+' launcher identifies contact',await page.locator('.oe-launcher').innerText()==='Meet broker');await shot('critic-broker-'+broker+'-launcher');
  coverage.push({surface:'broker-'+broker+'-launcher',state:'current contact',screenshot:'critic-broker-'+broker+'-launcher.png'});
  await command('away');await page.evaluate(()=>{screen.hide();screen.refresh(lastResponse.View);});
  check('away launcher identifies account only',await page.locator('.oe-launcher').innerText()==='Exchange ledger');await shot('critic-broker-'+broker+'-ledger-launcher');await show('account');
  await capture('broker-'+broker+'-away-ledger','trade unavailable; ledger access retained');
 }
 await command('reset');await show('account');
 await page.evaluate(()=>{var d=JSON.parse(JSON.stringify(lastResponse.View));d.Receipts=[];d.Reports=[];d.JobStatus='none';screen.show(d);screen.selectTab('account');});
 check('empty claims is not a dead disclosure',await page.locator('.oe-claims').isHidden());check('empty Ledger explains itself',await page.locator('.oe-account .oe-empty').innerText()==='No entries');await capture('empty-ledger','no claims, job or reports');
 // Detached public DTOs exercise uncommon data combinations without changing saved state.
 await page.evaluate(()=>{
  var d=JSON.parse(JSON.stringify(lastResponse.View));d.Goods=[];d.Orders=[];d.Offers=[];d.Jobs=[];d.Thread=null;d.JobAvailable=false;d.JobStatus='none';screen.show(d);
 });await capture('empty-goods','empty public stock table');
 await page.evaluate(()=>{
  var d=JSON.parse(JSON.stringify(lastResponse.View));d.Goods=[];d.Orders=[];
  for(var i=0;i<7;i++)d.Goods.push({Channel:'goods',Index:i,Kind:'item',Name:'Arming sword '+(i+1),Icon:'ui/items/weapons/melee/sword_02_70x70.png',Price:3,Status:'open',Text:'',Details:'Exact equipment.',Slots:1,Reason:'',CanBuy:true,CanInspect:true});
  screen.show(d);
 });check('goods first page has one native boundary',await page.locator('.oe-pages button').first().isDisabled()&&await page.locator('.oe-pages button').last().isEnabled());await capture('goods-page-one','seven rows, first page');
 await page.locator('.oe-pages button').last().click();check('goods last page has one native boundary',await page.locator('.oe-pages button').first().isEnabled()&&await page.locator('.oe-pages button').last().isDisabled());await capture('goods-page-two','seven rows, last page');
 await command('reset');await show('account');
 await page.evaluate(()=>{
  var d=JSON.parse(JSON.stringify(lastResponse.View));d.Reports=[{Kind:'camp',Name:'Robbers’ Hollow',Place:'Northeast of Feld',Day:13},{Kind:'cache',Category:'armor',Name:'A named coat',Place:'South of Feld',Day:12},{Kind:'cache',Category:'weapon',Name:'A named blade',Place:'West of Feld',Day:11},{Kind:'cache',Category:'shield',Name:'A named shield',Place:'Near Hohen',Day:10}];screen.show(d);screen.selectTab('account');
 });check('all four report categories have short explicit labels',(await page.locator('.oe-report-kind').allTextContents()).join('|')==='Camp report|Named armor|Named weapon|Named shield');await capture('all-report-kinds','all supported report kinds, detached DTO');
 await page.locator('.oe-report').last().focus();check('report hover retains uncertainty',(await page.locator('.oe-tooltip').innerText()).includes('Quality unknown')&&(await page.locator('.oe-tooltip').innerText()).includes('Loot and safe passage are not promised'));await shot('critic-report-tooltip');
 coverage.push({surface:'report-help',state:'named shield report uncertainty',screenshot:'critic-report-tooltip.png'});
 await command('reset');await command('drain');await show('trade');await page.locator('[data-offer="1"]').click();check('unaffordable inspection retains full reason and disabled purchase',await page.locator('.oe-primary').isDisabled()&&(await page.locator('.oe-confirm-reason').innerText()).length>0);await shot('critic-unaffordable-purchase');await page.keyboard.press('Escape');coverage.push({surface:'purchase-refusal',state:'production insufficient balance',screenshot:'critic-unaffordable-purchase.png'});
 for(const kind of ['refitempty','refitdamage','refitnames']){
  await command('refit');await command(kind);await show('trade');await page.locator('[data-offer="2"]').click();
  if(kind==='refitnames'){
   const piece=page.locator('.oe-refit-piece:enabled').first();await piece.focus();
   const full=await piece.locator('.oe-refit-copy strong').innerText();check('clamped refit names remain complete on hover',(await page.locator('.oe-tooltip').innerText()).startsWith(full+'\n'));
  }
  await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('critic-'+kind);coverage.push({surface:'refit-picker',state:kind,screenshot:'critic-'+kind+'.png'});await page.keyboard.press('Escape');
 }
 await command('refit');await show('trade');await page.locator('[data-offer="2"]').click();
 await page.locator('[data-refit-role="Donor"]:enabled').first().click();await page.locator('[data-refit-role="Recipient"]:enabled').first().click();
 check('refit comparison omits unchanged armor equations',await page.locator('.oe-refit-delta img').evaluateAll(es=>es.length===2&&es.every(e=>e.src.endsWith('/fatigue.png'))));
 await page.locator('.oe-refit-attachment').focus();check('full unchanged values remain in keyboard-accessible comparison help',(await page.locator('.oe-tooltip').innerText()).includes('Armor: 150 > 150')&&(await page.locator('.oe-tooltip').innerText()).includes('Armor: 231 > 231'));
 await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('critic-refit-changed-only');coverage.push({surface:'refit-summary',state:'production fatigue changes only',screenshot:'critic-refit-changed-only.png'});await page.keyboard.press('Escape');
 for(const kind of ['attachment-only','armor-only']){
  await page.evaluate(kind=>{
   var d=JSON.parse(JSON.stringify(lastResponse.View));d.Refit.Donors.forEach(p=>{p.BaseArmor=p.Maximum-(kind==='armor-only'?25:0);p.BaseFatigue=p.Fatigue;p.BonusArmor=kind==='armor-only'?25:0;p.BonusFatigue=0;p.ClampedWeight=false;});screen.show(d);screen.selectTab('trade');
  },kind);await page.locator('[data-offer="2"]').click();await page.locator('[data-refit-role="Donor"]:enabled').first().click();await page.locator('[data-refit-role="Recipient"]:enabled').first().click();
  if(kind==='attachment-only')check('behavioral transfer has one meaningful preview instead of zero-delta equations',await page.locator('.oe-refit-delta').count()===0&&await page.locator('.oe-refit-no-stat-change').innerText()==='Attachment transfer only.');
  else check('armor-only transfer omits unchanged fatigue',await page.locator('.oe-refit-delta img').evaluateAll(es=>es.length===2&&es.every(e=>e.src.endsWith('/armor_body.png'))));
  await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('critic-refit-'+kind);coverage.push({surface:'refit-summary',state:'detached '+kind+' projection',screenshot:'critic-refit-'+kind+'.png'});await page.keyboard.press('Escape');
 }
 for(const status of ['won','failed','expired','abandoned','spawning','blocked']){
  await command('reset');await show('account');
  await page.evaluate(status=>{var d=JSON.parse(JSON.stringify(lastResponse.View));d.JobStatus=status;d.JobAvailable=false;d.Jobs=[];d.JobName='The Second Receipt';d.JobKind='dispatch';d.JobResult=/^(failed|expired|abandoned)$/.test(status)?'No Tallies were paid.':'The recorded account remains available.';d.Blocked=status==='blocked';d.Notice=d.Blocked?'Review the unresolved account before further business.':'';screen.show(d);screen.selectTab('account');},status);
  check(status+' status has a visible plain label',(await page.locator('.oe-obligation').innerText()).length>10);
  if(/^(failed|expired|abandoned)$/.test(status))check(status+' keeps nonpayment on hover without implying a debt',await page.locator('.oe-unpaid').count()===0&&(await page.locator('.oe-obligation').getAttribute('data-oe-tip')).includes('No Tallies were paid.'));
  await capture('status-'+status,'detached public '+status+' projection');
 }
 await command('reset');await show('trade');metrics.finalCritic=coverage;
};
