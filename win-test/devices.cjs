// Opens every version of the page in one browser, a few fresh loads each, and prints what the page measured about itself (probe.js).
// node devices.cjs <browser> <loads> [cores]     browsers: chrome edge firefox safari ios:<device name> android
const http=require('http'),fs=require('fs'),path=require('path'),os=require('os'),{spawn,execSync}=require('child_process');
const [,,B,N='3',CORES='']=process.argv,V=(process.env.VERSIONS||'before,now,next').split(','),ROOT=path.resolve(__dirname,'../gems'),PORT=8899,plat=process.platform;
const ty={html:'text/html',js:'text/javascript',webp:'image/webp',woff2:'font/woff2',png:'image/png',ico:'image/x-icon',mp3:'audio/mpeg',jpg:'image/jpeg'};const probe='<script>'+fs.readFileSync(path.join(__dirname,'probe.js'),'utf8')+'</script>';
const wait=ms=>new Promise(r=>setTimeout(r,ms)),say=(t,m)=>console.log(`::notice title=${t}::${m}`),sh=(c,q)=>{try{return execSync(c,{encoding:'utf8',stdio:['ignore','pipe','pipe'],timeout:120000})}catch(e){if(!q)throw e;return''}};
let got=null,lt2=0;
http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);if(u==='/done'){let b='';q.on('data',d=>b+=d);q.on('end',()=>{r.end('ok');if(got){got(JSON.parse(b));got=null}});return}
  if(u==='/blank'){r.writeHead(200,{'content-type':'text/html'});return r.end('<title>ready</title>')}
  const m=/^\/(before|now|next|loader)\/(.*)$/.exec(u);if(!m){r.writeHead(404);return r.end()}
  let f=path.join(ROOT,m[2]||'index.html');
  fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}if(f.endsWith('index.html'))b=b.toString().replace(/prefers-reduced-motion:\s*reduce/g,'max-width:1px').replace('<head>',()=>'<head>'+probe);r.writeHead(200,{'content-type':ty[f.split('.').pop()]||'application/octet-stream','cache-control':'no-store'});r.end(b)})}).listen(PORT,'0.0.0.0',()=>main().catch(e=>{say('failed '+B,String(e.message).slice(0,600).replace(/\s+/g,' '));process.exitCode=1}).finally(()=>process.exit()));
