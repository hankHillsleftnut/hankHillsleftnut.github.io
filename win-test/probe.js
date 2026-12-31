/* put first in the page's head: times this load and sends the numbers back to the test server */
(()=>{const M={d:0,first:0,last:0,gap:0,gapAt:0,ent:[],scr:[]},now=()=>performance.now();let l=now(),t0=0,done=false;
(function f(){const n=now();if(n-l>M.gap&&!done&&!M.sc){M.gap=n-l;M.gapAt=l}l=n;setTimeout(f,0)})();
const P=window.WebGL2RenderingContext&&WebGL2RenderingContext.prototype;if(P){const o=P.drawArrays;P.drawArrays=function(...a){const n=now();if(!M.first&&this.canvas&&this.canvas.id==='gl'){M.first=n;const e=this.getExtension('WEBGL_debug_renderer_info');M.gpu=String(e?this.getParameter(e.UNMASKED_RENDERER_WEBGL):this.getParameter(this.RENDERER))}M.d++;const r=o.apply(this,a);if(this.canvas&&this.canvas.id==='gl')M.last=now();return r}}
let pr=0;(function g(t){if(pr){if(M.first&&t<M.first+2500&&t>M.first)M.ent.push(t-pr);else if(M.sc&&!M.scEnd)M.scr.push(t-pr)}pr=t;requestAnimationFrame(g)})(0);
/* the text counts as seen in the first drawn frame where the name is laid out, visible, and its letters have arrived */
(function h(){const e=document.getElementById('c-name');if(e&&e.getClientRects().length&&getComputedStyle(e).visibility==='visible'&&(!document.fonts||document.fonts.check('44px "Hedvig Letters Serif"')))requestAnimationFrame(()=>setTimeout(()=>{M.text=now()},0));else requestAnimationFrame(h)})();
const q=(a,p)=>{a=[...a].sort((x,y)=>x-y);return a.length?Math.round(a[Math.min(a.length-1,Math.floor(a.length*p))]):null};
const iv=setInterval(()=>{const n=now();if(!(M.first&&n-M.last>1500&&n-M.first>4000)&&n<170000)return;clearInterval(iv);
  M.settled=M.last;const H=document.documentElement.scrollHeight-innerHeight;M.sc=1;const s0=now();(function s(){const k=Math.min(1,(now()-s0)/4000);scrollTo(0,H*k);if(k<1)requestAnimationFrame(s);else{M.scEnd=1;done=true;
    const e=performance.getEntriesByName('first-contentful-paint')[0],r=v=>v?Math.round(v):null;
    fetch('/done',{method:'POST',body:JSON.stringify({paint:r(e&&e.startTime),text:r(M.text),gems:r(M.first),settled:r(M.settled),freeze:r(M.gap),freezeAt:r(M.gapAt),entN:M.ent.length,ent50:q(M.ent,.5),entMax:q(M.ent,1),scr50:q(M.scr,.5),scr99:q(M.scr,.99),scrMax:q(M.scr,1),w:innerWidth,h:innerHeight,dpr:devicePixelRatio,cores:navigator.hardwareConcurrency,gpu:(M.gpu||'none').slice(0,110),ua:navigator.userAgent.replace(/^Mozilla\/5.0 /,'').slice(0,150)})})}})()},100)})();
