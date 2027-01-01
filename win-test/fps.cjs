// How evenly does the homepage's gem loader run on this computer? Opens Chrome with its own temporary profile, prints numbers, closes it. Touches nothing else.
// node win-test/fps.cjs [loads] [versions] [chrome|safari-url]
const http=require('http'),fs=require('fs'),path=require('path'),os=require('os'),{spawn}=require('child_process');
const N=+(process.argv[2]||4),V=(process.argv[3]||'now').split(','),ROOT=path.resolve(__dirname,'../gems'),PORT=8899;
const ty={html:'text/html',js:'text/javascript',webp:'image/webp',woff2:'font/woff2',png:'image/png',ico:'image/x-icon',mp3:'audio/mpeg',jpg:'image/jpeg'},wait=ms=>new Promise(r=>setTimeout(r,ms));
const head=`<script>{const m=matchMedia.bind(window);window.matchMedia=q=>m(/reduced-motion/.test(q)?'not all':q);window.__G=[];let l=0;const f=n=>{if(l)__G.push([n,n-l]);l=n;requestAnimationFrame(f)};requestAnimationFrame(f)}</script>`;
const tail=`<script>(async()=>{const W=ms=>new Promise(r=>setTimeout(r,ms)),Q=new URLSearchParams(location.search);const t0=performance.now();while(!(window.LDP&&LDP.log&&LDP.log.home)&&performance.now()-t0<20000)await W(100);await W(1500);
const L=window.LDP&&LDP.log||{},md=a=>{a=[...a].sort((x,y)=>x-y);return a.length?+a[a.length>>1].toFixed(1):0};const seg=(a,b)=>{const g=__G.filter(x=>x[0]>a+2&&x[0]<=b).map(x=>x[1]);const m=md(__G.slice(-60).map(x=>x[1]));return{n:g.length,med:md(g),hz:m,late:g.filter(x=>x>m*1.5).length,worst:+Math.max(0,...g).toFixed(1),at:__G.filter(x=>x[0]>a+2&&x[0]<=b&&x[1]>m*1.5).map(x=>Math.round(x[0]-a)+':'+Math.round(x[1])).slice(0,14).join(' ')}};
const o={w:innerWidth,h:innerHeight,dpr:devicePixelRatio,ua:navigator.userAgent.slice(-60),log:L,step:0};
try{o.step=__E('LD.step');o.base=__E('LD.base');o.cv=__E('[cv.width,cv.height]')}catch(e){o.err=e.message}
if(L.live){o.relay=seg(L.live,L.fly);o.flight=seg(L.fly,L.home)}else o.ink=seg(L.ink||0,L['ink done']||0);o.open=seg(L.home||0,(L.home||0)+1400);
if(Q.get('cost'))try{o.cost=__E(\`(()=>{const one=new Uint8Array(4),fin=()=>gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,one),kp=[LD.step,LD.cap,LD.sh,LD.tl,LD.lg],R={};raf=1;LD.cap=2;LD.lg=undefined;const tl=LD.off1(2);LD.tl=tl;const med=a=>{a.sort((x,y)=>x-y);return +a[a.length>>1].toFixed(2)};
 const run=(t,go,s)=>{LD.step=s;const a=[],c=[];for(let i=0;i<9;i++){const q=performance.now();LD.paint(t,go);c.push(performance.now()-q);fin();a.push(performance.now()-q)}return med(a)+'/'+med(c)};
 const w=performance.now();while(performance.now()-w<500){LD.paint(.6,0);fin()}
 for(const[n,t,go]of[['relay face',.55,0],['relay edge',.70,0],['fly .1',tl+.1,tl],['fly .3',tl+.3,tl],['fly .5',tl+.5,tl],['fly .8',tl+.8,tl],['fly 1.4',tl+1.4,tl]])R[n]=[0,1,2,3].map(s=>run(t,go,s)).join('  ');
 [LD.step,LD.cap,LD.sh,LD.tl,LD.lg]=kp;return R})()\`)}catch(e){o.cost=e.message}
await fetch('/done',{method:'POST',body:JSON.stringify(o)});document.title='done'})()</script>`;
let got=null;
http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);if(u==='/done'){let b='';q.on('data',d=>b+=d);q.on('end',()=>{r.end('ok');got&&got(JSON.parse(b));got=null});return}if(u==='/blank'){r.writeHead(200,{'content-type':'text/html'});return r.end('<title>ready</title>')}
  const m=/^\/v\/(\w+)\/(.*)$/.exec(u);if(!m){r.writeHead(404);return r.end()}let f=path.join(ROOT,'v',m[1],m[2]||'index.html');if(!fs.existsSync(f))f=path.join(ROOT,m[2]);if(!path.resolve(f).startsWith(ROOT)){r.writeHead(404);return r.end()}
  fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}if(f.endsWith('index.html'))b=b.toString().replace('<head>',()=>'<head>'+head).replace('function grab',()=>'window.__E=c=>eval(c);function grab').replace('</body>',()=>tail+'</body>');r.writeHead(200,{'content-type':ty[f.split('.').pop()]||'application/octet-stream','cache-control':'no-store'});r.end(b)})}).listen(PORT,'127.0.0.1',async()=>{
  const exe=['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome','C:/Program Files/Google/Chrome/Application/chrome.exe','/usr/bin/google-chrome'].find(p=>fs.existsSync(p));
  for(let i=0;i<N;i++)for(const v of V){const d=fs.mkdtempSync(path.join(os.tmpdir(),'gemfps-')),a=['--user-data-dir='+d,'--no-first-run','--no-default-browser-check','--window-size=1440,900','--ignore-gpu-blocklist'];if(process.env.X)a.push(...process.env.X.split(' '));
    const U=`http://localhost:${PORT}/v/${v}/?load=1${process.env.Q||''}${i===N-1?'&cost=1':''}`,w=new Promise(r=>got=r);const p=spawn(exe,[...a,process.env.ONE?U:`http://localhost:${PORT}/blank`],{stdio:'ignore'});if(!process.env.ONE){await wait(3500);spawn(exe,[...a,U],{stdio:'ignore'})}
    const o=await Promise.race([w,wait(45000)]);console.log(v,JSON.stringify(o||'no answer'));if(process.env.CI)console.log(`::notice title=${v} ${i}::${JSON.stringify(o||'no answer')}`);p.kill();await wait(1200);try{fs.rmSync(d,{recursive:true,force:true})}catch(e){}}
  process.exit()});
