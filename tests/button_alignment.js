/* Production controls, native assets and CLI service fixtures. No native game. */
'use strict';
const fs=require('fs'),path=require('path'),assert=require('assert');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const samples=[],errors=[],checks=[],outliers=[];
function check(name,ok){assert.ok(ok,name);checks.push(name);}
(async()=>{
 const browser=await chromium.launch({executablePath:config.browser,headless:true});
 const page=await browser.newPage();
 page.on('pageerror',e=>errors.push(e.stack));
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 async function command(name){return page.evaluate(async n=>{const r=await rpc(n);screen.show(r.View);return r;},name);}
 const evidenceSizes=new Set(['1024x768-rem13','1280x720-rem10','1920x1080-rem13']);
 async function shot(tag,name){
  if(!evidenceSizes.has(tag))return;
  await page.mouse.move(0,0);
  await page.evaluate(async ()=>{
   screen.mTooltip.hide();
   const styles=[...document.querySelectorAll('.oe-plate')].filter(e=>$(e).is(':visible')).map(e=>getComputedStyle(e).backgroundImage);
   const images=[...new Set(styles)].map(css=>{
    const image=new Image();image.src=css.slice(5,-2);return image.decode();
   });
   await Promise.all(images);
  });
  await page.screenshot({path:path.join(config.output,tag+'-'+name+'.png')});
 }
 async function sample(name){
  await page.evaluate(()=>document.fonts.ready);
  const rows=await page.evaluate(()=>{
   function box(r){return {x:r.x,y:r.y,w:r.width,h:r.height};}
   function rangeBox(node){
    const range=document.createRange();range.selectNodeContents(node);
    return range.getBoundingClientRect();
   }
   function union(a,b){
    const x=Math.min(a.left,b.left),y=Math.min(a.top,b.top);
    return {x,y,w:Math.max(a.right,b.right)-x,h:Math.max(a.bottom,b.bottom)-y};
   }
   const controls='.oe-plate,.oe-refit-piece,.oe-offer[role="button"],.oe-obligation,.oe-report,.oe-screen summary';
   return [...document.querySelectorAll(controls)].filter(e=>$(e).is(':visible')).map(e=>{
    const b=e.getBoundingClientRect(),cs=getComputedStyle(e);
    const family=e.matches('.oe-plate-short')?'02':e.matches('.oe-plate-arrow')?'03':e.matches('.oe-plate')?'01':null;
    const label=e.querySelector('.oe-plate-label,.oe-refit-copy strong,.oe-offer h3,.oe-report h4,.oe-obligation strong')||e;
    const copy=e.querySelector('.oe-refit-copy,.oe-offer-copy'), icon=e.querySelector('.oe-launcher .oe-symbol,.oe-refit-art,.oe-offer .oe-item');
    const t=rangeBox(label), group=family&&icon?union(t,icon.getBoundingClientRect()):box(t);
    const copyBox=copy?box(copy.getBoundingClientRect()):null,iconBox=icon?box(icon.getBoundingClientRect()):null;
    const detail=getComputedStyle(label);
    const durability=e.querySelector('.oe-armor-value'),slot=e.querySelector('.oe-refit-copy > span');
    const viewport=e.closest('.oe-refit-list'),viewportBox=viewport?box(viewport.getBoundingClientRect()):null;
    const launcherContent=e.querySelector('.oe-launcher-content');
    const launcherLine=launcherContent?{
     box:box(launcherContent.getBoundingClientRect()),labelAlignment:detail.verticalAlign,iconAlignment:getComputedStyle(icon).verticalAlign
    }:null;
    return {text:label.textContent.trim(),class:e.className,box:box(b),textBox:box(t),group,copyBox,iconBox,
     family,skin:cs.backgroundImage,viewportBox,labelHeight:label.clientHeight,launcherLine,
     durability:durability?box(durability.getBoundingClientRect()):null,slot:slot?box(slot.getBoundingClientRect()):null,role:e.getAttribute('aria-label')||e.getAttribute('data-refit-role'),
     line:detail.lineHeight,labelWidth:label.offsetWidth,disabled:e.disabled||e.getAttribute('aria-disabled')==='true',
     clamp:detail.webkitLineClamp,labelLine:parseFloat(detail.lineHeight),labelPosition:detail.position,labelAlign:detail.textAlign,hasLabel:label.matches('.oe-plate-label'),iconOpacity:icon?getComputedStyle(icon).opacity:null};
   });
  });
  samples.push({name,rows});
  check(name+': some production plates present',rows.some(r=>r.family));
  const required=[
   [/work-jobs$/,'Review'],[/active-job$/,'Abandon'],[/purchase$/,'Buy'],[/refit(?:-selected|names|damage|empty)?$/,'Refit'],
   [/report-confirm$/,'Accept'],[/reserved-collect$/,'Collect'],[/goods-page-one$/,'>'],[/goods-page-two$/,'<']
  ];
  for(const [suffix,control] of required)if(suffix.test(name))check(name+': includes '+control,rows.some(r=>r.text===control));
  for(const r of rows){
   const key=name+' '+r.text;
   const {box:b, group:g, family, textBox:t, copyBox:c, iconBox:i}=r;
   check(key+': visible control has nonzero bounds',b.w>0&&b.h>0);
   if (family) {
    const [w,h]={1:[175,43],2:[98,43],3:[52,41]}[Number(family)];
    const offset=-2*b.h/h;
    const dx=g.x+g.w/2-b.x-b.w/2,dy=g.y+g.h/2-b.y-b.h/2-offset;
    if(Math.abs(dx)>1.5||Math.abs(dy)>2)outliers.push({name,dx,dy,...r});
    check(key+': plate label uses the owned text span',r.hasLabel);
    if(r.launcherLine){
     const l=r.launcherLine,lineCenter=l.box.y+l.box.h/2;
     check(key+': explicit launcher row fills width and meets the painted center',
      Math.abs(l.box.w-b.w)<1&&Math.abs(lineCenter-(b.y+b.h/2+offset))<1);
     check(key+': launcher icon and text use top-aligned blocks',
      l.labelAlignment==='top'&&l.iconAlignment==='top'&&Math.abs(i.y-l.box.y)<1);
    }else{
     check(key+': plain plate centers its block across full width',r.labelPosition==='absolute'&&r.labelAlign==='center'&&Math.abs(r.labelWidth-b.w)<1);
    }
    check(key+': native '+family+' texture aspect',Math.abs(b.w-b.h*w/h)<1);
    check(key+': label and icon inside plate',
     g.x>=b.x-1&&g.x+g.w<=b.x+b.w+1&&g.y>=b.y-1&&g.y+g.h<=b.y+b.h+1);
    check(key+': single line with native art',t.h<=parseFloat(r.line)+5&&r.skin.includes('/button_'+family+'_'));
    if(r.disabled)check(key+': inactive art',r.skin.endsWith(family==='02'?'_inactive.png.png")':'_inactive.png")'));
   } else if (c&&i) {
    check(key+': non-overlapping icon and copy',i.x+i.w<=c.x+1&&c.x+c.w<=b.x+b.w+1);
    if(r.class.includes('oe-refit-piece')){
     check(key+': armor name bounded to three full lines',r.clamp==='3'&&r.labelHeight<=3*r.labelLine+1);
     check(key+': slot and durability stay inside the card',
      r.slot&&r.durability&&r.slot.w>0&&r.durability.y+r.durability.h<=b.y+b.h+1);
     const v=r.viewportBox;
     if(v&&Math.abs(v.y-b.y)<2)check(key+': first-row durability appears above the list fold',
      r.durability.y+r.durability.h<=v.y+v.h+1);
     check(key+': only unavailable refit art is dimmed',r.iconOpacity===(r.disabled?'0.55':'1'));
     check(key+': refit copy and item centered',Math.abs(c.y+c.h/2-i.y-i.h/2)<=1);
    }
   }
  }
  for(const selector of ['.oe-confirm-panel .oe-confirm-actions button','.oe-pages button','.oe-job-action [data-plan]']){
   const sizes=await page.locator(selector).evaluateAll(es=>es.filter(e=>$(e).is(':visible')).map(e=>[e.offsetWidth,e.offsetHeight]));
   if(sizes.length>1)check(name+': equal paired controls '+selector,sizes.every(([w,h])=>w===sizes[0][0]&&h===sizes[0][1]));
  }
 }
 async function textureStates(tag){
  const work=page.locator('#oe-trade-tab'), ledger=page.locator('#oe-account-tab'), leave=page.locator('.oe-close');
  const state=locator=>locator.evaluate(e=>{
   const css=getComputedStyle(e),label=getComputedStyle(e.querySelector('.oe-plate-label'));
   return {skin:css.backgroundImage,outline:css.outlineStyle,label:label.textDecorationLine,centered:label.textAlign==='center'};
  });
  const skin=async (name,locator,expected,underlined=false,family='02')=>{
   const s=await state(locator);
   check(tag+' '+name,
    s.skin.includes('/button_'+family+'_'+expected)&&s.outline==='none'&&s.centered&&s.label===(underlined?'underline':'none'));
  };
  await command('reset');
  await page.evaluate(()=>screen.selectTab('goods'));
  await page.mouse.move(0,0);
  await skin('normal Leave',leave,'default.png');
  await skin('normal Work',work,'default.png');
  await work.hover();
  await skin('pointer hover',work,'hovered.png');
  await page.mouse.down();
  await skin('pointer down',work,'pressed.png');
  await page.mouse.up();
  await page.mouse.move(0,0);
  await skin('selected Work with pointer focus',work,'pressed.png');
  await page.keyboard.press('Tab');
  check(tag+' keyboard reaches Ledger',await ledger.evaluate(e=>document.activeElement===e));
  await skin('keyboard focus',ledger,'default.png',true);
  await page.keyboard.press('Enter');
  await skin('selected Ledger with keyboard focus',ledger,'pressed.png',true);
  await command('away');
  check(tag+' away disables Work',await work.isDisabled());
  await skin('disabled Work',work,'inactive.png.png');
  await command('reset');await page.evaluate(()=>{
   const d=JSON.parse(JSON.stringify(lastResponse.View));
   d.Goods=Array.from({length:7},(_,i)=>({Channel:'goods',Index:i,Kind:'item',Name:'Arming sword '+(i+1),Icon:'ui/items/weapons/melee/sword_02_70x70.png',Price:3,Status:'open',Text:'',Details:'Exact equipment.',Slots:1,Reason:'',CanBuy:true,CanInspect:true}));
   d.Orders=[];screen.show(d);screen.selectTab('goods');
  });
  const previous=page.getByRole('button',{name:'Previous goods'}),next=page.getByRole('button',{name:'Next goods'});
  await page.mouse.move(0,0);
  await skin('first-page previous inactive',previous,'inactive.png',false,'03');
  await skin('first-page next ready',next,'default.png',false,'03');
  await sample(tag+'-goods-page-one');await shot(tag,'goods-page-one');
  await next.hover();await skin('next hovered',next,'hovered.png',false,'03');
  await page.mouse.down();await skin('next held',next,'pressed.png',false,'03');await page.mouse.up();
  await page.mouse.move(0,0);
  await skin('second-page next inactive',next,'inactive.png',false,'03');
  await skin('second-page previous ready',previous,'default.png',false,'03');
  await sample(tag+'-goods-page-two');
 }
 try {
  for(const [width,height,rem] of [[1024,768,13],[1280,720,10],[1280,800,16],[1366,768,13],[1600,900,10],[1920,1080,13],[2560,1440,18],[800,600,16],[640,480,20]]){
   await page.setViewportSize({width,height});await page.goto(config.url);await page.waitForFunction(()=>window.ready);
   await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.layout();},rem);
   const tag=width+'x'+height+'-rem'+rem;
   await command('collectionquote');await page.evaluate(()=>{screen.hide();const d=JSON.parse(JSON.stringify(lastResponse.View));d.Launcher=true;screen.refresh(d);});
   await sample(tag+'-meet-launcher');await shot(tag,'meet-broker');
   const launcher=page.locator('.oe-launcher');
   await launcher.hover();await page.mouse.down();await sample(tag+'-meet-launcher-pressed');
   await page.mouse.move(0,0);await page.mouse.up();
   await page.locator('.oe-launcher').hover();await sample(tag+'-meet-launcher-hover');
   await page.locator('.oe-launcher').focus();await sample(tag+'-meet-launcher-focus');
   await page.locator('.oe-launcher').evaluate(e=>e.disabled=true);await sample(tag+'-meet-launcher-disabled');
   await page.locator('.oe-launcher').evaluate(e=>e.disabled=false);await page.mouse.move(0,0);

   await command('away');
   await page.evaluate(()=>{screen.hide();screen.refresh(lastResponse.View);});
   check(tag+' away offers the ledger only',await launcher.isVisible()&&(await launcher.innerText()).includes('Exchange ledger'));
   await sample(tag+'-ledger-launcher');await shot(tag,'ledger-launcher');
   await page.evaluate(()=>{const d=JSON.parse(JSON.stringify(lastResponse.View));d.Launcher=false;screen.refresh(d);});
   check(tag+' covered world hides the launcher',!(await launcher.isVisible()));
   await command('reset');await page.evaluate(()=>screen.selectTab('goods'));await sample(tag+'-goods');
   await page.evaluate(()=>screen.selectTab('trade'));
   if(!(await page.locator('.oe-thread').evaluate(e=>e.open)))await page.locator('.oe-thread summary').click();
   await sample(tag+'-work-conversation');
   await page.locator('.oe-thread summary').click();await page.locator('.oe-accept').first().scrollIntoViewIfNeeded();
   await sample(tag+'-work-jobs');await shot(tag,'work-jobs');
   await page.locator('[data-offer="0"]').click();await sample(tag+'-purchase');await page.keyboard.press('Escape');
   await page.evaluate(()=>{
    const d=JSON.parse(JSON.stringify(lastResponse.View));
    d.Orders=[{Channel:'order',Index:'mod_example:sealed_compass',Kind:'item',Name:'Sealed Compass',Icon:'ui/items/misc/inventory_ledger_item.png',Price:0,Status:'open',Text:'Reserved for the company.',Details:'A sealed case.',Slots:1,Reason:'',CanBuy:true,CanInspect:true}];
    screen.show(d);screen.selectTab('goods');
   });
   const order=page.locator('[data-stock-channel="order"]');
   await order.click();await sample(tag+'-reserved-collect');await shot(tag,'reserved-collect');
   await page.getByRole('button',{name:'Back',exact:true}).click();
   check(tag+' Back restores the reserved row focus',await order.evaluate(e=>document.activeElement===e));
   await command('drain');await page.evaluate(()=>screen.selectTab('trade'));
   await page.locator('[data-offer="1"]').click();await sample(tag+'-unaffordable-purchase');await shot(tag,'unaffordable-purchase');await page.keyboard.press('Escape');
   await command('reset');await page.evaluate(()=>screen.selectTab('trade'));
   await page.locator('.oe-accept[data-job="dispatch"]').click();await sample(tag+'-dispatch-confirm');
   await page.locator('.oe-primary').click();await page.waitForFunction(()=>lastResponse.View.JobStatus==='active');
   await sample(tag+'-active-job');await page.evaluate(()=>screen.selectTab('account'));
   await sample(tag+'-active-ledger');
   await command('reset');await command('collectionquote');await page.evaluate(()=>screen.selectTab('trade'));
   if(await page.locator('.oe-thread').evaluate(e=>e.open))await page.locator('.oe-thread summary').click();
   for(const plan of ['onward','carry']){
    await page.locator('.oe-accept[data-plan="'+plan+'"]').click();await sample(tag+'-collection-'+plan);await page.keyboard.press('Escape');
   }
   await command('verification');await page.evaluate(()=>screen.selectTab('trade'));
   if(await page.locator('.oe-thread').evaluate(e=>e.open))await page.locator('.oe-thread summary').click();
   await sample(tag+'-verification');
   await page.locator('.oe-accept[data-job="verification"]').click();await sample(tag+'-report-confirm');await page.keyboard.press('Escape');
   await command('refitcrowded');await page.evaluate(()=>screen.selectTab('trade'));
   if(await page.locator('.oe-thread').evaluate(e=>e.open))await page.locator('.oe-thread summary').click();
   await page.locator('[data-offer="2"]').click();await sample(tag+'-refit');await page.keyboard.press('Escape');
   for(const kind of ['refitempty','refitdamage','refitnames']){
    await command('refit');await command(kind);await page.evaluate(()=>screen.selectTab('trade'));
    if(await page.locator('.oe-thread').evaluate(e=>e.open))await page.locator('.oe-thread summary').click();
    await page.locator('[data-offer="2"]').click();await sample(tag+'-'+kind);await shot(tag,kind);
    if(kind==='refitnames'){
     const first=page.locator('.oe-refit-piece:enabled').first();
     await first.focus();
     const full=await first.locator('.oe-refit-copy strong').textContent();
     check(tag+' full custom armor name stays available',full.length>90&&(await page.locator('.oe-tooltip').textContent()).startsWith(full+'\n'));
    }
    await page.keyboard.press('Escape');
   }
   await command('refit');await page.evaluate(()=>screen.selectTab('trade'));
   await page.locator('[data-offer="2"]').click();
   await page.locator('[data-refit-role="Donor"]:enabled').first().click();
   await page.locator('[data-refit-role="Recipient"]:enabled').first().click();
   await sample(tag+'-refit-selected');await shot(tag,'refit-selected');await page.keyboard.press('Escape');
   await command('reports');await command('longreports');await page.evaluate(()=>screen.selectTab('account'));await sample(tag+'-ledger-pages');
   check(tag+' populated ledger contains reports',await page.locator('.oe-report').count()>0);await shot(tag,'ledger');
   // The same production action classes own all conversation labels and states.
   for(const [choice,label] of [['exception','Back their claim'],['unresolved','Leave it open'],['correction','Send a correction'],['departure','Have her go']]){
    await command('collectionquote');await page.evaluate(([id,label])=>{const d=JSON.parse(JSON.stringify(lastResponse.View));d.Thread.Stage='example';d.Thread.Prompt='Prior job fact supplied for presentation only.';d.Thread.Options=[{ID:id,Label:label}];d.Thread.CanAdvance=true;screen.show(d);screen.selectTab('trade');screen.mWork.find('.oe-thread').prop('open',true);},[choice,label]);
    await sample(tag+'-thread-'+choice);
   }
   await textureStates(tag);
  }
  check('plate content stays within 1.5px horizontally and 2px vertically of the painted face center',outliers.length===0);
  check('no browser errors',errors.length===0);
  console.log('BUTTON ALIGNMENT PASS '+checks.length+' checks; '+samples.length+' view samples');
 } finally {
  fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,samples,outliers,errors,game_launched:false,native_gameplay_tested:false,
   limitations:['Browser geometry cannot close a human native optical-alignment finding.','Paging stock, the reserved claim, world coverage and prior-job thread endings use detached presentation data.']},null,2));
  await browser.close();
 }
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
