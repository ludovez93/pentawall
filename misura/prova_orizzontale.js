// prova_orizzontale.js <chromium|webkit> <cartella web> <porta>: il telefono si apre in piedi e il gioco sta sdraiato lo stesso. I posti si danno in misure del gioco (874 x 402):
// `tocca` li porta dove sono sullo schermo. In Chromium anche stick e visuale trascinati, e il telefono girato a partita in corso (WebKit per Windows cambiando misura diventa nero)
const pw=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const [,,CHI,DOVE,PORTA]=process.argv,WEB=path.resolve(DOVE),dormi=t=>new Promise(r=>setTimeout(r,t)),F=path.join(__dirname,'esiti');fs.mkdirSync(F,{recursive:true});
const T={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.json':'application/json','.png':'image/png','.webp':'image/webp'};
http.createServer((q,r)=>{const f=path.join(WEB,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(WEB)||!fs.existsSync(f)||!fs.statSync(f).isFile()){r.writeHead(404);return r.end();}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream','content-length':fs.statSync(f).size});fs.createReadStream(f).pipe(r);}).listen(+PORTA,'127.0.0.1');
(async()=>{const b=await pw[CHI].launch({headless:true,args:CHI==='chromium'?['--ignore-gpu-blocklist','--enable-gpu','--use-angle=d3d11']:[]});
const c=await b.newContext({...pw.devices['iPhone 15 Pro'],viewport:{width:402,height:874},deviceScaleFactor:2,serviceWorkers:'block'}),p=await c.newPage(),guai={};let piedi=true;
p.on('console',m=>{const t=m.text();if(/SCRIPT ERROR|SHADER ERROR|INVALID|GL_|rror:/.test(t)&&!/sample/.test(t))guai[t.slice(0,160)]=1;});p.on('pageerror',e=>{guai['pagina: '+String(e).slice(0,160)]=1;});
await p.route(/sonda\./,r=>r.fulfill({status:204,body:''}));
const foto=x=>p.screenshot({path:path.join(F,`oriz-${CHI}-${x}.png`)}),posto=(x,y)=>piedi?[402-y,x]:[x,y],tocca=(x,y)=>p.touchscreen.tap(...posto(x,y));
const cdp=CHI==='chromium'?await c.newCDPSession(p):null,trascina=async(da,a,tieni)=>{if(!cdp)return;const P=(q)=>{const[x,y]=posto(...q);return[{x,y,id:1}];};await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:P(da)});for(let i=1;i<=10;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:P([da[0]+(a[0]-da[0])*i/10,da[1]+(a[1]-da[1])*i/10])});await dormi(25);}await dormi(tieni);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});};
await p.goto(`http://127.0.0.1:${PORTA}/index.html?mappa=castello&modo=palla`);await dormi(900);await foto('0carica');
for(let i=0;i<200&&!(await p.evaluate(()=>!!(window.pwPronto&&window.pwPronto.a)).catch(()=>false));i++)await dormi(300);await dormi(2500);await foto('1home');
await tocca(626,340);await dormi(CHI==='webkit'?20000:13000);await foto('2partita');
await trascina([87,348],[87,290],1500);await foto('3avanti');await trascina([560,200],[700,200],100);await foto('4visuale');for(let i=0;i<4;i++){await tocca(820,348);await dormi(250);}
{await p.setViewportSize({width:874,height:402});piedi=false;await dormi(1200);await foto('5girato');await trascina([87,348],[87,290],1000);await foto('6avanti');await p.setViewportSize({width:402,height:874});piedi=true;await dormi(1000);await foto('7dinuovo');}
await tocca(70,50);await dormi(1200);await foto('8pausa');await tocca(735,340);await dormi(1200);await foto('9riprende');
console.log(CHI,JSON.stringify(await p.evaluate(()=>{const k=document.getElementById('canvas');return{tela:[k.width,k.height],dice:[innerWidth,innerHeight],tavolo:getComputedStyle(k.parentNode).transform};})),'guai',JSON.stringify(guai));await b.close();process.exit(0);})().catch(e=>{console.log('CADUTO',e);process.exit(1);});
