// Opens every version of the page in one browser, a few fresh loads each, and prints what the page measured about itself (probe.js).
// node devices.cjs <browser> <loads> [cores]     browsers: chrome edge firefox safari ios:<device name> android
const http=require('http'),fs=require('fs'),path=require('path'),os=require('os'),{spawn,execSync}=require('child_process');
const [,,B,N='3',CORES='']=process.argv,V=(process.env.VERSIONS||'now,next').split(','),ROOT=path.resolve(__dirname,'../gems'),PORT=8899,plat=process.platform;
const ty={html:'text/html',js:'text/javascript',webp:'image/webp',woff2:'font/woff2',png:'image/png',ico:'image/x-icon',mp3:'audio/mpeg',jpg:'image/jpeg'};const probe='<script>'+fs.readFileSync(path.join(__dirname,'ldprobe.js'),'utf8')+'</script>';
const wait=ms=>new Promise(r=>setTimeout(r,ms)),say=(t,m)=>console.log(`::notice title=${t}::${m}`),sh=(c,q)=>{try{return execSync(c,{encoding:'utf8',stdio:['ignore','pipe','pipe'],timeout:120000})}catch(e){if(!q)throw e;return''}};
let got=null;
http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);if(u==='/done'){let b='';q.on('data',d=>b+=d);q.on('end',()=>{r.end('ok');if(got){got(JSON.parse(b));got=null}});return}
  if(u==='/blank'){r.writeHead(200,{'content-type':'text/html'});return r.end('<title>ready</title>')}
  const m=/^\/(before|now|next|loader|a1|a2|a3|a4)\/(.*)$/.exec(u);if(!m){r.writeHead(404);return r.end()}
  let f=path.join(ROOT,'v',m[1],m[2]||'index.html');if(!fs.existsSync(f))f=path.join(ROOT,m[2]);
  fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}if(f.endsWith('index.html'))b=b.toString().replace('<head>',()=>'<head>'+probe);r.writeHead(200,{'content-type':ty[f.split('.').pop()]||'application/octet-stream','cache-control':'no-store'});r.end(b)})}).listen(PORT,'0.0.0.0',()=>main().catch(e=>{say('failed '+B,String(e.message).slice(0,600).replace(/\s+/g,' '));process.exitCode=1}).finally(()=>process.exit()));
