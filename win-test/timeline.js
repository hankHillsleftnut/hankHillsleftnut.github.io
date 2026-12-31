(()=>{const T=window.__tl=[],n0=()=>performance.now();const log=(k,a,b)=>{if(b-a>4||/link|LINK|first/.test(k))T.push(`${Math.round(a)} +${Math.round(b-a)} ${k}`)};
const W=(P,k,nm)=>{const o=P[k];P[k]=function(...a){const t=n0(),r=o.apply(this,a);log(nm||k,t,n0());return r}};
const G=WebGL2RenderingContext.prototype;for(const k of['linkProgram','compileShader','texImage2D','generateMipmap','texSubImage2D','readPixels','finish'])W(G,k);
let d=0;const da=G.drawArrays;G.drawArrays=function(...a){const t=n0(),r=da.apply(this,a);if(d++<3)T.push(`${Math.round(t)} +${Math.round(n0()-t)} first drawArrays`);return r};
const gp=G.getProgramParameter;let seen=0;G.getProgramParameter=function(p,e){const t=n0(),r=gp.call(this,p,e);if(e===0x91B1&&r&&!seen++)T.push(`${Math.round(t)} COMPLETE`);if(e===this.LINK_STATUS)log('LINK_STATUS',t,n0());return r};
const C=CanvasRenderingContext2D.prototype;for(const k of['drawImage','fillRect','getImageData'])W(C,k);
const s=Object.getOwnPropertyDescriptor(HTMLImageElement.prototype,'src');Object.defineProperty(HTMLImageElement.prototype,'src',{...s,set(v){if(String(v).startsWith('blob:')){const t=n0();this.addEventListener('load',()=>T.push(`${Math.round(t)} +${Math.round(n0()-t)} svg image load`),{once:true})}s.set.call(this,v)}});
document.fonts.ready.then(()=>T.push(`${Math.round(n0())} fonts ready`));document.addEventListener('DOMContentLoaded',()=>T.push(`${Math.round(n0())} DCL`));
try{new PerformanceObserver(l=>l.getEntries().forEach(e=>T.push(`${Math.round(e.startTime)} +${Math.round(e.duration)} LONG TASK`))).observe({type:'longtask',buffered:true})}catch(e){}})();
