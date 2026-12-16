'use strict';
exports.run=async function({page,check,shot,command,show}){
 await command('collectionquote');await show('trade');
 await page.locator('.oe-thread summary').click();await page.locator('.oe-thread-choice').first().click();await page.waitForFunction(()=>lastResponse.View.Thread.Stage==='claim');
 await page.locator('.oe-thread summary').click();
 await page.setViewportSize({width:640,height:480});await page.evaluate(()=>{document.documentElement.style.fontSize='20px';screen.layout();});
 const icon=page.locator('.oe-accept[data-plan="carry"]');await page.waitForFunction(()=>!screen.mBusy);await page.waitForTimeout(100);await icon.hover();await icon.focus();
 const measured=await page.locator('.oe-tooltip').evaluate(e=>({scroll:e.scrollHeight,height:e.clientHeight,text:e.textContent}));
 check('production collection terms overflow at the supported large UI scale '+JSON.stringify(measured),measured.scroll>measured.height+1);
 await page.keyboard.press('End');
 check('focused overflowing terms are readable to the end',await page.locator('.oe-tooltip').evaluate(e=>e.scrollTop+e.clientHeight>=e.scrollHeight-2));
 await page.keyboard.press('Home');
 check('Home returns the tooltip to its beginning',await page.locator('.oe-tooltip').evaluate(e=>e.scrollTop===0));
 await shot('long-collection-tooltip-keyboard');
 await icon.hover();await page.mouse.wheel(0,500);await page.waitForFunction(()=>screen.mTooltip.scrollTop()>0);
 check('wheel over the owner reads the long tooltip',await page.locator('.oe-tooltip').isVisible());
 check('paper preserves action click-through',await page.locator('.oe-tooltip').evaluate(e=>getComputedStyle(e).pointerEvents==='none'));
 await page.mouse.move(0,0);await command('reset');await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');await show('trade');
};
