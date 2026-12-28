// gira_mac.js <webkit|safari> [cartella web] [porta]: su un Mac, il gioco che disegna subito nello schermo si vede dritto e intero? Home, in piedi, rigirato, partita, pausa,
// col modo nuovo e con quello di serie (`?schermo=0`). Le foto di Safari si fanno allo schermo del Mac: quella del suo comando a distanza esce nera.
const http = require('http'), fs = require('fs'), path = require('path'), { spawn, execSync } = require('child_process');
const CHI = process.argv[2] || 'webkit', WEB = path.resolve(process.argv[3] || 'web'), PORTA = +(process.argv[4] || 8792), ESITI = path.join(__dirname, 'esiti'); fs.mkdirSync(ESITI, { recursive: true });
const dormi = (t) => new Promise((r) => setTimeout(r, t)), TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.webp': 'image/webp' };
const SPIA = `window.__guai=[];addEventListener('error',e=>__guai.push(String(e.message).slice(0,160)));{const a=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(t,k){const g=a.call(this,t,k);if(t==='webgl2'&&this.id==='canvas')window.__gl=g;return g;};}`;
fs.writeFileSync(path.join(WEB, 'gira.html'), fs.readFileSync(path.join(WEB, 'index.html'), 'utf8').replace('<head>', `<head><script>${SPIA}</script>`));
http.createServer((q, r) => { const f = path.join(WEB, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(WEB) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream', 'content-length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); }).listen(PORTA, '127.0.0.1');
async function apri(url) {
  if (CHI === 'webkit') {
    const { webkit, devices } = require(process.env.PLAYWRIGHT || 'playwright'), b = await webkit.launch(), c = await b.newContext({ ...devices['iPhone 15 Pro landscape'], viewport: { width: 874, height: 402 }, deviceScaleFactor: 2, serviceWorkers: 'block' }), p = await c.newPage();
    await p.route(/sonda\./, (r) => r.fulfill({ status: 204, body: '' })); await p.goto(url);
    return { ev: (js) => p.evaluate(`(() => { ${js} })()`), foto: (f) => p.screenshot({ path: f }), misura: (w, h) => p.setViewportSize({ width: w, height: h }), tocca: (x, y) => p.touchscreen.tap(x, y), chiudi: () => b.close() };
  }
  const wd = async (m, u, corpo) => { const r = await fetch('http://127.0.0.1:4444' + u, { method: m, body: corpo ? JSON.stringify(corpo) : undefined, headers: { 'content-type': 'application/json' } }), v = (await r.json()).value; if (v && v.error) throw new Error(v.error + ' ' + v.message); return v; };
  const s = await wd('POST', '/session', { capabilities: { alwaysMatch: { browserName: 'safari' } } }), base = `/session/${s.sessionId}`, ev = (js) => wd('POST', base + '/execute/sync', { script: js, args: [] });
  const misura = async (w, h) => { await wd('POST', base + '/window/rect', { x: 0, y: 30, width: w, height: h + 60 }); await dormi(300); const q = await ev('return [innerWidth, innerHeight]'); await wd('POST', base + '/window/rect', { x: 0, y: 30, width: 2 * w - q[0], height: 2 * h + 60 - q[1] }); };
  await misura(874, 402); await wd('POST', base + '/url', { url });
  return { ev, misura, foto: async (f) => execSync(`screencapture -x -R0,25,900,960 "${f}"`), chiudi: () => wd('DELETE', base),
    tocca: (x, y) => wd('POST', base + '/actions', { actions: [{ type: 'pointer', id: 'dito', parameters: { pointerType: 'mouse' }, actions: [{ type: 'pointerMove', duration: 0, x, y }, { type: 'pointerDown', button: 0 }, { type: 'pause', duration: 80 }, { type: 'pointerUp', button: 0 }] }] }) };
}
(async () => {
  let guida = null; if (CHI === 'safari') { guida = spawn('safaridriver', ['-p', '4444'], { stdio: 'inherit' }); await dormi(2000); }
  for (const [nome, come] of [['diretto', ''], ['serie', '&schermo=0']]) {
    const p = await apri(`http://127.0.0.1:${PORTA}/gira.html?mappa=castello&modo=palla${come}`), t0 = Date.now(), foto = (n) => p.foto(path.join(ESITI, `gira-${CHI}-${nome}-${n}.png`)); let pronto = false;
    while (!(pronto = await p.ev('return !!(window.pwPronto && window.pwPronto.a)')) && Date.now() - t0 < 90000) await dormi(400);
    await dormi(2500); await foto('1home'); await p.misura(CHI === 'safari' ? 600 : 402, 874); await dormi(1500); await foto('2inpiedi'); await p.misura(874, 402); await dormi(1500); await foto('3rigirato');
    await p.tocca(626, 340); await dormi(20000); await foto('4partita'); await p.tocca(70, 50); await dormi(1200); await foto('5pausa');
    console.log(CHI, nome, 'pronto', pronto, JSON.stringify(await p.ev("const k = document.getElementById('canvas'); return { errore: __gl.getError(), gira: k.style.transform, tela: [k.width, k.height], finestra: [innerWidth, innerHeight], guai: __guai.slice(0, 5) }"))); await p.chiudi();
  }
  if (guida) guida.kill(); process.exit(0);
})().catch((e) => { console.log('CADUTO', e); process.exit(1); });
