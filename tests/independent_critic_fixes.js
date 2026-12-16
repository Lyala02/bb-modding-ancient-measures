'use strict';
exports.run=async function({page,check,shot,command,show,metrics}){
 const results=[];
 function record(surface,filename,scope){results.push({surface,screenshot:filename+'.png',scope});}
 await command('reset');await show('trade');
 check('costs and rewards both name their currency and role',await page.locator('.oe-price').evaluateAll(es=>es.every(e=>/^(Cost|Reward):/.test(e.textContent)&&/\d+ Tall(?:y|ies)/.test(e.textContent))));
 await command('collectionquote');await show('trade');
 for(const plan of ['carry','onward']){
  await page.locator('.oe-accept[data-plan="'+plan+'"]').click();
  const day=await page.evaluate(()=>lastResponse.View.Day);
  check(plan+' confirmation gives an exact prospective deadline',(await page.locator('.oe-confirm-content').innerText()).includes('Finish before day '+(day+10)));
  check(plan+' confirmation keeps the ten-day window',(await page.locator('.oe-confirm-content').innerText()).includes('(ten days from acceptance).'));
  if(plan==='carry'){metrics.confirmGeometry=await page.evaluate(()=>{var v=screen.mConfirmList.aciScrollBar('container'),c=screen.mConfirmList.find('.oe-confirm-content'),p=c.parent();return {client:v[0].clientHeight,scroll:v[0].scrollHeight,contentHeight:c.outerHeight(true),parentHeight:p.outerHeight(true),parentPadding:p.css('padding-bottom'),viewportPadding:v.css('padding-bottom')};});check('short acceptance terms have no ghost scrollbar',metrics.confirmGeometry.scroll<=metrics.confirmGeometry.client+1);}
  await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('independent-'+plan+'-deadline');record('accept terms','independent-'+plan+'-deadline','production quoted terms; no acceptance');await page.keyboard.press('Escape');
 }
 await command('refit');await command('refitdamage');await show('trade');await page.locator('[data-offer="2"]').click();
 check('partially repaired armor stays visibly below maximum without decimals',await page.locator('.oe-armor-value').allTextContents().then(a=>a.some(t=>t==='149/150')&&a.every(t=>!t.includes('.'))));
 check('unavailable donor reason uses player language',(await page.locator('.oe-confirm-reason').innerText())==='No repaired stash armor has an attachment this broker can move.');
 check('no selection prompt competes with a specific refusal',await page.locator('.oe-refit-preview').innerText()==='');
 for(const size of [{w:1600,h:900,r:10},{w:1066,h:600,r:6.667},{w:1280,h:720,r:10},{w:1920,h:1080,r:17},{w:3840,h:2160,r:24},{w:640,h:480,r:20}]){
  const label=[size.w,size.h,size.r].join('-');await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.layout();screen.mConfirmList.trigger('scroll',{top:0});screen.mTooltip.hide();},size.r);
  const bounds=await page.evaluate(()=>{var p=screen.mConfirmPanel[0].getBoundingClientRect(),v=screen.mConfirmList.aciScrollBar('container')[0].getBoundingClientRect(),a=screen.mConfirmActions[0].getBoundingClientRect(),bottom=parseFloat(screen.mConfirmPanel.css('padding-bottom'));return {inside:screen.mConfirmActions.find('button').toArray().every(e=>{var b=e.getBoundingClientRect();return b.top>=p.top&&b.bottom<=p.bottom-bottom+.5&&b.left>=p.left&&b.right<=p.right;}),outsideScroll:!screen.mConfirmActions.closest('.oe-confirm-box').length,belowViewport:a.top>=v.bottom-1,panelHeight:p.height,limit:innerHeight*.84};});
  check('both refit actions remain fully inside frame '+label,bounds.inside&&bounds.outsideScroll&&bounds.belowViewport&&bounds.panelHeight<=bounds.limit+1);
  const before=await page.locator('.oe-confirm-actions').boundingBox();await page.evaluate(()=>screen.mConfirmList.trigger('scroll',{top:100000}));const after=await page.locator('.oe-confirm-actions').boundingBox();check('refit footer never scrolls out '+label,Math.abs(before.y-after.y)<.5);
  await page.evaluate(()=>screen.mConfirmList.trigger('scroll',{top:0}));await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('independent-refusal-footer-'+label);record('refit refusal footer','independent-refusal-footer-'+label,'production unavailable refit, browser/native-list adapter');
 }
 await page.keyboard.press('Escape');await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
 await command('refit');await show('trade');await page.locator('[data-offer="2"]').click();await page.locator('[data-refit-role="Donor"]:enabled').first().click();await page.locator('[data-refit-role="Recipient"]:enabled').first().click();
 check('each refit delta names the transfer direction and stat',await page.locator('.oe-refit-delta').allTextContents().then(a=>a.length===2&&a[0].startsWith('From #1')&&a[1].startsWith('To #2')&&a.every(t=>t.includes('Fatigue ')&&t.includes(' → '))));
 check('refit cost has role amount and unit',(await page.locator('.oe-confirm-content > p').first().innerText()).replace(/\s+/g,' ').startsWith('Cost: 1 Tally'));
 await page.mouse.move(0,0);await page.evaluate(()=>screen.mTooltip.hide());await shot('independent-refit-labelled-deltas');record('refit preview','independent-refit-labelled-deltas','production exact selection, no transaction');
 await page.setViewportSize({width:640,height:480});await page.evaluate(()=>{document.documentElement.style.fontSize='20px';screen.layout();screen.mConfirmList.trigger('scroll',{top:0});});
 const art=await page.locator('.oe-refit-art').first().evaluate(e=>{var a=e.getBoundingClientRect(),v=e.closest('.oe-confirm-box').getBoundingClientRect();return {top:a.top,bottom:a.bottom,viewportTop:v.top,viewportBottom:v.bottom};});metrics.extremeArt=art;await shot('independent-refit-extreme');check('extreme refit keeps one complete armor visible '+JSON.stringify(art),art.bottom<art.viewportBottom-4);
 await page.keyboard.press('Escape');await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
 await command('reset');await show('trade');
 await page.evaluate(()=>{var d=JSON.parse(JSON.stringify(lastResponse.View));delete d.Goods;delete d.Orders;screen.show(d);});check('absent stock capability hides Goods',await page.locator('#oe-goods-tab').isHidden());
 await page.evaluate(()=>{var d=JSON.parse(JSON.stringify(lastResponse.View));d.Goods=[];d.Orders=[];screen.show(d);});check('empty stock capability keeps an explained Goods view',await page.locator('#oe-goods-tab').isVisible()&&await page.locator('.oe-goods-offers .oe-empty').innerText()==='Empty table');
 await command('next');await show('trade');check('Wayfinder conversation has a human title',await page.locator('.oe-thread summary').innerText()==='The Old Ford');
 await command('reset');await show('trade');metrics.independentCritic=results;
};
