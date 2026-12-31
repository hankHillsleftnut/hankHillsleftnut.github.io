// Times the gem code in real Chrome on Windows (Direct3D 11). GitHub's machines have no graphics card, so Windows' own software driver does the drawing:
// how long the code takes to prepare is real, how fast frames are drawn is not.
const {chromium}=require('playwright-core');const fs=require('fs'),http=require('http'),path=require('path'),os=require('os');
const part=process.argv[2],ROOT=path.resolve(__dirname,'..'),OUT=path.join(__dirname,'out');fs.mkdirSync(OUT,{recursive:true});
const ty={html:'text/html',js:'text/javascript',webp:'image/webp',woff2:'font/woff2',css:'text/css',glsl:'text/plain',png:'image/png'};
const say=(t,m)=>console.log(`::notice title=${t}::${m}`);
const srv=http.createServer((q,r)=>{let p=path.join(ROOT,decodeURIComponent(q.url.split('?')[0]));if(p.endsWith(path.sep))p+='index.html';fs.readFile(p,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':ty[p.split('.').pop()]||'application/octet-stream','cache-control':'no-store'});r.end(b)})});
const launch=()=>chromium.launchPersistentContext(fs.mkdtempSync(path.join(os.tmpdir(),'cr-')),{channel:'chrome',headless:false,viewport:{width:1280,height:800},args:['--use-gl=angle','--use-angle=d3d11','--ignore-gpu-blocklist','--disable-gpu-watchdog',...(/2/.test(part)?['--disable-gpu-compositing','--disable-accelerated-2d-canvas']:[]),'--disable-features=CalculateNativeWinOcclusion']});
const guard=c=>c.route('**/*',r=>r.request().url().includes('localhost')?r.continue():r.abort());
srv.listen(8899,async()=>{try{
  say('machine',`${os.cpus()[0].model} x${os.cpus().length}`);
  if(part==='shaders'||part==='base'){const D=part==='base'?'base':'shaders';
    for(const round of[1,2])for(const f of fs.readdirSync(path.join(__dirname,D)).filter(f=>f.endsWith('.glsl')).sort((a,b)=>/today/.test(a)-/today/.test(b)||(a<b?-1:1))){
      if(round===2&&/today/.test(f))continue;
      const c=await launch();const p=await c.newPage();await p.goto('http://localhost:8899/win-test/blank.html');
      const r=await p.evaluate(async([f,D])=>{const src=await(await fetch('/win-test/'+D+'/'+f)).text();const gl=document.createElement('canvas').getContext('webgl2',{antialias:false});if(!gl)return'no webgl2';
        const e=gl.getExtension('WEBGL_debug_renderer_info'),par=gl.getExtension('KHR_parallel_shader_compile'),R=gl.getParameter(e.UNMASKED_RENDERER_WEBGL);
        const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);return o},t0=performance.now(),pr=gl.createProgram(),fs=sh(gl.FRAGMENT_SHADER,src);
        gl.attachShader(pr,sh(gl.VERTEX_SHADER,'#version 300 es\nin vec2 a;void main(){gl_Position=vec4(a,0.,1.);}'));gl.attachShader(pr,fs);gl.linkProgram(pr);
        let gap=0,last=performance.now();if(par)while(!gl.getProgramParameter(pr,par.COMPLETION_STATUS_KHR)){await new Promise(r=>setTimeout(r,10));const n=performance.now();gap=Math.max(gap,n-last);last=n}
        const ok=gl.getProgramParameter(pr,gl.LINK_STATUS);return`${Math.round(performance.now()-t0)} ms, ok ${ok}, longest page pause ${Math.round(gap)} ms, parallel ${!!par}, ${R} ${ok?'':gl.getShaderInfoLog(fs)+gl.getProgramInfoLog(pr)}`},[f,D]);
      say(`${f} #${round}`,r);await c.close();
    }
  }else{
    const url=part.startsWith('page-new')?'http://localhost:8899/gems/new.html?soft=1':'http://localhost:8899/gems/?soft=1';
    if(part.startsWith('page-new')&&!fs.existsSync(path.join(ROOT,'gems/new.html'))){say(part,'no new page yet');return}
    let c;
    for(const visit of['first visit','first visit again','second visit']){
      if(visit!=='second visit'){if(c)await c.close();c=await launch();await guard(c);const w=await c.newPage();await w.goto('http://localhost:8899/win-test/blank.html');await w.waitForTimeout(4000)} // a visitor's browser is already running
      const p=await c.newPage();await p.addInitScript(fs.readFileSync(path.join(__dirname,'timeline.js'),'utf8'));p.on('pageerror',e=>say('page error',e.message));
      await p.addInitScript(()=>{const M=window.__m={gap:0};let l=0;(function f(){const n=performance.now();if(l&&n-l>M.gap){M.gap=n-l;M.at=l}l=n;setTimeout(f,0)})();
        const P=WebGL2RenderingContext.prototype;for(const k of['linkProgram','drawArrays']){const o=P[k];P[k]=function(...a){if(M[k]===undefined)M[k]=performance.now();const r=o.apply(this,a);return r}}
        const o=P.getProgramParameter;P.getProgramParameter=function(x,y){const r=o.call(this,x,y);if(y===this.LINK_STATUS&&M.linked===undefined)M.linked=performance.now();return r}});
      await p.goto(url,{waitUntil:'commit'});
      await p.waitForFunction(()=>window.__glass&&__glass.state().sceneReady&&__m.drawArrays,null,{timeout:part.startsWith('page-new')?120000:1500000,polling:200});
      await p.waitForTimeout(500);
      const m=await p.evaluate(()=>({...__m,fcp:performance.getEntriesByName('first-contentful-paint')[0]?.startTime,dcl:performance.getEntriesByType('navigation')[0].domContentLoadedEventEnd}));
      say(`${part} ${visit}`,Object.entries(m).map(([k,v])=>`${k} ${Math.round(v)}`).join(', '));
      if(visit!=='first visit again')say(visit+' timeline',(await p.evaluate(()=>__tl)).sort((a,b)=>parseInt(a)-parseInt(b)).slice(0,60).join(' | '));
      if(visit==='first visit'){await p.waitForTimeout(part.startsWith('page-new')?20000:1000);await p.screenshot({path:path.join(OUT,part+'.png'),timeout:120000}).catch(e=>say('shot',e.message.slice(0,80)))}
      if(visit==='first visit'){const t=await p.evaluate(()=>{const c=document.getElementById('gl'),o=document.createElement('canvas');o.width=360;o.height=Math.round(360*c.height/c.width);const x=o.getContext('2d');x.imageSmoothingQuality='high';x.drawImage(c,0,0,o.width,o.height);return o.toDataURL('image/jpeg',.7).split(',')[1]});for(let i=0,k=0;i<t.length;i+=3000,k++)say('thumb '+k,t.slice(i,i+3000))}
      await p.close();
    }
    await c.close();
  }}catch(e){say('failed',String(e.message).slice(0,300).replace(/\n/g,' '));process.exitCode=1}finally{srv.close();process.exit()}});
