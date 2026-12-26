// Attrezzo di lavorazione (tappa 20, 26/12/2026): **la prima apertura vera**, e quelle dopo. Serve la cartella come GitHub
// Pages (compressa, `max-age=600`, ETag) ma piano, a 10 Mbit, e filma la pagina: dal tocco sull'indirizzo alla Home.
//
// La barra si guarda **nel filmato** e non chiedendola alla pagina: mentre il gioco si accende la pagina non risponde, e
// l'unica cosa che conta è se a video si muove. Per ogni apertura stampa quando si vede la prima immagine, quando se ne va
// il caricamento, e il tempo più lungo in cui niente si è mosso.
//
// Uso:  node tools/prova_apertura_web.js <cartella della pagina> <dove mettere i fotogrammi> [megabit]
//       [aperture=prima,seconda,senza_rete,...] [pubblica=<cartella nuova>] [attesa=<secondi per vecchia>]
// `aperture`, nell'ordine in cui si fanno, tutte sullo stesso telefono: prima (memoria vuota) · seconda · pubblica (sul server
// c'è una pubblicazione nuova) · senza_rete (il server non risponde) · mai_visto (senza rete, con l'operaio e niente gioco) ·
// vecchia (una pagina di prima del 26/12/2026, che non dice quando è pronta: si aspetta mezzo minuto) · in_piedi (telefono in
// verticale, poi girato).
const { chromium } = require('C:/Users/Utente/Desktop/claude/nextbot/node_modules/playwright');
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib'), crypto = require('crypto');

let cartella = path.resolve(process.argv[2]);
const FUORI = path.resolve(process.argv[3]);
const MEGABIT = Number(process.argv.slice(4).find((a) => /^[\d.]+$/.test(a)) || 10);
const voce = (nome, serie) => (process.argv.find((a) => a.startsWith(nome + '=')) || nome + '=' + serie).split('=')[1];
const APERTURE = voce('aperture', 'prima,seconda,senza_rete').split(',');
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.webp': 'image/webp', '.png': 'image/png', '.txt': 'text/plain' };