const find=a=>a.find(p=>fs.existsSync(p));
const bins={chrome:['C:/Program Files/Google/Chrome/Application/chrome.exe','/Applications/Google Chrome.app/Contents/MacOS/Google Chrome','/usr/bin/google-chrome','/usr/bin/chromium-browser'],edge:['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','C:/Program Files/Microsoft/Edge/Application/msedge.exe','/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge','/usr/bin/microsoft-edge'],firefox:['C:/Program Files/Mozilla Firefox/firefox.exe','/Applications/Firefox.app/Contents/MacOS/firefox','/usr/bin/firefox']};
async function open(url){
  if(B==='chrome'||B==='edge'){const d=fs.mkdtempSync(path.join(os.tmpdir(),'cr-'));const a=['--user-data-dir='+d,'--no-first-run','--no-default-browser-check','--start-maximized','--window-size=1440,900','--disable-features=CalculateNativeWinOcclusion,MacWebContentsOcclusion','--disable-background-timer-throttling','--ignore-gpu-blocklist'];
    if(plat==='win32')a.push('--use-gl=angle','--use-angle=d3d11','--disable-gpu-watchdog','--disable-gpu-compositing','--disable-accelerated-2d-canvas');if(plat==='linux')a.push('--no-sandbox');
    const exe=find(bins[B]);if(!exe)throw new Error('no '+B+' here');const p=spawn(exe,[...a,`http://localhost:${PORT}/blank`],{stdio:'ignore'});await wait(5000);const p2=spawn(exe,[...a,url],{stdio:'ignore'}); // the browser is already running, as a visitor's is
    return async()=>{if(plat==='win32')sh(`taskkill /F /T /PID ${p.pid}`,1);else p.kill('SIGKILL');await wait(1500)}}
  if(B==='firefox'){const exe=find(bins[B]);if(!exe)throw new Error('no firefox here');const d=fs.mkdtempSync(path.join(os.tmpdir(),'ff-'));fs.writeFileSync(d+'/user.js','user_pref("browser.shell.checkDefaultBrowser",false);user_pref("datareporting.policy.dataSubmissionEnabled",false);user_pref("browser.aboutwelcome.enabled",false);user_pref("webgl.force-enabled",true);user_pref("trailhead.firstrun.didSeeAboutWelcome",true);user_pref("browser.startup.homepage_override.mstone","ignore");user_pref("termsofuse.bypassNotification",true);');
    const p=spawn(exe,['-profile',d,'-no-remote',url],{stdio:'ignore'});return async()=>{if(plat==='win32')sh(`taskkill /F /T /PID ${p.pid}`,1);else p.kill('SIGKILL');await wait(1500)}}
  if(B==='safari'){sh(`open -a Safari "http://localhost:${PORT}/blank"`);await wait(4000);sh(`open -a Safari "${url}"`);return async()=>{sh('pkill -x Safari',1);await wait(2500);sh('rm -rf ~/Library/Saved\\ Application\\ State/com.apple.Safari.savedState',1)}}
  if(B.startsWith('ios:')){for(let k=0;;k++){try{const t=Date.now();sh(`xcrun simctl openurl booted "${url}"`);open.ms=Date.now()-t;lt2=Date.now();break}catch(e){say('openurl timed out','try '+k+' '+url.slice(21));if(k>2)throw e;await wait(8000)}}return async()=>{sh('xcrun simctl terminate booted com.apple.mobilesafari',1);await wait(2000)}}
  if(B==='android'){sh(`adb shell am start -a android.intent.action.VIEW -d "${url}" com.android.chrome`);return async()=>{sh('adb shell am force-stop com.android.chrome',1);await wait(2000)}}
}
async function main(){
  let extra='';
  if(B.startsWith('ios:')){const name=B.slice(4),list=JSON.parse(sh('xcrun simctl list devices available -j')).devices;let id;for(const r of Object.keys(list).filter(k=>/iOS/.test(k)).sort((a,b)=>b.localeCompare(a,'en',{numeric:true}))){const d=list[r].find(d=>d.name.includes(name));if(d){id=d.udid;extra=d.name+' '+r.split('.').pop();break}}
    if(!id)throw new Error('no such simulator: '+Object.values(list).flat().map(d=>d.name).slice(0,30).join(', '));sh(`xcrun simctl boot ${id}`,1);sh(`xcrun simctl bootstatus ${id}`,1);await wait(8000);sh(`xcrun simctl openurl booted http://localhost:${PORT}/blank`,1);await wait(8000)}
  if(B==='android'){sh('adb reverse tcp:'+PORT+' tcp:'+PORT);sh(`adb shell "echo 'chrome --no-first-run --disable-fre --no-default-browser-check --ignore-gpu-blocklist' > /data/local/tmp/chrome-command-line"`,1);extra=sh('adb shell getprop ro.product.model',1).trim()}
  if(CORES&&plat==='win32')sh(`powershell -NoProfile -Command "(Get-Process -Id ${process.pid}).ProcessorAffinity=${(1<<+CORES)-1}"`);
  const res={};let head='';
  if(B.startsWith('ios:')){const q=new Promise(r=>got=r);try{const c=await open(`http://localhost:${PORT}/now/?soft=1&load=0`);await Promise.race([q,wait(90000)]);await c()}catch(e){say('warm up',String(e.message).slice(0,200))}got=null}
  let lag=0,lt=Date.now();setInterval(()=>{const n=Date.now();lag=Math.max(lag,n-lt-100);lt=n},100);
  for(let i=1;i<=+N;i++)for(const v of i%2?V:[...V].reverse()){lag=0;if(v==='before'&&i>1&&res.slow)continue;
    const p=new Promise(r=>got=r);const close=await open(`http://localhost:${PORT}/${v}/?soft=1&load=${v==='loader'?1:0}`);const m=await Promise.race([p,wait(210000)]);got=null;await close();
    if(!m){(res[v]=res[v]||[]).push('no answer in 210 s');if(v==='before')res.slow=1;continue}
    if(v==='before'&&(!m.gems||m.gems>30000))res.slow=1;
    if(!head){head=`${extra} ${os.cpus()[0].model} x${os.cpus().length}, ${m.gpu}, ${m.w}x${m.h}@${m.dpr}, ${m.ua}`;say(`${B} machine`,head)}
    (res[v]=res[v]||[]).push([`#${i} open:${open.ms} lag:${lag} rm:${m.rm?1:0},resp:${m.rs},introEnd:${m.introEnd} `+(m.ld?JSON.stringify(m.ld).replace(/["{}]/g,'')+' ':''),m.paint,m.text,m.gems,m.settled,m.freeze,m.freezeAt,m.entN,m.ent50,m.entMax,m.scr50,m.scr99,m.scrMax].join('/'))}
  say(`${B}${CORES&&' '+CORES+' cores'} [paint/text/gems/settled/freeze/freezeAt/entN/ent50/entMax/scr50/scr99/scrMax]`,V.map(v=>v+': '+(res[v]||[]).join('  ')).join(' | '))}
