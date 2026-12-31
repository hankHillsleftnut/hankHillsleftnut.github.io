// Films the live page loading in real Chrome on Windows, limited to a number of processor cores (and slower page script for "low").
const {chromium}=require('playwright-core');const fs=require('fs'),path=require('path'),os=require('os'),{spawn,execFileSync}=require('child_process');
const kind=process.argv[2],LOW=kind==='low',ONE=kind==='one',OUT=path.join(__dirname,'out');fs.mkdirSync(OUT,{recursive:true});
const URL_=process.env.PAGE,say=(t,m)=>console.log(`::notice title=${t}::${m}`),wait=ms=>new Promise(r=>setTimeout(r,ms));
const aff=m=>execFileSync('powershell',['-NoProfile','-Command',`(Get-Process -Id ${process.pid}).ProcessorAffinity=${m}`]);
(async()=>{try{
  const rows=[];
  for(let run=1;run<=3;run++){
    aff(ONE?1:3); // Chrome and all its helpers inherit this: 2 cores, or 1 for "one"
    const c=await chromium.launchPersistentContext(fs.mkdtempSync(path.join(os.tmpdir(),'cr-')),{channel:'chrome',headless:false,viewport:null,chromiumSandbox:true,ignoreDefaultArgs:['--enable-automation'],
      args:['--start-maximized','--use-gl=angle','--use-angle=d3d11','--ignore-gpu-blocklist','--disable-gpu-watchdog','--disable-gpu-compositing','--disable-accelerated-2d-canvas','--disable-features=CalculateNativeWinOcclusion']});
    aff(8); // the recorder and this script use the last core
    await c.route(/cloudflareinsights/,r=>r.abort());
    const p=c.pages()[0]||await c.newPage();p.on('pageerror',e=>say('page error',e.message));
    if(LOW){const s=await c.newCDPSession(p);await s.send('Emulation.setCPUThrottlingRate',{rate:4})}
    if(run>1)await p.addInitScript(fs.readFileSync(path.join(__dirname,'timeline.js'),'utf8'));
    await p.addInitScript(()=>{if(!/shauryanarang|github/.test(location.host))return;const M=window.__m={d:[],raf:[]};let l=0;M.gap=0;(function f(){const n=performance.now();if(l&&n-l>M.gap){M.gap=n-l;M.at=l}l=n;setTimeout(f,0)})();
      (function g(t){M.raf.push(Math.round(t||0));requestAnimationFrame(g)})();
      const P=WebGL2RenderingContext.prototype,o=P.drawArrays;P.drawArrays=function(...a){if(M.d.length<4000)M.d.push(Math.round(performance.now()));return o.apply(this,a)}});
    await p.goto('data:text/html,<body style="background:%23fff">');await wait(4000);
    let ff;if(run===1){ff=spawn(process.env.FF,['-y','-f','gdigrab','-framerate','30','-draw_mouse','0','-i','desktop','-c:v','libx264','-preset','ultrafast','-qp','12',path.join(OUT,'raw.mkv')],{stdio:['pipe','ignore','pipe']});let e='';ff.stderr.on('data',d=>e=(e+d).slice(-3000));ff.err=()=>e;await wait(3000)}
    await p.evaluate(()=>{document.body.style.background='#ff0'});await wait(1000);
    const t0=Date.now();await p.goto(URL_+'?soft=1',{waitUntil:'commit',timeout:60000});
    await p.waitForFunction(()=>window.__glass&&__glass.state().sceneReady&&__m.d.length,null,{timeout:120000,polling:200});await wait(run===1?14000:6000);
    const m=await p.evaluate(()=>{const f=__m.d[0],r=__m.raf.filter(t=>t>=f&&t<f+2500),g=r.slice(1).map((t,i)=>t-r[i]).sort((a,b)=>a-b);
      return{origin:performance.timeOrigin,fcp:Math.round(performance.getEntriesByName('first-contentful-paint')[0]?.startTime||-1),gems:f,gap:Math.round(__m.gap),gapAt:Math.round(__m.at),frames:r.length,mid:g[g.length>>1],worst:g[g.length-1],w:innerWidth,h:innerHeight,cores:navigator.hardwareConcurrency,fresh:!!window.GEMGL||document.documentElement.innerHTML.includes('GEMGL'),live:!!document.getElementById('gl')}});
    m.navLag=Math.round(m.origin-t0);delete m.origin;say(`${kind} load ${run}`,Object.entries(m).map(([k,v])=>`${k} ${v}`).join(', '));
    if(run>1)say(`${kind} timeline ${run}`,(await p.evaluate(()=>__tl)).sort((a,b)=>parseInt(a)-parseInt(b)).slice(0,60).join(' | '));
    if(ff){ff.stdin.write('q');await Promise.race([new Promise(r=>ff.on('exit',r)),wait(15000)]);if(!fs.existsSync(path.join(OUT,'raw.mkv')))say('recorder',ff.err().slice(-600).replace(/\s+/g,' '))}
    await c.close();
  }
  aff(15);
  for(const crf of[22,25,28,31,34,37]){execFileSync(process.env.FF,['-y','-i',path.join(OUT,'raw.mkv'),'-c:v','libx264','-preset','veryslow','-crf',String(crf),'-pix_fmt','yuv420p',path.join(OUT,kind+'.mp4')],{stdio:'ignore'});
    const n=fs.statSync(path.join(OUT,kind+'.mp4')).size;if(n<540000||crf===37){say('film',`crf ${crf}, ${n} bytes, ${os.cpus()[0].model}`);break}}
  fs.unlinkSync(path.join(OUT,'raw.mkv'));
}catch(e){say('failed',String(e.message).slice(0,500).replace(/\s+/g,' '));process.exitCode=1}finally{process.exit()}})();
