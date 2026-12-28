// ponte.js: **la stessa immagine con meno memoria spostata** (prototipo per `web/pagina.html`). Va messo prima che nasca il contesto.
// Su Safari (ANGLE su Metal) ogni volta che si cambia cornice la passata si chiude: colore e profondita' vanno in memoria, e tornando si rileggono, anche se
// in mezzo non si e' disegnato niente e anche se la profondita' non la guarda nessuno. Qui, senza `invalidateFramebuffer`:
//  - pigro:   la cornice si cambia davvero solo quando ci si disegna (Godot passa dallo schermo e torna indietro a vuoto);
//  - fondo:   la profondita' si attacca solo alla cornice dove qualcuno la usa;
//  - pulito:  una passata che copre tutto comincia pulendo, cosi' non rilegge quello che c'era;
//  - diretto: si disegna nello schermo vero, senza quello di scorta di Emscripten e la sua copia;
//  - nudo:    lo schermo vero non ha profondita' e non si conserva da un fotogramma all'altro.
window.__ponte = (come) => {
  const P = WebGL2RenderingContext.prototype, V = P, D = 0x8CA9, R = 0x8CA8, T = 0x8D40, FONDI = new Set([0x821A, 0x8D00, 0x8D20]);
  const S = { saltate: 0, rimandate: 0, pulite: 0, copie: 0 }; const vere = {}; const v = (n) => (vere[n] = vere[n] || P[n]);
  if (come.nudo) { const apri = HTMLCanvasElement.prototype.getContext; HTMLCanvasElement.prototype.getContext = function (t, c) { return apri.call(this, t, t === 'webgl2' && this.id === 'canvas' && c ? { ...c, preserveDrawingBuffer: false, depth: false } : c); }; }
  let scorta = null, voluta = null, messa = null, legge = null, nuova = false, prova = false, mescola = false, ritaglio = false; const attesa = new Map();
  const lega = v('bindFramebuffer'), crea = v('createFramebuffer'), attacca2 = v('framebufferTexture2D'), attaccaR = v('framebufferRenderbuffer');
  const qui = (f) => (come.diretto && f === scorta ? null : f);
  const metti = (g, profonda) => { // adesso si disegna: la cornice voluta diventa quella vera
    if (voluta !== messa) { lega.call(g, D, qui(voluta)); messa = voluta; nuova = true; }
    if (profonda && attesa.has(messa)) { for (const a of attesa.get(messa)) (a[0] ? attacca2 : attaccaR).call(g, D, ...a[1]); attesa.delete(messa); }
  };
  P.createFramebuffer = function () { const f = crea.call(this); scorta = scorta || f; return f; };
  P.bindFramebuffer = function (dove, f) {
    if (dove !== D) { if (legge !== f) { lega.call(this, R, qui(f)); legge = f; } if (dove === R) return; }
    if (voluta !== f && come.pigro) S.rimandate++;
    voluta = f; if (!come.pigro) metti(this, false);
  };
  for (const [nome, immagine] of [['framebufferTexture2D', true], ['framebufferRenderbuffer', false]]) { const a0 = v(nome); P[nome] = function (dove, punto, ...resto) {
    if (dove !== R) { if (voluta !== messa) { lega.call(this, D, qui(voluta)); messa = voluta; nuova = true; }
      if (come.fondo && FONDI.has(punto) && resto[1]) { const l = attesa.get(messa) || []; l.push([immagine, [punto, ...resto]]); attesa.set(messa, l); return; } }
    a0.call(this, dove === T ? D : dove, punto, ...resto); }; }
  P.framebufferTextureLayer = ((a0) => function (dove, ...a) { if (dove !== R) metti(this, true); a0.call(this, dove === T ? D : dove, ...a); })(v('framebufferTextureLayer'));
  P.deleteFramebuffer = ((a0) => function (f) { if (f === voluta || f === messa) { voluta = messa = null; lega.call(this, D, qui(null)); } if (f === legge) legge = null; attesa.delete(f); a0.call(this, f); })(v('deleteFramebuffer'));
  for (const [nome, cosa] of [['enable', true], ['disable', false]]) { const a0 = v(nome); P[nome] = function (x) { if (x === 0x0B71) prova = cosa; else if (x === 0x0BE2) mescola = cosa; else if (x === 0x0C11) ritaglio = cosa; a0.call(this, x); }; }
  for (const nome of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements']) { const a0 = v(nome); P[nome] = function (...a) {
    metti(this, prova);
    if (nuova) { nuova = false; if (come.pulito && !mescola && !ritaglio && !prova && nome === 'drawArrays' && ((a[2] === 3 && a[0] === 4) || messa === scorta)) { S.pulite++; vere.clear0.call(this, 0x4000); } }
    a0.apply(this, a); }; }
  vere.clear0 = v('clear'); P.clear = function (m) { metti(this, (m & 0x500) !== 0); nuova = false; vere.clear0.call(this, m); };
  for (const nome of ['clearBufferfv', 'clearBufferiv', 'clearBufferuiv', 'clearBufferfi']) { const a0 = v(nome); P[nome] = function (b, ...a) { metti(this, b !== 0x1800); nuova = false; a0.call(this, b, ...a); }; }
  for (const nome of ['checkFramebufferStatus', 'invalidateFramebuffer', 'invalidateSubFramebuffer', 'drawBuffers', 'getFramebufferAttachmentParameter', 'beginTransformFeedback']) { const a0 = v(nome); P[nome] = function (...a) { if (nome !== 'beginTransformFeedback') metti(this, false); return a0.apply(this, a); }; }
  const leggi = v('getParameter'); P.getParameter = function (x) { if (x === 0x8CA6) return voluta; if (x === 0x8CAA) return legge; return leggi.call(this, x); };
  const copia = v('blitFramebuffer'); P.blitFramebuffer = function (...a) {
    if (come.diretto && legge === scorta && voluta === null) { S.copie++; return; }
    metti(this, (a[8] & 0x500) !== 0); nuova = false; copia.apply(this, a); };
  window.__ponte_conti = S;
};