// ---- il server: come GitHub Pages, con la rete di un telefono
const pronti = new Map();
let acceso = true, mandati = 0, richieste = [];
function file(nome) {
  const f = path.join(cartella, nome), chiave = f + fs.statSync(f).mtimeMs;
  if (!pronti.has(chiave)) {
    const intero = fs.readFileSync(f), comprimi = /\.(html|js|json|wasm|pck|txt)$/.test(nome);
    pronti.set(chiave, { corpo: comprimi ? zlib.gzipSync(intero, { level: 6 }) : intero, comprimi, etag: '"' + crypto.createHash('md5').update(intero).digest('hex') + '"' });
  }
  return pronti.get(chiave);
}
// Una fila sola per tutti: i file si dividono la rete, a pezzi da 16 KB.
const fila = [];
let resto = 0, orologio = Date.now();
setInterval(() => {
  // Si conta il tempo passato davvero: su Windows un giro da 20 ms ne dura 31.
  const ora = Date.now();
  resto = Math.min(resto, 0) + MEGABIT * 1e6 / 8 * Math.min(ora - orologio, 200) / 1000;
  orologio = ora;
  while (resto > 0 && fila.length) {
    const t = fila.shift(), pezzo = t.corpo.subarray(t.da, t.da + 16384);
    if (t.risposta.destroyed || !acceso) { t.risposta.destroy(); continue; }
    t.risposta.write(pezzo); t.da += pezzo.length; resto -= pezzo.length; mandati += pezzo.length;
    if (t.da >= t.corpo.length) t.risposta.end(); else fila.push(t);
  }
}, 20);
const server = http.createServer((chiesta, risposta) => {
  if (!acceso) { chiesta.socket.destroy(); return; }
  const nome = decodeURIComponent(chiesta.url.split('?')[0]).replace(/^\//, '') || 'index.html';
  if (!fs.existsSync(path.join(cartella, nome))) { risposta.writeHead(404); risposta.end(); return; }
  const f = file(nome), testa = { ETag: f.etag, 'Cache-Control': 'max-age=600', 'Content-Type': TIPI[path.extname(nome)] || 'application/octet-stream' };
  setTimeout(() => {
    if (chiesta.headers['if-none-match'] === f.etag) { richieste.push(nome + ' 304'); risposta.writeHead(304, testa); risposta.end(); return; }
    richieste.push(nome + ' ' + Math.round(f.corpo.length / 1024) + ' KB');
    if (f.comprimi) testa['Content-Encoding'] = 'gzip';
    testa['Content-Length'] = f.corpo.length;
    risposta.writeHead(200, testa); fila.push({ risposta, corpo: f.corpo, da: 0 });
  }, 40);
});

(async () => {
  for (const f of fs.readdirSync(cartella)) file(f);
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const URL = 'http://127.0.0.1:' + server.address().port + '/';
  const casa = fs.mkdtempSync(path.join(FUORI, 'telefono-'));
  const contesto = await chromium.launchPersistentContext(casa, { headless: false, viewport: { width: 874, height: 402 },
    // La sonda non deve arrivare al Server 2. Non con `route`: Playwright, se intercetta, spegne la memoria del browser.
    args: ['--host-resolver-rules=MAP *.sslip.io 127.0.0.1:9', '--ignore-gpu-blocklist', '--force_low_power_gpu', '--window-position=-3200,0', '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding'] });
  // I fotogrammi saltati, dalla parte della pagina: dopo la Home il filmato non basta, perché lì quasi niente si muove.
  await contesto.addInitScript(() => { window.__buchi = []; let prima = performance.now();
    const giro = () => { const ora = performance.now(); if (ora - prima > 120) window.__buchi.push([Math.round(prima), Math.round(ora - prima)]); prima = ora; requestAnimationFrame(giro); }; requestAnimationFrame(giro); });
  const primaPagina = contesto.pages()[0];
  const scheda = await primaPagina.evaluate(() => { const g = document.createElement('canvas').getContext('webgl2'), e = g && g.getExtension('WEBGL_debug_renderer_info'); return e ? g.getParameter(e.UNMASKED_RENDERER_WEBGL) : 'ignota'; });
  console.log('scheda: ' + scheda);
  if (/nvidia/i.test(scheda)) { console.log("e' la NVIDIA: non misuro"); await contesto.close(); process.exit(2); }

  for (const apertura of APERTURE) {
    acceso = true;
    if (apertura === 'mai_visto') {
      const chi = await contesto.newPage();
      await chi.goto(URL + 'misure.html');
      await chi.evaluate(async () => { const c = await caches.open('pentawall'); for (const r of await c.keys()) if (!r.url.endsWith('offline.html')) await c.delete(r); });
      await chi.close();
    }
    acceso = !/senza_rete|mai_visto/.test(apertura);
    if (apertura === 'pubblica') cartella = path.resolve(voce('pubblica', cartella));
    const dove = path.join(FUORI, apertura); fs.mkdirSync(dove, { recursive: true });
    mandati = 0; richieste = [];
    const pagina = await contesto.newPage();
    if (apertura === 'in_piedi') await pagina.setViewportSize({ width: 402, height: 874 });
    const errori = [];
    pagina.on('console', (m) => { if (/error/i.test(m.type()) || /SCRIPT ERROR/.test(m.text())) errori.push(m.text().slice(0, 160)); });
    const cdp = await contesto.newCDPSession(pagina);
    const film = [];
    cdp.on('Page.screencastFrame', (f) => { film.push({ a: Date.now(), dati: f.data }); cdp.send('Page.screencastFrameAck', { sessionId: f.sessionId }).catch(() => {}); });
    await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 60, maxWidth: 874, maxHeight: 874, everyNthFrame: 3 });
    const inizio = Date.now();
    await pagina.goto(URL, { waitUntil: 'commit' }).catch((e) => console.log('  goto: ' + String(e).split('\n')[0]));
    let pronto = 0;
    const limite = apertura === 'vecchia' ? 1000 * Number(voce('attesa', '30')) : acceso ? 240000 : 40000;
    while (Date.now() - inizio < limite && !pronto) {
      await new Promise((r) => setTimeout(r, 250));
      pronto = await Promise.race([pagina.evaluate(() => (window.pwPronto && window.pwPronto.a) || 0).catch(() => 0), new Promise((r) => setTimeout(() => r(0), 20000))]);
      if (!acceso && Date.now() - inizio > 12000 && !(await pagina.evaluate(() => !!window.pwPronto && !document.querySelector('.fermo')).catch(() => false))) break;
    }
    const allaHome = Date.now() - inizio;
    // Dopo la Home si aspetta: l'operaio mette da parte i file, e la partita si prepara.
    await new Promise((r) => setTimeout(r, apertura === 'prima' ? 14000 : 3000));
    await cdp.send('Page.stopScreencast').catch(() => {});
    film.forEach((f, i) => { f.nome = String(i).padStart(4, '0') + '-' + String(f.a - inizio).padStart(6, '0') + '.jpg'; fs.writeFileSync(path.join(dove, f.nome), Buffer.from(f.dati, 'base64')); });
    if (apertura === 'in_piedi') {
      await pagina.screenshot({ path: path.join(FUORI, 'in_piedi-prima.png') });
      await pagina.setViewportSize({ width: 874, height: 402 });
      await new Promise((r) => setTimeout(r, 1500));
    }
    const versione = await pagina.evaluate(() => fetch('versione.txt').then((r) => r.text())).catch(() => '');
    console.log(`[${apertura}] ${pronto ? 'la Home dopo ' + (pronto / 1000).toFixed(1) + ' s' : 'niente Home in ' + (allaHome / 1000).toFixed(0) + ' s'}; fotogrammi filmati ${film.length}, il primo a ${film.length ? film[0].a - inizio : '-'} ms; dalla rete ${(mandati / 1048576).toFixed(1)} MB in ${richieste.length} richieste; versione ${versione.slice(0, 7)}`);
    const buchi = await pagina.evaluate(() => window.__buchi).catch(() => []);
    if (pronto) console.log('  fermi dopo la Home (a quanti ms da lei: quanto): ' + (buchi.filter((b) => b[0] > pronto).map((b) => `${Math.round(b[0] - pronto)}: ${b[1]}`).join(' · ') || 'nessuno'));
    console.log('  ' + richieste.slice(0, 40).join(' · '));
    for (const e of errori.slice(0, 6)) console.log('  errore: ' + e);
    await pagina.screenshot({ path: path.join(FUORI, apertura + '-fine.png') }).catch(() => {});
    await pagina.close();
  }
  await contesto.close(); server.close(); process.exit(0);
})();
