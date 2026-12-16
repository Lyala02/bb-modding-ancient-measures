/* Full-screen browser audit. Production frontend/controller; engine/data edges stay fixtures. */
'use strict';
const fs=require('fs'),path=require('path');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const {chromium}=require(config.playwright);
const checks=[],failures=[],errors=[];
function check(name,value){checks.push(name);if(!value){failures.push(name);console.log('AUDIT FAIL '+name);}}
(async()=>{
    const browser=await chromium.launch({executablePath:config.browser,headless:true});
    const page=await browser.newPage({viewport:{width:1440,height:1000}});
    page.on('pageerror',e=>errors.push(e.stack));page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
    async function command(name){return page.evaluate(async name=>{const r=await rpc(name);screen.refresh(r.View);return r;},name);}
    async function reset(){await command('reset');await page.evaluate(()=>screen.show(lastResponse.View));}
    try {
        await page.goto(config.url);await page.waitForFunction(()=>window.ready);
        await page.evaluate(()=>document.fonts.ready);
        check('market uses the native popup skin',await page.locator('.oe-panel').evaluate(e=>getComputedStyle(e).backgroundImage.includes('popup_background_600x300.png')));
        check('actions use the native button skin',await page.locator('.oe-close').evaluate(e=>getComputedStyle(e).backgroundImage.includes('button_02_default.png')));
        await page.locator('[data-offer="1"]').click();await command('targetgone'); // No revision update.
        await page.keyboard.press('Escape');
        await page.evaluate(async()=>{const r=await rpc('purchase',Object.assign(screen.request(),{Index:1}));screen.refresh(r.View);});
        await page.locator('[data-offer="2"]').click();
        check('unaffordable inspection disables commit',await page.locator('.oe-primary').isDisabled());
        await page.keyboard.press('Escape');await page.locator('.oe-accept[data-job="dispatch"]').click();
        check('free assignment has an accurate confirmation tooltip',!(await page.locator('.oe-primary').getAttribute('title')||'').includes('Insufficient'));
        await command('destinationgone');
        check('open assignment confirmation disables when destination becomes unavailable',await page.locator('.oe-primary').isDisabled());
        const before=await page.evaluate(()=>rpcCount);await page.evaluate(()=>screen.commit());
        check('disabled assignment confirmation sends no RPC',await page.evaluate(n=>rpcCount===n,before));
        // An obsolete enabled commit may have sent RPC on the baseline. Wait for its response.
        if(await page.evaluate(n=>rpcCount>n,before))await page.waitForFunction(()=>lastResponse.Result.OK===false);
        await reset();
        await page.locator('[data-offer="0"]').click();await page.locator('.oe-primary').focus();await command('targetgone');
        check('disabled purchase confirmation retains focus on cancel',await page.evaluate(()=>document.activeElement===screen.mCancel[0]));
        await page.keyboard.press('Escape');
        for(const bounded of [false,true]) {
            await reset();await command('reports');await command('longreports');
            if(bounded)await command('bounds');
            for(const size of [{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:1024,h:768,r:14},{w:800,h:600,r:16},{w:640,h:800,r:14},{w:640,h:480,r:20}]) {
                await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.refresh(lastResponse.View);},size.r);
                const label=(bounded?'bounds-':'normal-')+size.w+'x'+size.h+'-'+size.r;
                await page.evaluate(()=>{screen.selectTab('trade');$('.oe-panel').scrollTop(0);});
                const layout=await page.evaluate(()=>{
                    const panel=document.querySelector('.oe-panel'),head=document.querySelector('.oe-head'),aside=document.querySelector('.oe-aside'),balance=document.querySelector('.oe-balance'),copy=document.querySelector('.oe-offer-copy');
                    return {fits:panel.scrollWidth<=panel.clientWidth+1,head:head.scrollWidth<=head.clientWidth+1,balance:balance.scrollWidth<=balance.clientWidth+1,copy:copy.getBoundingClientRect().width,root:parseFloat(getComputedStyle(document.documentElement).fontSize),aside:aside.getBoundingClientRect().width};
                });
                check('market has no horizontal clipping '+label,layout.fits);
                check('header fits '+label,layout.head);
                check('wallet fits '+label,layout.balance);
                check('offer text remains readable '+label,layout.copy>=12*layout.root);
                if(!bounded && size.h/size.r>=30)check('first offer is visible without scrolling '+label,await page.locator('.oe-offer h3').first().evaluate(h=>h.getBoundingClientRect().bottom<=document.querySelector('.oe-panel').getBoundingClientRect().bottom));
                await page.screenshot({path:path.join(config.output,'market-'+label+'.png')});
                if(!bounded && size.w===800){
                    await page.locator('.oe-offer').first().scrollIntoViewIfNeeded();
                    await page.screenshot({path:path.join(config.output,'offers-'+label+'.png')});
                }
                await page.locator('[data-offer="1"]').click();
                check('confirmation content fits '+label,await page.locator('.oe-confirm-box').evaluate(box=>box.scrollWidth<=box.clientWidth+1));
                await page.screenshot({path:path.join(config.output,'confirm-'+label+'.png')});
                await page.keyboard.press('Escape');await page.locator('#oe-account-tab').click();
                check('account fits '+label,await page.locator('.oe-panel').evaluate(panel=>panel.scrollWidth<=panel.clientWidth+1));
                await page.locator('.oe-reports').scrollIntoViewIfNeeded();
                check('report text fits '+label,await page.locator('.oe-report').evaluateAll(cards=>cards.every(c=>c.scrollWidth<=c.clientWidth+1)));
                await page.screenshot({path:path.join(config.output,'reports-'+label+'.png')});
            }
        }
        for(const bounded of [false,true]) {
            await command('refit');if(bounded)await command('refitnames');await page.evaluate(()=>screen.show(lastResponse.View));
            for(const size of [{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:1024,h:768,r:14},{w:800,h:600,r:16},{w:640,h:800,r:14},{w:640,h:480,r:20}]) {
                await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.refresh(lastResponse.View);},size.r);
                await page.locator('[data-offer="2"]').click();
                await page.locator('[data-refit-role="Donor"]:enabled').first().click();await page.locator('[data-refit-role="Recipient"]:enabled').first().click();
                const label=(bounded?'bounds-':'normal-')+size.w+'x'+size.h+'-'+size.r;
                check('refitting confirmation fits '+label,await page.locator('.oe-confirm-box').evaluate(box=>box.scrollWidth<=box.clientWidth+1 && box.getBoundingClientRect().right<=innerWidth));
                check('refitting selectors fit '+label,await page.locator('.oe-refit-list').evaluateAll(lists=>lists.every(list=>list.scrollWidth<=list.clientWidth+1)));
                check('refitting buttons fit '+label,await page.locator('.oe-refit-piece').evaluateAll(buttons=>buttons.every(button=>button.scrollWidth<=button.clientWidth+1)));
                check('whole refitting cards fit their scroll window '+label,await page.locator('.oe-refit-piece').evaluateAll(buttons=>buttons.every(button=>button.getBoundingClientRect().height<=button.parentElement.clientHeight+1)));
                check('refitting copy remains readable '+label,await page.locator('.oe-refit-copy').evaluateAll(copies=>copies.every(copy=>copy.getBoundingClientRect().width>=8*parseFloat(getComputedStyle(document.documentElement).fontSize))));
                check('refitting summary wraps '+label,await page.locator('.oe-refit-preview').evaluate(preview=>preview.scrollWidth<=preview.clientWidth+1));
                await page.waitForFunction(()=>[...document.querySelectorAll('.oe-refit img')].every(i=>i.complete && i.naturalWidth>0));
                check('native armor and attachment overlays resolve '+label,await page.locator('.oe-refit img').count()>=5);
                check('eligible refit remains reachable '+label,await page.locator('.oe-primary').isEnabled());
                await page.locator('.oe-refit-columns').scrollIntoViewIfNeeded();
                await page.screenshot({path:path.join(config.output,'refitting-'+label+'.png')});
                await page.keyboard.press('Escape');
            }
        }
        // Each column has independent scroll state. Choosing in one must not lose the other.
        await page.setViewportSize({width:1280,height:720});
        await page.evaluate(()=>document.documentElement.style.fontSize='10px');
        await command('refitcrowded');await page.evaluate(()=>screen.show(lastResponse.View));
        await page.locator('[data-offer="2"]').click();
        check('refitting opens at its heading',await page.locator('#oe-confirm-title').evaluate(h=>h.getBoundingClientRect().top>=document.querySelector('.oe-confirm-box').getBoundingClientRect().top));
        await page.locator('[data-refit-role="Donor"]:enabled').last().click();
        const donorScroll=await page.locator('.oe-refit-list').first().evaluate(list=>list.scrollTop);
        await page.locator('[data-refit-role="Recipient"]:enabled').last().click();
        check('choosing a recipient preserves donor scroll',await page.locator('.oe-refit-list').first().evaluate((list,top)=>Math.abs(list.scrollTop-top)<2,donorScroll));
        await page.locator('.oe-confirm-actions button').first().focus();
        await page.locator('.oe-refit-list').evaluateAll(lists=>lists.forEach(list=>list.scrollTop=list.scrollHeight));
        const refreshedScrolls=await page.locator('.oe-refit-list').evaluateAll(lists=>lists.map(list=>list.scrollTop));
        // A notice-only update is a real render, with unchanged inventory/selection authority.
        await page.evaluate(()=>{const data=JSON.parse(JSON.stringify(lastResponse.View));data.Notice+=' Audit refresh.';screen.refresh(data);});
        check('refit refresh preserves both list positions',await page.locator('.oe-refit-list').evaluateAll((lists,positions)=>lists.every((list,i)=>Math.abs(list.scrollTop-positions[i])<2),refreshedScrolls));
        check('disabled armor explanations retain readable contrast',await page.locator('.oe-refit-piece:disabled').first().evaluate(button=>{
            const rgb=value=>value.match(/[\d.]+/g).slice(0,3).map(Number);
            const mix=(a,b,alpha)=>a.map((v,i)=>v*alpha+b[i]*(1-alpha));
            const luminance=color=>color.map(v=>{v/=255;return v<=0.04045?v/12.92:Math.pow((v+0.055)/1.055,2.4);}).reduce((v,c,i)=>v+c*[0.2126,0.7152,0.0722][i],0);
            const style=getComputedStyle(button),back=rgb(getComputedStyle(document.querySelector('.oe-confirm-box')).backgroundColor);
            const opacity=parseFloat(style.opacity),foreground=mix(rgb(style.color),back,opacity),background=mix(rgb(style.backgroundColor),back,opacity);
            const a=luminance(background),b=luminance(foreground);
            return (Math.max(a,b)+0.05)/(Math.min(a,b)+0.05)>=4.5;
        }));
        check('preview distinguishes the chosen stash positions',await page.locator('.oe-refit-preview').evaluate(preview=>preview.textContent.includes('stash 34') && preview.textContent.includes('stash 36')));
        await page.screenshot({path:path.join(config.output,'refitting-crowded-selections.png')});
        await page.keyboard.press('Escape');
        await command('refit');await page.evaluate(()=>screen.show(lastResponse.View));await page.locator('[data-offer="2"]').click();
        await page.locator('[data-refit-role="Donor"]:enabled').click();await command('refitdamage');
        check('withdrawn focused piece moves to visible Cancel',await page.locator('.oe-confirm-actions button').first().evaluate(button=>{
            const action=button.getBoundingClientRect(),box=document.querySelector('.oe-confirm-box').getBoundingClientRect();
            return document.activeElement===button && action.top>=box.top && action.bottom<=box.bottom;
        }));
        await page.keyboard.press('Escape');
        for(const size of [{w:1280,h:720,r:10},{w:640,h:480,r:20}]) {
            await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>document.documentElement.style.fontSize=r+'px',size.r);
            await command('refitempty');await page.evaluate(()=>screen.show(lastResponse.View));await page.locator('[data-offer="2"]').click();
            const label=size.w+'x'+size.h+'-'+size.r,before=await page.evaluate(()=>rpcCount);
            check('empty stash explains both pickers '+label,await page.locator('.oe-refit-list').evaluateAll(lists=>lists.length===2 && lists.every(list=>list.textContent.includes('No body armor'))));
            check('empty stash cannot confirm '+label,await page.locator('.oe-primary').isDisabled());
            await page.keyboard.press('Tab');await page.keyboard.press('Tab');
            check('empty picker keeps keyboard on its only enabled action '+label,await page.evaluate(()=>document.activeElement===screen.mCancel[0]));
            await page.locator('.oe-refit-columns').scrollIntoViewIfNeeded();await page.screenshot({path:path.join(config.output,'refitting-empty-'+label+'.png')});
            await page.keyboard.press('Escape');
            check('empty inspection and cancellation send no transaction '+label,await page.evaluate(n=>rpcCount===n && lastResponse.View.Balance===3 && lastResponse.Gear.length===0,before));
        }
        for(const bounded of [false,true])for(const size of [{w:1280,h:720,r:10},{w:1280,h:720,r:18},{w:1024,h:768,r:14},{w:800,h:600,r:16},{w:640,h:800,r:14},{w:640,h:480,r:20}]) {
            await page.setViewportSize({width:size.w,height:size.h});await page.evaluate(r=>document.documentElement.style.fontSize=r+'px',size.r);
            await command(bounded?'refitcrowdednames':'refitcrowded');await page.evaluate(()=>screen.show(lastResponse.View));
            await page.locator('[data-offer="2"]').click();
            const label=(bounded?'bounds-':'normal-')+size.w+'x'+size.h+'-'+size.r;
            check('crowded refitting opens with visible terms '+label,await page.locator('#oe-confirm-title').evaluate(h=>{
                const title=h.getBoundingClientRect(),box=document.querySelector('.oe-confirm-box').getBoundingClientRect();
                return document.activeElement===h && title.top>=box.top && title.bottom<=box.bottom;
            }));
            await page.screenshot({path:path.join(config.output,'crowded-entry-'+label+'.png')});
            await page.keyboard.press('Tab');
            check('keyboard enters the donor picker from the heading '+label,await page.evaluate(()=>document.activeElement.getAttribute('data-refit-role')==='Donor'));
            await page.keyboard.press('Shift+Tab');
            check('keyboard stays inside refitting when cycling backwards '+label,await page.evaluate(()=>document.activeElement===screen.mCancel[0]));
            await page.locator('[data-refit-role="Donor"]:enabled').last().click();
            const top=await page.locator('.oe-refit-list').first().evaluate(list=>list.scrollTop);
            await page.locator('[data-refit-role="Recipient"]:enabled').last().click();
            check('crowded donor scroll survives recipient choice '+label,await page.locator('.oe-refit-list').first().evaluate((list,expected)=>expected>0 && Math.abs(list.scrollTop-expected)<2,top));
            check('crowded selected cards remain in their list windows '+label,await page.locator('.oe-refit-piece[aria-pressed="true"]').evaluateAll(buttons=>buttons.length===2 && buttons.every(button=>{
                const card=button.getBoundingClientRect(),list=button.parentElement.getBoundingClientRect();return card.top>=list.top-1 && card.bottom<=list.bottom+1;
            })));
            check('crowded review names both exact positions '+label,await page.locator('.oe-refit-preview').evaluate(preview=>preview.textContent.includes('Donor (stash 34)') && preview.textContent.includes('Recipient (stash 36)')));
            check('crowded refitting keeps full names available '+label,await page.locator('[data-refit-role="Recipient"][aria-pressed="true"]').evaluate(button=>button.title.includes(screen.mData.Refit.Recipients[35].Name)));
            await page.screenshot({path:path.join(config.output,'crowded-selection-'+label+'.png')});
            await page.keyboard.press('Tab');await page.keyboard.press('Tab');
            check('keyboard reaches enabled refitting confirmation '+label,await page.evaluate(()=>document.activeElement===screen.mCommit[0] && !screen.mCommit[0].disabled));
            const focusBounds=await page.locator('.oe-primary').evaluate(button=>{
                const action=button.getBoundingClientRect(),box=document.querySelector('.oe-confirm-box').getBoundingClientRect();
                return {top:action.top,bottom:action.bottom,boxTop:box.top,boxBottom:box.bottom};
            });
            // Scroll offsets are integer CSS pixels; transformed dialog bounds
            // can differ by a fraction at scaled roots (observed 0.20â€“0.43px).
            check('confirmation buttons scroll into the dialog viewport '+label,focusBounds.top>=focusBounds.boxTop-1 && focusBounds.bottom<=focusBounds.boxBottom+1);
            check('confirmation focus indicator fits inside its visible button '+label,await page.locator('.oe-primary').evaluate(button=>{
                const style=getComputedStyle(button);return parseFloat(style.outlineOffset)+parseFloat(style.outlineWidth)<=0;
            }));
            await page.screenshot({path:path.join(config.output,'crowded-review-'+label+'.png')});
            await page.keyboard.press('Enter');await page.waitForFunction(()=>lastResponse.View.Offers[2].Status==='sold');
            check('crowded full-stash keyboard purchase conserves gear and charges once '+label,await page.evaluate(()=>lastResponse.Gear.length===36 && lastResponse.Slots===0 && lastResponse.View.Balance===2 && lastResponse.Gear[33].Upgrade==='' && lastResponse.Gear[35].Upgrade==='armor_upgrade.joint_cover'));
        }
        check('no browser or RPC errors',errors.length===0 && await page.locator('#test-error').innerText()==='');
        if(failures.length)throw new Error(failures.length+' visual/UI regressions failed');
        console.log('VISUAL AUDIT PASS '+checks.length+' checks');
    } finally {
        fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,failures,errors,game_launched:false,native_gameplay_tested:false},null,2));await browser.close();
    }
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
