// Films the live page loading in real Chrome on Windows, limited to a number of processor cores (and slower page script for "low").
const {chromium}=require('playwright-core');const fs=require('fs'),path=require('path'),os=require('os'),{spawn,execFileSync}=require('child_process');
const kind=process.argv[2],LOW=kind==='low',ONE=kind==='one',OUT=path.join(__dirname,'out');fs.mkdirSync(OUT,{recursive:true});
const http=require('http'),ROOT=path.resolve(__dirname,'..'),ty={html:'text/html',js:'text/javascript',webp:'image/webp',woff2:'font/woff2',css:'text/css',png:'image/png'};
http.createServer((q,r)=>{fs.readFile(path.join(ROOT,decodeURIComponent(q.url.split('?')[0])),(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':ty[q.url.split('?')[0].split('.').pop()]||'application/octet-stream'});r.end(b)})}).listen(8899);
const say=(t,m)=>console.log(`::notice title=${t}::${m}`),wait=ms=>new Promise(r=>setTimeout(r,ms));
const aff=m=>execFileSync('powershell',['-NoProfile','-Command',`(Get-Process -Id ${process.pid}).ProcessorAffinity=${m}`]);
(async()=>{try{
  const rows=[];
  for(let run=1;run<=4;run++)for(const V of['loader']){const URL_='http://localhost:8899/gems/index.html';
    aff(ONE?1:3); // Chrome and all its helpers inherit this: 2 cores, or 1 for "one"
    const c=await chromium.launchPersistentContext(fs.mkdtempSync(path.join(os.tmpdir(),'cr-')),{channel:'chrome',headless:false,viewport:null,chromiumSandbox:true,ignoreDefaultArgs:['--enable-automation'],
      args:['--start-maximized','--use-gl=angle','--use-angle=d3d11','--ignore-gpu-blocklist','--disable-gpu-watchdog','--disable-gpu-compositing','--disable-accelerated-2d-canvas','--disable-features=CalculateNativeWinOcclusion']});
    aff(8); // the recorder and this script use the last core
    await c.route(/cloudflareinsights/,r=>r.abort());
    const p=c.pages()[0]||await c.newPage();p.on('pageerror',e=>say('page error',e.message));
    if(LOW){const s=await c.newCDPSession(p);await s.send('Emulation.setCPUThrottlingRate',{rate:4})}
    
    await p.addInitScript(()=>{if(!/localhost/.test(location.host))return;const M=window.__m={d:[],raf:[]};let l=0;M.gap=0;(function f(){const n=performance.now();if(l&&n-l>M.gap){M.gap=n-l;M.at=l}l=n;setTimeout(f,0)})();
      (function g(t){M.raf.push(Math.round(t||0));requestAnimationFrame(g)})();
      const P=WebGL2RenderingContext.prototype,o=P.drawArrays;P.drawArrays=function(...a){if(M.d.length<4000)M.d.push(Math.round(performance.now()));return o.apply(this,a)}});
    await p.addInitScript(()=>{let w=0;const i=setInterval(()=>{try{const x=(0,eval)('intro');if(x)w=1;else if(w){window.__ie=Math.round(performance.now());clearInterval(i)}}catch(e){}},15)});
    await p.goto('data:text/html,<body style="background:%23fff">');await wait(4000);
    let ff;if(run===1){ff=spawn(process.env.FF,['-y','-f','gdigrab','-framerate','30','-draw_mouse','0','-i','desktop','-c:v','libx264','-preset','ultrafast','-qp','12',path.join(OUT,V+'.mkv')],{stdio:['pipe','ignore','pipe']});let e='';ff.stderr.on('data',d=>e=(e+d).slice(-3000));ff.err=()=>e;await wait(3000)}
    await p.evaluate(()=>{document.body.style.background='#ff0'});await wait(1000);
    const t0=Date.now();await p.goto(URL_+'?soft=1&load='+(run>2?0:1),{waitUntil:'commit',timeout:60000});
    await p.waitForFunction(()=>window.__glass&&__glass.state().sceneReady&&__m.d.length,null,{timeout:120000,polling:200});await wait(run===1?8000:3000);
    const m=await p.evaluate(()=>{const f=__m.d[0],r=__m.raf.filter(t=>t>=f&&t<f+2500),g=r.slice(1).map((t,i)=>t-r[i]).sort((a,b)=>a-b);
      return{origin:performance.timeOrigin,fcp:Math.round(performance.getEntriesByName('first-contentful-paint')[0]?.startTime||-1),gems:f,gap:Math.round(__m.gap),gapAt:Math.round(__m.at),frames:r.length,mid:g[g.length>>1],worst:g[g.length-1],w:innerWidth,h:innerHeight,cores:navigator.hardwareConcurrency,fresh:!!window.GEMGL||document.documentElement.innerHTML.includes('GEMGL'),live:!!document.getElementById('gl')}});
    say('marks '+run,await p.evaluate(()=>JSON.stringify({introEnd:window.__ie,...(window.LDP?{t0:LDP.T0|0,...LDP.log}:{})})));m.navLag=Math.round(m.origin-t0);delete m.origin;say(`${kind} ${V} load ${run}`,Object.entries(m).map(([k,v])=>`${k} ${v}`).join(', '));
    if(0)say(`${kind} ${V} timeline ${run}`,(await p.evaluate(()=>__tl)).sort((a,b)=>parseInt(a)-parseInt(b)).slice(0,60).join(' | '));
    if(ff){ff.stdin.write('q');await Promise.race([new Promise(r=>ff.on('exit',r)),wait(15000)]);if(!fs.existsSync(path.join(OUT,V+'.mkv')))say('recorder',ff.err().slice(-600).replace(/\s+/g,' '))}
    await c.close();
  }
  aff(15);{const {spawnSync}=require('child_process');const r=spawnSync(process.env.FF,['-i',path.join(OUT,'loader.mkv'),'-vf','crop=iw*0.3:ih*0.45:iw*0.35:ih*0.27,freezedetect=n=0.0004:d=0.09','-f','null','-'],{encoding:'utf8',maxBuffer:1e8}).stderr;
   say('still spells',(r.match(/freeze_(start|duration): [\d.]+/g)||[]).map(x=>x.replace('freeze_','').replace('start: ','@').replace('duration: ','+')).join(' ').slice(0,1500))}
  for(const V of['loader'])for(const crf of[22,25,28,31,34,37]){const o=path.join(OUT,kind+'-'+V+'.mp4');execFileSync(process.env.FF,['-y','-i',path.join(OUT,V+'.mkv'),'-c:v','libx264','-preset','veryslow','-crf',String(crf),'-pix_fmt','yuv420p',o],{stdio:'ignore'});
    const n=fs.statSync(o).size;if(n<320000||crf===37){say('film '+V,`crf ${crf}, ${n} bytes`);break}}
  for(const V of['loader'])fs.unlinkSync(path.join(OUT,V+'.mkv'));
}catch(e){say('failed',String(e.message).slice(0,500).replace(/\s+/g,' '));process.exitCode=1}finally{process.exit()}})();
