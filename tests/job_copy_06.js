/* Four real saved job variants: readable production cards, terms and outcomes.
 * RPC uses production Squirrel/controller; meetings/combat/town entry are fixtures.
 * Scrolling within headless browser is allowed; this does not control the game. */
'use strict';
const fs=require('fs'),path=require('path');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const {chromium}=require(config.playwright);
const checks=[],failures=[],errors=[];
function check(name,value){checks.push(name);if(!value){failures.push(name);console.log('JOB COPY FAIL '+name);}}
const contexts=[
    {visit:1,broker:'The Factor',recovery:{name:'The Matched Halves',brief:'matching halves',won:'fit the halves kept by their owners'},dispatch:{name:'The Second Receipt',brief:'Two copies of one receipt',won:'second receipt will be held for a check'}},
    {visit:2,broker:'The Wayfinder',recovery:{name:'The Broken Route',brief:'passage claims',won:'send the waiting loads onward'},dispatch:{name:'The Closed Crossing',brief:'washed-out crossing',won:'dated warning to the waiting carriers'}}
];
(async()=>{
    const browser=await chromium.launch({executablePath:config.browser,headless:true});
    const page=await browser.newPage({viewport:{width:1280,height:720}});
    page.on('pageerror',e=>errors.push(e.stack));
    page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
    async function command(name){return page.evaluate(async name=>{const result=await rpc(name);screen.refresh(result.View);return result;},name);}
    async function openMeeting(context,size){
        await command('reset');if(context.visit===2)await command('next');
        await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(lastResponse.View);screen.selectTab('trade');},size.r);
    }
    // A paragraph may be taller than the viewport. Every line must wrap inside its
    // scroll window, and its final line must be reachable without truncation.
    async function textFits(selector,scrollSelector){return page.locator(selector).evaluate((element,scrollSelector)=>{
        const scroller=document.querySelector(scrollSelector),style=getComputedStyle(element);
        const range=document.createRange();range.selectNodeContents(element);
        const lines=[...range.getClientRects()].filter(r=>r.width>0&&r.height>0);
        const box=scroller.getBoundingClientRect();
        const wraps=element.scrollWidth<=element.clientWidth+1 && lines.every(r=>r.left>=box.left-1&&r.right<=box.right+1);
        const untruncated=style.webkitLineClamp==='none' && style.textOverflow!=='ellipsis' && element.clientHeight>=element.scrollHeight-1;
        const last=lines[lines.length-1];
        if(last)scroller.scrollTop+=last.bottom-box.bottom+10;
        const after=[...range.getClientRects()].filter(r=>r.width>0&&r.height>0).pop();
        const reachable=after&&after.top>=box.top-1&&after.bottom<=box.bottom+1;
        return {wraps,untruncated,reachable,lines:lines.length};
    },scrollSelector);}
    async function screenshot(name){await page.screenshot({path:path.join(config.output,name+'.png')});}
    try{
        await page.goto(config.url);await page.waitForFunction(()=>window.ready===true);await page.evaluate(()=>document.fonts.ready);
        for(const size of [{w:1280,h:720,r:10},{w:640,h:480,r:20}]){
            await page.setViewportSize({width:size.w,height:size.h});
            for(const context of contexts)for(const kind of ['recovery','dispatch']){
                const expected=context[kind],label=expected.name.toLowerCase().replace(/ /g,'-')+'-'+size.w+'x'+size.h+'-'+size.r;
                await openMeeting(context,size);
                check('actual saved broker '+label,await page.locator('.oe-broker-name').innerText()===context.broker);
                check('two retained quotes plus unavailable field report '+label,await page.locator('.oe-job').count()===3 && await page.locator('.oe-accept[data-job="verification"]').isDisabled());
                for(const cardKind of ['recovery','dispatch']){
                    const index=cardKind==='recovery'?0:1,card=page.locator('.oe-job').nth(index),definition=context[cardKind];
                    check('actual variant title '+cardKind+' '+label,await card.locator('h3').innerText()===definition.name);
                    check('actual substantive brief '+cardKind+' '+label,(await card.locator('p').innerText()).includes(definition.brief));
                    if(cardKind===kind){
                        await card.locator('h3').evaluate(e=>{const panel=document.querySelector('.oe-panel');panel.scrollTop+=e.getBoundingClientRect().top-panel.getBoundingClientRect().top-16;});
                        await screenshot('card-head-'+label);
                    }
                    // Use the actual card locator to add a temporary test-only marker.
                    await card.locator('p').evaluate(e=>e.setAttribute('data-job-copy-check','current'));
                    const fit=await textFits('[data-job-copy-check="current"]','.oe-panel');
                    check('whole brief wraps without clipping '+cardKind+' '+label,fit.wraps&&fit.untruncated&&fit.lines>1);
                    check('whole brief last line reachable '+cardKind+' '+label,fit.reachable);
                    if(cardKind===kind)await screenshot('card-terms-'+label);
                    await card.locator('p').evaluate(e=>e.removeAttribute('data-job-copy-check'));
                }
                await page.locator('.oe-accept[data-job="'+kind+'"]').click();
                const confirmation=await page.locator('.oe-confirm-box').innerText();
                check('confirmation names exact accepted variant '+label,confirmation.includes(expected.name)&&confirmation.includes(expected.brief));
                check('confirmation has exact shared failure/opportunity terms '+label,confirmation.includes('single opportunity')&&confirmation.includes(kind==='dispatch'?'Hohen':'Escaping target troops'));
                check('confirmation reward remains exact '+label,confirmation.includes(kind==='dispatch'?'Reward: 1 Tally.':'Reward: 2 Tallies.'));
                await page.locator('.oe-confirm-box').evaluate(e=>e.scrollTop=0);
                await screenshot('terms-head-'+label);
                const confirmFit=await textFits('.oe-confirm-box > p:first-of-type','.oe-confirm-box');
                check('all confirmation prose wraps without truncation '+label,confirmFit.wraps&&confirmFit.untruncated);
                check('confirmation final sentence remains reachable '+label,confirmFit.reachable);
                await page.locator('.oe-primary').scrollIntoViewIfNeeded();
                check('accept action reachable after long terms '+label,await page.locator('.oe-primary').evaluate(e=>{
                    const r=e.getBoundingClientRect(),box=e.closest('.oe-confirm-box').getBoundingClientRect();return r.left>=box.left-1&&r.right<=box.right+1&&r.top>=box.top-1&&r.bottom<=box.bottom+1&&!e.disabled;
                }));
                await screenshot('terms-actions-'+label);
                const revision=await page.evaluate(()=>lastResponse.View.Revision);
                await page.locator('.oe-primary').click();await page.waitForFunction(r=>lastResponse.View.Revision>r,revision);
                check('accepted title saved '+label,await page.evaluate(name=>lastResponse.View.JobName===name&&lastResponse.View.JobStatus==='active',expected.name));
                await command('reload');
                check('same-build reload retains accepted title '+label,await page.evaluate(name=>lastResponse.View.JobName===name,expected.name));
                await command(kind==='dispatch'?'deliver':'win');
                await page.evaluate(()=>screen.selectTab('account'));
                const obligation=await page.locator('.oe-obligation').innerText();
                check('actual earned complete outcome visible '+label,obligation.includes(expected.name)&&obligation.includes('Completed')&&obligation.includes(expected.won));
                check('outcome reward and receipt match '+label,await page.evaluate(args=>lastResponse.View.Balance===3+(args.kind==='dispatch'?1:2)&&lastResponse.View.Receipts[0].Reason.includes(args.name),{kind,name:expected.name}));
                const outcomeFit=await textFits('.oe-obligation','.oe-panel');
                check('complete outcome wraps and remains reachable '+label,outcomeFit.wraps&&outcomeFit.untruncated&&outcomeFit.reachable);
                await screenshot('outcome-'+label);
                await command('next');await page.evaluate(()=>screen.selectTab('account'));
                check('another broker does not rewrite completed story '+label,(await page.locator('.oe-obligation').innerText())===obligation);
            }
        }
        check('no frontend or RPC errors',errors.length===0&&await page.locator('#test-error').innerText()==='');
        if(failures.length)throw new Error(failures.length+' job copy regressions failed');
        console.log('JOB COPY06 PASS '+checks.length+' checks; four real saved variants, two browser scales, no game process');
    }finally{
        fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,failures,errors,game_launched:false,native_gameplay_tested:false},null,2));await browser.close();
    }
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