const find=a=>a.find(p=>fs.existsSync(p));
const bins={chrome:['C:/Program Files/Google/Chrome/Application/chrome.exe','/Applications/Google Chrome.app/Contents/MacOS/Google Chrome','/usr/bin/google-chrome','/usr/bin/chromium-browser'],edge:['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','C:/Program Files/Microsoft/Edge/Application/msedge.exe','/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge','/usr/bin/microsoft-edge'],firefox:['C:/Program Files/Mozilla Firefox/firefox.exe','/Applications/Firefox.app/Contents/MacOS/firefox','/usr/bin/firefox']};
async function open(url){
  if(B==='chrome'||B==='edge'){const d=fs.mkdtempSync(path.join(os.tmpdir(),'cr-'));const a=['--user-data-dir='+d,'--no-first-run','--no-default-browser-check','--start-maximized','--window-size=1440,900','--disable-features=CalculateNativeWinOcclusion,MacWebContentsOcclusion','--disable-background-timer-throttling','--ignore-gpu-blocklist','--force-prefers-no-reduced-motion'];
    if(plat==='win32')a.push('--use-gl=angle','--use-angle=d3d11','--disable-gpu-watchdog','--disable-gpu-compositing','--disable-accelerated-2d-canvas');if(plat==='linux')a.push('--no-sandbox');
    const exe=find(bins[B]);if(!exe)throw new Error('no '+B+' here');const p=spawn(exe,[...a,`http://localhost:${PORT}/blank`],{stdio:'ignore'});await wait(5000);const p2=spawn(exe,[...a,url],{stdio:'ignore'}); // the browser is already running, as a visitor's is
    return async()=>{if(plat==='win32')sh(`taskkill /F /T /PID ${p.pid}`,1);else p.kill('SIGKILL');await wait(1500)}}
  if(B==='firefox'){const exe=find(bins[B]);if(!exe)throw new Error('no firefox here');const d=fs.mkdtempSync(path.join(os.tmpdir(),'ff-'));fs.writeFileSync(d+'/user.js','user_pref("browser.shell.checkDefaultBrowser",false);user_pref("datareporting.policy.dataSubmissionEnabled",false);user_pref("browser.aboutwelcome.enabled",false);user_pref("webgl.force-enabled",true);user_pref("ui.prefersReducedMotion",0);user_pref("trailhead.firstrun.didSeeAboutWelcome",true);user_pref("browser.startup.homepage_override.mstone","ignore");user_pref("termsofuse.bypassNotification",true);');
    const p=spawn(exe,['-profile',d,'-no-remote',url],{stdio:'ignore'});return async()=>{if(plat==='win32')sh(`taskkill /F /T /PID ${p.pid}`,1);else p.kill('SIGKILL');await wait(1500)}}
  if(B==='safari'){sh(`open -a Safari "http://localhost:${PORT}/blank"`);await wait(4000);sh(`open -a Safari "${url}"`);return async()=>{sh('pkill -x Safari',1);await wait(2500);sh('rm -rf ~/Library/Saved\\ Application\\ State/com.apple.Safari.savedState',1)}}
  if(B.startsWith('ios:')){for(let k=0;k<4;k++){try{sh(`xcrun simctl openurl booted "${url}"`);break}catch(e){await wait(5000);if(!got)break}}return async()=>{sh('xcrun simctl terminate booted com.apple.mobilesafari',1);await wait(2000)}}
  if(B==='android'){sh(`adb shell am start -a android.intent.action.VIEW -d "${url}" com.android.chrome`);return async()=>{sh('adb shell am force-stop com.android.chrome',1);await wait(2000)}}
}
async function main(){
  let extra='';
  if(B.startsWith('ios:')){const name=B.slice(4),list=JSON.parse(sh('xcrun simctl list devices available -j')).devices;let id;for(const r of Object.keys(list).filter(k=>/iOS/.test(k)).sort((a,b)=>b.localeCompare(a,'en',{numeric:true}))){const d=list[r].find(d=>d.name.includes(name));if(d){id=d.udid;extra=d.name+' '+r.split('.').pop();break}}
    if(!id)throw new Error('no such simulator: '+Object.values(list).flat().map(d=>d.name).slice(0,30).join(', '));sh(`xcrun simctl boot ${id}`,1);sh(`xcrun simctl bootstatus ${id}`,1);await wait(45000);sh(`xcrun simctl openurl booted http://localhost:${PORT}/blank`,1);await wait(20000)}
  if(B==='android'){sh('adb reverse tcp:'+PORT+' tcp:'+PORT);sh(`adb shell "echo 'chrome --no-first-run --disable-fre --no-default-browser-check --ignore-gpu-blocklist' > /data/local/tmp/chrome-command-line"`,1);extra=sh('adb shell getprop ro.product.model',1).trim()}
  if(CORES&&plat==='win32')sh(`powershell -NoProfile -Command "(Get-Process -Id ${process.pid}).ProcessorAffinity=${(1<<+CORES)-1}"`);
  const res={};let head='';
  for(let i=1;i<=+N;i++)for(const v of V){if(v==='before'&&i>1&&res.slow)continue;
    const p=new Promise(r=>got=r);const close=await open(`http://localhost:${PORT}/${v}/?load=1${process.env.Q||''}`);const m=await Promise.race([p,wait(40000)]);got=null;await close();
    if(!m){(res[v]=res[v]||[]).push('no answer');if(v==='before')res.slow=1;continue}
    if(!head){head=`${extra} ${os.cpus()[0].model} x${os.cpus().length}, ${m.gpu}, ${m.w}x${m.h}@${m.d}`;say(`${B} machine`,head)}
    const L=m.log||{};(res[v]=res[v]||[]).push(`fcp ${m.fcp} T0 ${m.T0} text ${m.text} frames ${m.f50}/${m.f99}/${m.fm} still ${m.still} SLOW ${m.slow} `+Object.entries(L).map(([k,x])=>k+' '+x).join(' '))}
  say(`${B}${CORES&&' '+CORES+' cores'} [paint/text/gems/settled/freeze/freezeAt/entN/ent50/entMax/scr50/scr99/scrMax/ctx/ctxAt]`,V.map(v=>v+': '+(res[v]||[]).join(' ; ')).join(' | '))}
