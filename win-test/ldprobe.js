{const m=window.matchMedia.bind(window);window.matchMedia=q=>m(/reduced-motion/.test(q)?'not all':q)}
(()=>{const R={};const t0=performance.now();let l=0,g=[],home=0;const tick=n=>{if(l&&window.LDP&&LDP.T0)g.push(n-l);l=n;
const c=document.querySelector('#col>.top')||document.querySelector('#col>*');if(c&&!R.text&&!document.body.classList.contains('fw')&&+getComputedStyle(c).opacity>.5)R.text=Math.round(n);
if(window.LDP&&LDP.log&&LDP.log.home&&!home)home=n;const cv=document.getElementById('gl');
if(!R.sent&&(home&&n>home+1800||n>20000)){R.sent=1;const p=performance.getEntriesByType('paint').find(e=>e.name==='first-contentful-paint'),e=(()=>{try{const x=document.createElement('canvas').getContext('webgl2'),d=x.getExtension('WEBGL_debug_renderer_info');return String(x.getParameter(d?d.UNMASKED_RENDERER_WEBGL:x.RENDERER)).slice(0,60)}catch(e){return 'none'}})();
g.sort((a,b)=>a-b);const o={gpu:e,w:innerWidth,h:innerHeight,d:devicePixelRatio,fcp:p?Math.round(p.startTime):0,T0:window.LDP?Math.round(LDP.T0):0,text:R.text,log:window.LDP&&LDP.log,f50:+(g[g.length>>1]||0).toFixed(1),f99:Math.round(g[Math.floor(g.length*.99)]||0),fm:Math.round(g[g.length-1]||0),n:g.length,still:/still\.webp/.test((document.getElementById('gfb')||{}).currentSrc||'')};fetch('/done',{method:'POST',body:JSON.stringify(o)})}
requestAnimationFrame(tick)};requestAnimationFrame(tick)})();
