// misura_mac.js <webkit|safari> [cartella web] [porta]: quanto costa un fotogramma del castello su un Mac Apple (ANGLE su Metal, come sull'iPhone), con le diverse
// maniere di mandarlo sullo schermo. Ogni pagina si apre due volte, all'andata e al ritorno; in ognuna si prende: fotogrammi al secondo lasciandola correre, processore
// della pagina e del processo grafico (ps), tempo del fotogramma aspettando la scheda. Nella pagina com'e' online anche le voci del castello, a coppie con la base.
const http = require('http'), fs = require('fs'), path = require('path'), { spawn, execSync } = require('child_process');
const CHI = process.argv[2] || 'webkit', WEB = path.resolve(process.argv[3] || 'web'), PORTA = +(process.argv[4] || 8791), QUI = __dirname, ESITI = path.join(QUI, 'esiti'); fs.mkdirSync(ESITI, { recursive: true });
const dormi = (t) => new Promise((r) => setTimeout(r, t)), med = (x) => { const y = x.filter((v) => !Number.isNaN(v)).sort((a, b) => a - b); return y.length ? y[y.length >> 1] : NaN; };
const PAGINE = (process.env.PAGINE || 'base:|nudo:nudo=1|schermo:schermo=1|schermo dritto:schermo=1&dritto=1|schermo nudo:schermo=1&nudo=1|schermo ponte:schermo=1&ponte=1').split('|').map((x) => x.split(':'));
const T = 'prato+=LEGGERA+=SOGLIA', VOCI = (process.env.VOCI ?? `antialias,erba,corpi,ombra,bagliore,risoluzione,prato,=LEGGERA+=SOGLIA,${T},${T}+bagliore`).split(',').filter(Boolean);
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.webp': 'image/webp' };
fs.writeFileSync(path.join(WEB, 'misura.html'), fs.readFileSync(path.join(WEB, 'index.html'), 'utf8').replace('<head>', `<head><script>${fs.readFileSync(path.join(QUI, 'ponte.js'))}</script><script>${fs.readFileSync(path.join(QUI, 'spia.js'))}</script>`));
http.createServer((q, r) => { const f = path.join(WEB, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(WEB) || !fs.existsSync(f) || !fs.statSync(f).isFile()) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream', 'content-length': fs.statSync(f).size }); fs.createReadStream(f).pipe(r); }).listen(PORTA, '127.0.0.1');

// chi apre la pagina: WebKit di Playwright, o il Safari vero col suo comando a distanza
async function apri(url) {
  if (CHI === 'webkit') {
    const { webkit, devices } = require(process.env.PLAYWRIGHT || 'playwright'), b = await webkit.launch(), c = await b.newContext({ ...devices['iPhone 15 Pro landscape'], viewport: { width: 874, height: 338 }, deviceScaleFactor: 3, serviceWorkers: 'block' }), p = await c.newPage();
    await p.route(/sonda\./, (r) => r.fulfill({ status: 204, body: '' })); await p.goto(url);
    return { ev: (js) => p.evaluate(`(() => { ${js} })()`), foto: (f) => p.screenshot({ path: f }), chiudi: () => b.close(), versione: b.version() };
  }
  const wd = async (m, u, corpo) => { const r = await fetch('http://127.0.0.1:4444' + u, { method: m, body: corpo ? JSON.stringify(corpo) : undefined, headers: { 'content-type': 'application/json' } }), v = (await r.json()).value; if (v && v.error) throw new Error(v.error + ' ' + v.message); return v; };
  const s = await wd('POST', '/session', { capabilities: { alwaysMatch: { browserName: 'safari' } } }), base = `/session/${s.sessionId}`; await wd('POST', base + '/window/rect', { x: 0, y: 30, width: 874, height: 430 }); await wd('POST', base + '/url', { url });
  return { ev: (js) => wd('POST', base + '/execute/sync', { script: js, args: [] }), foto: async (f) => fs.writeFileSync(f, Buffer.from(await wd('GET', base + '/screenshot'), 'base64')), chiudi: () => wd('DELETE', base), versione: s.capabilities.browserVersion };
}
const tempo = (nome) => { if (process.platform !== 'darwin') return NaN; return execSync('ps -axo time,comm').toString().split('\n').filter((r) => r.includes(nome)).reduce((s, r) => { const p = r.trim().split(/\s+/)[0].split(':').map(Number); return s + p.reduce((t, x) => t * 60 + x, 0) * 1000; }, 0); };

(async () => {
  let guida = null; if (CHI === 'safari') { guida = spawn('safaridriver', ['-p', '4444'], { stdio: 'inherit' }); await dormi(2000); }
  const R = {}, V = {}, ordine = [...PAGINE, ...[...PAGINE].reverse()]; let detto = false;
  for (let k = 0; k < ordine.length; k++) {
    const [nome, come] = ordine[k], p = await apri(`http://127.0.0.1:${PORTA}/misura.html?mappa=castello&modo=palla&scheda=guidato&scala=0.8&${come}`), t0 = Date.now(); let pronto = false;
    while (!(pronto = await p.ev('return !!(window.__pw_guida && window.__pw_guida.pronto)')) && Date.now() - t0 < 120000) await dormi(500);
    if (!pronto) { console.log(nome, 'NON PARTE', JSON.stringify(await p.ev('return __g.guai'))); await p.foto(path.join(ESITI, `${CHI}-${nome.replace(/ /g, '_')}-fermo.png`)); await p.chiudi(); continue; }
    if (!detto) { detto = true; console.log(CHI, p.versione, JSON.stringify(await p.ev("const g = __g.gl, d = g.getExtension('WEBGL_debug_renderer_info'); return [g.getParameter(d ? d.UNMASKED_RENDERER_WEBGL : g.RENDERER), g.drawingBufferWidth, g.drawingBufferHeight, innerWidth, innerHeight, navigator.userAgent]"))); }
    const metti = async (v) => { await p.ev(`window.__pw_guida.chiesta = '${v}'`); const t = Date.now(); while ((await p.ev('return window.__pw_guida.fatta')) !== v) { if (Date.now() - t > 30000) throw new Error('la voce non si mette: ' + v); await dormi(40); } await dormi(600); };
    const pesa = async (libero, fermo) => {
      const w = tempo('WebContent'), g = tempo('WebKit.GPU'), a = await p.ev('__g.lavori = []; return [performance.now(), __g.quanti]'); await dormi(libero);
      const b = await p.ev('return [performance.now(), __g.quanti, __g.lavori]'), n = b[1] - a[1], cpu = [(tempo('WebContent') - w) / n, (tempo('WebKit.GPU') - g) / n];
      await p.ev('__g.costi = []; __g.sincro = true'); await dormi(fermo); const costi = await p.ev('__g.sincro = false; return __g.costi.slice(2)');
      return { giro: (b[0] - a[0]) / n, lavoro: med(b[2]), costo: med(costi), pagina: cpu[0], grafico: cpu[1] };
    };
    for (let i = 0; i < 4; i++) (R[nome] = R[nome] || []).push(await pesa(2000, 1000));
    if (k < PAGINE.length) await p.foto(path.join(ESITI, `${CHI}-${nome.replace(/ /g, '_')}.png`));
    if (nome === 'base' && VOCI.length) { for (const v of VOCI) await metti(v); for (let g = 0; g < 2; g++) for (const v of VOCI) { await metti(''); const a = await pesa(900, 900); await metti(v); const z = await pesa(900, 900); (V[v] = V[v] || []).push([a, z]); } }
    const guai = await p.ev('return [__g.guai.slice(0, 4), __g.gl.getError()]'); if (guai[0].length || guai[1]) console.log(nome, 'guai', JSON.stringify(guai)); await p.chiudi();
  }
  const campi = ['costo', 'giro', 'lavoro', 'pagina', 'grafico']; console.log('\nmillesimi a fotogramma: costo aspettando la scheda, giro lasciandola correre, lavoro della pagina, processore della pagina, del processo grafico');
  console.log('pagina'.padEnd(44) + campi.map((c) => c.padStart(16)).join('')); for (const [n, l] of Object.entries(R)) console.log(n.padEnd(44) + campi.map((c) => { const x = l.map((e) => e[c]); return `${med(x).toFixed(1)} (${Math.min(...x).toFixed(1)}-${Math.max(...x).toFixed(1)})`.padStart(16); }).join(''));
  if (Object.keys(V).length) console.log('\nvoce, differenza dalla base accanto'); for (const [v, l] of Object.entries(V)) console.log(v.padEnd(44) + campi.map((c) => `${med(l.map(([a, z]) => z[c] - a[c])).toFixed(1)} (${med(l.map(([a, z]) => (z[c] / a[c] - 1) * 100)).toFixed(0)}%)`.padStart(16)).join(''));
  fs.writeFileSync(path.join(ESITI, `${CHI}.json`), JSON.stringify({ R, V })); if (guida) guida.kill(); process.exit(0);
})().catch((e) => { console.log('CADUTO', e); process.exit(1); });
