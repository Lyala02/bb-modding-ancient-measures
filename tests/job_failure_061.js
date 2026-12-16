/* Production failure controller/banner/account. Spawn fault is a CLI fixture. */
'use strict';
const fs=require('fs'),path=require('path');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const {chromium}=require(config.playwright);
const checks=[],failures=[],errors=[];
function check(name,value){checks.push(name);if(!value){failures.push(name);console.log('FAIL '+name);}}
(async()=>{
    const browser=await chromium.launch({executablePath:config.browser,headless:true});
    const page=await browser.newPage({viewport:{width:1280,height:720}});
    page.on('pageerror',e=>errors.push(e.stack));page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
    async function command(name){return page.evaluate(async name=>{const result=await rpc(name);screen.refresh(result.View);return result;},name);}
    async function textFits(selector){return page.locator(selector).evaluate(element=>{
        const scroller=document.querySelector('.oe-panel'),style=getComputedStyle(element),box=scroller.getBoundingClientRect();
        const range=document.createRange();range.selectNodeContents(element);
        const lines=[...range.getClientRects()].filter(r=>r.width>0&&r.height>0);
        const wraps=element.scrollWidth<=element.clientWidth+1&&lines.every(r=>r.left>=box.left-1&&r.right<=box.right+1);
        const untruncated=style.webkitLineClamp==='none'&&style.textOverflow!=='ellipsis'&&element.clientHeight>=element.scrollHeight-1;
        const last=lines[lines.length-1];if(last)scroller.scrollTop+=last.bottom-box.bottom+10;
        const after=[...range.getClientRects()].filter(r=>r.width>0&&r.height>0).pop();
        return wraps&&untruncated&&after&&after.top>=box.top-1&&after.bottom<=box.bottom+1;
    });}
    try{
        await page.goto(config.url);await page.waitForFunction(()=>window.ready===true);await page.evaluate(()=>document.fonts.ready);
        for(const size of [{w:1280,h:720,r:10},{w:640,h:480,r:20}])for(const visit of [1,2])for(const wallet of [0,3]){
            const name=visit===1?'The Matched Halves':'The Broken Route',label=`${visit}-${wallet}-${size.w}x${size.h}-${size.r}`;
            await page.setViewportSize({width:size.w,height:size.h});await command('reset');if(visit===2)await command('next');if(wallet===0)await command('drain');
            await page.evaluate(r=>{document.documentElement.style.fontSize=r+'px';screen.show(lastResponse.View);screen.selectTab('trade');},size.r);
            const before=await page.evaluate(()=>({Balance:lastResponse.View.Balance,Earned:lastResponse.View.Earned,Spent:lastResponse.View.Spent,Receipts:lastResponse.View.Receipts}));
            const result=await command('spawnfail');
            check('controller refuses placement '+label,result.Result.OK===false&&result.View.JobStatus==='failed');
            check('accepted context is exact '+label,result.View.JobName===name&&result.View.JobResult.length>40);
            check('wallet and all receipts unchanged '+label,JSON.stringify({Balance:result.View.Balance,Earned:result.View.Earned,Spent:result.View.Spent,Receipts:result.View.Receipts})===JSON.stringify(before));
            const banner=await page.locator('.oe-notice').innerText();
            check('visible banner includes accepted brief and whole unpaid result '+label,banner.includes(name)&&banner.includes(result.View.JobResult));
            check('visible banner names failed recovery and no payment '+label,banner.includes('recovery assignment could not be completed')&&banner.includes('No Tallies were paid.')&&!banner.includes('courier assignment')&&!banner.includes('failed to form'));
            check('whole banner wraps and its last line is reachable '+label,await textFits('.oe-notice'));
            await page.screenshot({path:path.join(config.output,'banner-'+label+'.png')});
            await page.locator('#oe-account-tab').click();const account=await page.locator('.oe-obligation').innerText();
            check('account agrees on failed accepted brief '+label,account.includes(name)&&account.includes('Failed')&&account.includes(result.View.JobResult));
            check('whole account result remains reachable '+label,await textFits('.oe-obligation'));
            await command('reload');check('reload retains whole banner and account '+label,await page.locator('.oe-notice').innerText()===banner&&(await page.locator('.oe-obligation').innerText())===account);
            await command('next');check('later broker retains accepted unpaid account '+label,(await page.locator('.oe-obligation').innerText())===account&&await page.evaluate(()=>lastResponse.View.JobAvailable));
        }
        check('no frontend or RPC errors',errors.length===0&&await page.locator('#test-error').innerText()==='');
        if(failures.length)throw new Error(failures.length+' failure-banner regressions failed');
        console.log('JOB FAILURE061 PASS '+checks.length+' checks; both recovery briefs, zero/funded wallets and two text scales');
    }finally{
        fs.writeFileSync(path.join(config.output,'report.json'),JSON.stringify({checks,failures,errors,game_launched:false,native_gameplay_tested:false},null,2));await browser.close();
    }
})().catch(e=>{console.error(e.stack);process.exitCode=1;});
