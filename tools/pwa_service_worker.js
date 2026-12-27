// L'operaio di servizio di PENTAWALL installato sulla schermata Home.
//
// Prende il posto di quello che scrive Godot in fase di esportazione, e cambia
// una cosa sola ma decisiva: **quello di Godot serve prima la copia in cache**,
// quindi una versione appena pubblicata arriva sul telefono soltanto al secondo
// avvio. Qui la regola è rovesciata: **prima la rete**.
//
// Ogni file viene chiesto al server con `cache: 'no-cache'`, che obbliga il
// browser a domandare «è cambiato?» invece di fidarsi dei dieci minuti di
// validità che manda GitHub Pages (`Cache-Control: max-age=600`). Se il file non
// è cambiato il server risponde «304 non modificato» e non si scarica niente:
// l'avvio resta veloce — conta, perché `index.wasm` pesa quasi 38 MB — ma la
// versione è sempre quella pubblicata per ultima.
//
// La copia in cache serve solo come rete di sicurezza: senza campo il gioco
// parte lo stesso, con l'ultima versione scaricata. Si riscrive soltanto quando
// il file è cambiato davvero, e lo si riconosce dall'`ETag`: senza quella
// guardia si riscriverebbero 38 MB sul telefono a ogni avvio.
//
// **La copia si scrive intanto, non prima** (06/10/2026). Fino ad allora l'operaio
// scaricava tutto il file, lo scriveva in cache e solo dopo lo passava al gioco: a
// ogni pubblicazione la barra di caricamento si fermava al 35% (il motore c'era, il
// pacchetto da 74 MB no) per tutto lo scaricamento, e sul telefono, la sera del
// 05/10/2026, non è più ripartita. Adesso il file va al gioco mentre arriva, e la
// barra cammina con lui.
//
// **Senza rete** (26/12/2026). La pagina che lo dice (`web/senza_rete.html`) si mette da parte quando l'operaio si
// installa, e si dà a chi apre senza rete un gioco che qui non c'è ancora. E il gioco c'è già dalla prima volta: quando
// la Home è sullo schermo la pagina manda l'elenco dei suoi file («tieni»), e l'operaio copia quelli che il browser ha
// appena scaricato, senza chiederli di nuovo al server.
//
// **Le mappe a parte** (27/12/2026) non passano di qui: il nome del loro file porta l'impronta di quello che c'è dentro,
// quindi alla rete non c'è niente da chiedere, e pesano. Le tiene la pagina in un deposito suo (`web/pagina.html`).
//
// Questo file non cambia da una pubblicazione all'altra, ed è voluto: un operaio
// di servizio che resta identico non ha versioni vecchie da smaltire. Quando
// cambia (l'ultima volta il 27/12/2026), la prima apertura lo installa mentre il
// vecchio serve ancora quella pagina, e dalla seconda lavora il nuovo.

const CACHE = 'pentawall';
const SENZA_RETE = 'index.offline.html';
const MAPPA_A_PARTE = /-[0-9a-f]{12}\.pck$/;

// Il nuovo operaio entra in servizio subito, senza aspettare che si chiudano le
// schede aperte, e prende in carico anche la pagina già a video.
self.addEventListener('install', (evento) => {
	self.skipWaiting();
	evento.waitUntil(caches.open(CACHE).then((cache) => cache.add(new Request(SENZA_RETE, { cache: 'no-cache' }))).catch(() => {}));
});
self.addEventListener('activate', (evento) => evento.waitUntil((async () => {
	await self.clients.claim();
	// Un operaio di prima, se ha visto passare una mappa a parte, ne ha tenuta una copia: sono decine di MB in più.
	const cache = await caches.open(CACHE);
	for (const richiesta of await cache.keys()) {
		if (MAPPA_A_PARTE.test(richiesta.url)) {
			await cache.delete(richiesta);
		}
	}
})()));

self.addEventListener('fetch', (evento) => {
	const richiesta = evento.request;
	if (richiesta.method !== 'GET') {
		return;
	}
	// Solo roba nostra: quello che sta su altri domini passa senza essere toccato.
	if (new URL(richiesta.url).origin !== self.location.origin || MAPPA_A_PARTE.test(richiesta.url)) {
		return;
	}

	evento.respondWith((async () => {
		const indirizzo = richiesta.url;
		try {
			const risposta = await fetch(indirizzo, { cache: 'no-cache', credentials: 'same-origin' });
			if (risposta && risposta.ok) {
				evento.waitUntil(aggiornaLaCopia(indirizzo, risposta.clone()));
			}
			return risposta;
		} catch (senzaRete) {
			const cache = await caches.open(CACHE);
			const apre = richiesta.mode === 'navigate';
			const copia = await cache.match(indirizzo, { ignoreSearch: apre })
				|| (apre && await cache.match(new URL(SENZA_RETE, self.registration.scope).href));
			if (copia) {
				return copia;
			}
			throw senzaRete;
		}
	})());
});

// I file del gioco che la pagina ha già: la prima volta li ha chiesti prima che l'operaio ci fosse.
self.addEventListener('message', (evento) => {
	if (evento.data && evento.data.tieni) {
		evento.waitUntil(tieni(evento.data.tieni));
	}
});

async function tieni(file) {
	const cache = await caches.open(CACHE);
	for (const nome of file) {
		const indirizzo = new URL(nome, self.registration.scope).href;
		try {
			if (await cache.match(indirizzo) === undefined) {
				// Solo dalla memoria del browser: se non ce l'ha non si scarica, ci pensa la prossima apertura.
				const risposta = await fetch(indirizzo, { cache: 'only-if-cached', mode: 'same-origin' });
				if (risposta.ok) {
					await cache.put(indirizzo, risposta);
				}
			}
		} catch (nonCe) {
			// Resta come prima.
		}
	}
}

// La copia di riserva, scritta mentre il gioco legge l'originale. Se il file non è
// cambiato la copia si lascia andare subito: tenuta lì, il browser ne terrebbe in
// memoria tutto il contenuto. Se la scrittura non riesce (memoria piena) non importa:
// il gioco ha già il suo file, e la riserva resta quella di prima.
async function aggiornaLaCopia(indirizzo, risposta) {
	try {
		const cache = await caches.open(CACHE);
		const vecchia = await cache.match(indirizzo);
		if (vecchia !== undefined && vecchia.headers.get('ETag') === risposta.headers.get('ETag')) {
			if (risposta.body) {
				await risposta.body.cancel();
			}
			return;
		}
		await cache.put(indirizzo, risposta);
	} catch (errore) {
		// Solo la riserva non si è aggiornata.
	}
}
