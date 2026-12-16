/* Production frontend + installed MSU/native skin. Synthetic public rows; backend tested separately. */
'use strict';
const fs=require('fs'),path=require('path'),assert=require('assert');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),{chromium}=require(config.playwright);
const checks=[],errors=[];function check(name,value){assert.ok(value,name);checks.push(name);}
(async()=>{
    const browser=await chromium.launch({executablePath:config.browser,headless:true});
    const page=await browser.newPage({viewport:{width:1600,height:900}});
    page.on('pageerror',error=>errors.push(error.stack));page.on('console',message=>{if(message.type()==='error')errors.push(message.text());});
    try {
        await page.goto(config.url);await page.waitForFunction(()=>window.ready);await page.evaluate(()=>document.fonts.ready);
        await page.evaluate(()=>{
            window.catalogueView=JSON.parse(JSON.stringify(lastResponse.View));
            const ids=['narrowblade','blackwood_bow','mail_gussets','stillhand_draught','close_cast_net','rivet_hammer'];
            catalogueView.Goods=ids.map((id,i)=>({Channel:'goods',Index:i,Kind:'item',Name:id.replace(/_/g,' '),Icon:'ui/items/old_exchange/'+id+'_70x70.png',Price:i===3||i===4?1:3,Status:'open',Text:'An Exchange consignment. Inspect its terms before honoring the claim.',Details:'Exact saved profile. No hidden provider data is sent to this view.',Slots:i===3?2:1,Reason:'',CanBuy:true,CanInspect:true}));
            catalogueView.Orders=[{Channel:'order',Index:'mod_example:sealed_compass',Kind:'item',Name:'Sealed Compass',Icon:'ui/items/misc/inventory_ledger_item.png',Price:0,Status:'open',Text:'A reserved claim, held for your company.',Details:'A sealed case. Contents remain private.',Slots:1,Reason:'',CanBuy:true,CanInspect:true}];
            screen.show(catalogueView);window.stockRequests=[];
            SQ.call=function(handle,method,data){if(method==='onPurchase')stockRequests.push({Method:method,Data:data});};
        });
        check('three real navigation tabs',await page.locator('.oe-tabs button:visible').count()===3);
        check('goods opens on three-row first page',await page.locator('#oe-goods').isVisible()&&await page.locator('.oe-goods-offers .oe-offer').count()===3);
        check('services do not occupy goods slots',await page.locator('#oe-goods .oe-work').count()===0);
        await page.locator('.oe-pages button').last().click();
        check('second page shows saved remaining rows',(await page.locator('.oe-goods-offers').innerText()).includes('stillhand draught')&&await page.locator('.oe-goods-offers .oe-offer').count()===3);
        await page.locator('[data-stock-row="3"]').click();
        check('two-bottle quantity remains explicit',(await page.locator('.oe-confirm-box').innerText()).includes('stillhand draught')&&await page.locator('.oe-primary').isEnabled());
        await page.locator('.oe-primary').click();
        check('only authoritative row identity reaches purchase',await page.evaluate(()=>{const r=stockRequests[0];return r.Method==='onPurchase'&&r.Data.Channel==='goods'&&r.Data.Index===3&&!('Price'in r.Data)&&!('Script'in r.Data)&&!('Data'in r.Data);}));
        await page.evaluate(()=>{screen.mBusy=false;screen.show(catalogueView);});
        await page.locator('.oe-goods-navigation button').click();await page.locator('[data-stock-channel="order"]').click();
        check('free reserved order is inspectable',(await page.locator('.oe-confirm-box').innerText()).includes('Sealed Compass'));
        await page.locator('.oe-primary').click();
        check('string order identity is not converted into an index',await page.evaluate(()=>{const r=stockRequests[1];return r.Data.Channel==='order'&&r.Data.Index==='mod_example:sealed_compass';}));
        for(const size of [{w:1600,h:900,r:10},{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:1024,h:768,r:14},{w:800,h:600,r:16}]) {
            await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.mBusy=false;screen.show(catalogueView);},size.r);
            const label=size.w+'x'+size.h+'-'+size.r;
            check('no horizontal overflow '+label,await page.locator('.oe-panel').evaluate(e=>e.scrollWidth<=e.clientWidth+1));
            check('three tab buttons have separate bounds '+label,await page.locator('.oe-tabs').evaluate(e=>{const b=[...e.querySelectorAll('button')].map(x=>x.getBoundingClientRect());return b.every((a,i)=>b.every((c,j)=>i===j||a.right<=c.left+.5||c.right<=a.left+.5||a.bottom<=c.top+.5||c.bottom<=a.top+.5));}));
            for(const tab of ['goods','trade','account']) {
                await page.evaluate(tab=>screen.selectTab(tab),tab);
                check('correct panel for '+tab+' '+label,await page.locator('#oe-'+tab).isVisible());
                if(tab==='account')check('receipt text overrides native black table inheritance '+label,await page.locator('.oe-receipts th,.oe-receipts td').evaluateAll(rows=>rows.length>0&&rows.every(e=>getComputedStyle(e).color==='rgb(217, 206, 177)')));
                await page.screenshot({path:path.join(config.output,tab+'-'+label+'.png')});
            }
        }
        check('no browser errors or missing assets',errors.length===0);
        console.log('CATALOGUE BROWSER PASS '+checks.length+' checks');
    } finally {fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,errors,game_launched:false,native_gameplay_tested:false,backend:'synthetic public projections; production backend exercised by Squirrel/native suites'},null,2));await browser.close();}
})().catch(error=>{console.error(error.stack);process.exitCode=1;});
