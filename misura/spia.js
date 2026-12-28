// spia.js: sta in testa alla pagina delle misure (`misura.html`, la fa `misura_mac.js`). Prima che nasca il contesto applica quello che chiede
// l'indirizzo: `nudo=1` lo schermo vero senza profondita' e non conservato, `ponte=1` tutto `ponte.js`, `dritto=1` niente foglio di stile che raddrizza.
(() => {
  const chiede = (x) => new RegExp('[?&]' + x + '=1').test(location.search);
  Object.defineProperty(window, 'devicePixelRatio', { get: () => 3 }); // la tela dell'iPhone, 2622 x 1014, anche su uno schermo normale
  const G = window.__g = { costi: [], lavori: [], quanti: 0, guai: [], sincro: false }, apri = HTMLCanvasElement.prototype.getContext, px = new Uint8Array(4);
  window.addEventListener('error', (e) => G.guai.push(String(e.message).slice(0, 160)));
  const errore = console.error; console.error = (...a) => { G.guai.push(a.join(' ').slice(0, 160)); errore.apply(console, a); };
  HTMLCanvasElement.prototype.getContext = function (t, c) {
    if (t === 'webgl2' && this.id === 'canvas' && c && chiede('nudo')) c = { ...c, preserveDrawingBuffer: false, depth: false };
    const g = apri.call(this, t, c); if (t === 'webgl2' && this.id === 'canvas' && g) G.gl = g; return g;
  };
  if (chiede('ponte')) window.__ponte({ pigro: 1, fondo: 1, pulito: 1, nudo: 1 });
  if (chiede('dritto')) document.addEventListener('DOMContentLoaded', () => { const s = document.createElement('style'); s.textContent = '#canvas { transform: none !important; }'; document.head.append(s); });
  // la pesa: aspetta la scheda prima e dopo il fotogramma (`readPixels` di un punto dello schermo)
  const aspetta = (g) => { const l = g.getParameter(g.READ_FRAMEBUFFER_BINDING), k = g.getParameter(g.PIXEL_PACK_BUFFER_BINDING); if (k) g.bindBuffer(g.PIXEL_PACK_BUFFER, null); g.bindFramebuffer(g.READ_FRAMEBUFFER, null); g.readPixels(0, 0, 1, 1, g.RGBA, g.UNSIGNED_BYTE, px); g.bindFramebuffer(g.READ_FRAMEBUFFER, l); if (k) g.bindBuffer(g.PIXEL_PACK_BUFFER, k); };
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (cb) => raf((ts) => {
    G.quanti++; const g = G.gl; if (!g) return cb(ts);
    if (G.sincro) aspetta(g); const a = performance.now(); cb(ts); G.lavori.push(performance.now() - a);
    if (G.sincro) { aspetta(g); G.costi.push(performance.now() - a); }
  });
})();
