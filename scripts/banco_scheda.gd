class_name BancoScheda
extends Node

## **Il banco della scheda video** (tappa 9, seconda parte, 04/10/2026).
##
## Il telefono va a 30 fotogrammi al secondo, e la sonda dice che il gioco lavora
## 5-6 ms su 33: il resto è la scheda video, o il browser fra il gioco e la scheda. Da
## qui la scheda del telefono non si misura, e tagliare al buio costerebbe una partita
## per ogni tentativo. Il banco si apre da un indirizzo (`…/pentawall/?scheda`),
## entra in partita da solo, ferma i sei corpi in vista dal ballatoio e poi **spegne
## una cosa alla volta**. Per ognuna misura due numeri:
## - i fotogrammi al secondo come li vede chi gioca, a scalini (60 o 30);
## - **il costo vero di un fotogramma**: a fine fotogramma si chiede un pixel alla
##   scheda video, e la risposta arriva solo quando la scheda ha finito tutto. Così lo
##   scalino dei 30 non nasconde niente: 19 ms e 31 ms restano due numeri diversi.
## Il costo si divide in due: **il lavoro** del gioco (calcolo e preparazione del
## disegno, fino all'ultima chiamata) e **l'attesa** della scheda dopo l'ultima
## chiamata. Ogni misura manda una riga alla sonda, con `scena=banco`. Dal gioco normale non si
## arriva qui, e i banchi di prova dietro i cinque tocchi sono un'altra cosa.
##
## **Il telefono ha due velocità** (04/10/2026, primo banco in Safari). Per i primi
## 20-35 secondi di gioco un fotogramma costava 12 ms; poi, con la stessa inquadratura
## ferma, 43-46 ms, fino alla fine. Le partite dalla Home fanno lo stesso: 60 fotogrammi
## per una ventina di secondi, poi meno. Sul PC, in due minuti e mezzo di partita, nodi e
## memoria restano fermi: non è il gioco che cresce, è il telefono che dopo lo scatto
## iniziale rallenta (calore o tetto di consumo: da qui non si distingue). Quello che
## conta è la seconda velocità, dove si gioca quasi tutta la partita. Quindi il banco:
## - prima **scalda**: misura l'inquadratura com'è (`caldo`) per un minuto e mezzo, e
##   le righe mostrano quando il telefono cambia velocità;
## - poi misura **a coppie**: ogni voce subito dopo una misura di riferimento (`base`),
##   così ogni confronto è fra due momenti vicini, con il telefono nello stesso stato.
##   Nel primo banco le voci stavano in fila fra due «base», e quando il telefono ha
##   cambiato velocità a metà non si poteva più confrontare niente.

## Le voci, in ordine; ognuna preceduta da una misura «base».
## «animazioni» lascia i corpi in scena ma ferma i loro scheletri: in Compatibility
## ogni pezzo di corpo animato si deforma a ogni fotogramma con un passaggio suo sulla
## scheda (`mesh_storage.cpp` di 4.7.2, `update_mesh_instances`), e questa voce dice
## quanto costa deformare rispetto a disegnare.
## «pieno» rimette tutti i corpi ad animarsi a ogni fotogramma, com'era fino al
## 04/10/2026 (`Corpo.ritmo_pieno`): dice quanto vale il ritmo.
## Le voci si possono scegliere dall'indirizzo: `?scheda=risoluzione,bagliore`; e il
## riscaldamento con `caldo=` in secondi (`?scheda=bagliore&caldo=0`).
## «pixel» rimette la luce su ogni pixel ai pezzi dell'arena, com'era fino al
## 04/10/2026 (`Arena._luce_per_vertice`): dice quanto vale ancora quella scelta. Nel
## banco di quel giorno, alla seconda velocità del telefono, la luce per vertice ha
## portato il fotogramma da 46 a 11 ms.
## **Le voci del castello** (27/12/2026): «intero» disegna tutto il castello, com'era prima degli elenchi (`AltoLivelloVista`); «erba» toglie
## ciuffi e ciottoli; «pietra» toglie le mura e la terra. Per esempio `?mappa=castello&modo=palla&scheda=intero,risoluzione,erba&caldo=40`.
const VOCI := ["intero", "erba", "pietra", "bagliore", "antialias", "pixel", "animazioni", "pieno", "corpi", "contorni",
		"pubblico", "interfaccia", "risoluzione", "vuota"]
## Quanto si scalda, in secondi, prima delle coppie.
const RISCALDA := 90.0
## Fotogrammi dopo ogni cambio, prima di misurare: il primo fotogramma di una voce
## nuova può compilare uno shader.
const ASSESTA := 20
## Fotogrammi contati per i fotogrammi al secondo.
const CONTA := 40
## Fotogrammi pesati uno per uno, aspettando la scheda video.
const PESA := 40
## Fotogrammi dopo aver riacceso, prima della misura seguente.
const RIPOSA := 10
## Dove si ferma chi gioca: sul ballatoio, che guarda il cuore dell'arena.
const DOVE_GIOCATORE := Vector3(0.0, 7.05, 24.25)
## Dove si fermano gli avversari: due sul ballatoio, dentro i quindici metri del
## contorno; tre nel catino e nell'ala ocra, lontani. Posti cresciuti con l'arena
## (× 80/66, 06/10/2026).
const POSTI := [Vector3(-6.05, 7.0, 20.0), Vector3(6.05, 7.0, 20.6), Vector3(-4.85, -2.0, 0.0),
		Vector3(4.85, -2.0, -3.65), Vector3(0.0, 0.0, -23.0)]

## Nel castello: chi gioca entra dalla LIZZA e guarda il mastio, la vista che pesa di più; gli avversari davanti, sulla terra piana.
const DOVE_AL_CASTELLO := Vector3(11.4, 0.05, 3.0)
const GIRO_AL_CASTELLO := -22.0
const AL_CASTELLO := [Vector3(1.5, 0.0, -5.0), Vector3(4.0, 0.0, -7.0), Vector3(-1.0, 0.0, -8.0), Vector3(6.0, 0.0, -10.0), Vector3(2.0, 0.0, -11.0)]

## **La prova delle cadute** (`?scheda=cadute`, tappa 23, E8, 27/12/2026). Nel castello il telefono passa alla velocità lenta dopo una
## ventina di secondi, nelle altre mappe mai: qui si cerca che cosa ce lo porta. Un fermo completo di mezzo secondo lo rimette veloce, e
## senza cambiare niente ricade dopo 18 (la prova dei fermi, 27/12/2026: 0,25 secondi non bastano, 2,5 non durano di più). Quindi per ogni voce si
## cambia una cosa, si dà un fermo e si contano i secondi prima della caduta, fino a `ASPETTA_LA_CADUTA`. Le righe: `voce=`, `da=` i secondi
## dal fermo, `cade=1` se è lento. I fermi stanno solo qui dentro: nel gioco Ludovico non ne vuole.
const CADUTE := "cadute"
## **Il banco guidato da fuori** (`?scheda=guidato`): la pagina scrive in `window.__pw_guida.chiesta` le voci da spegnere («erba+corpi»), qui si
## spengono e si risponde in `fatta`. Tempi ed energia li misura chi guida, a coppie, senza ricaricare.
const GUIDATO := "guidato"
## Che cosa cambia in ogni voce, oltre a quello che c'è scritto. «snello» sono gli sprechi della pagina (`web/pagina.html`); le altre partono da lì.
const FILA_DELLE_CADUTE := [["snello"], [], ["snello", "erba"], ["snello", "visibili"], ["snello", "erba", "visibili"], ["snello", "disegno"],
		["snello", "fermi"], ["snello", "risoluzione"]]
const ASPETTA_LA_CADUTA := 38.0
const FERMO := 600
## È caduto quando un fotogramma costa tanto più che appena ripartito: da 12 a 34 nel castello intero, da 12 a 27 a nitidezza dimezzata.
const CADUTO := 1.7
## Si comincia con un tocco: senza, il browser non lascia tenere acceso lo schermo, e in cinque minuti il telefono può bloccarsi da
## solo. Il tocco si ferma qui, al gioco non arriva.
const TOCCO_JS := """
	(function () {
		var B = window.__pw_banco, nomi = ['touchstart', 'touchmove', 'touchend', 'mousedown', 'mouseup'];
		function tocco(e) {
			e.preventDefault();
			e.stopImmediatePropagation();
			if (e.type !== 'touchend' && e.type !== 'mouseup') return;
			nomi.forEach(function (n) { window.removeEventListener(n, tocco, true); });
			B.toccato = true;
			try { navigator.wakeLock.request('screen').then(function (s) { B.veglia = s; }).catch(function () {}); } catch (x) {}
		}
		nomi.forEach(function (n) { window.addEventListener(n, tocco, { capture: true, passive: false }); });
		B.pronto = true;
	})();
"""

## La pesa, in JavaScript. Prima di ogni fotogramma si aspetta che la scheda abbia
## finito il precedente; alla fine si aspetta che abbia finito questo. Si aspetta
## chiedendo un pixel dello schermo: il browser non può rispondere prima.
const PESA_JS := """
	(function () {
		if (window.__pw_banco) return;
		var B = window.__pw_banco = { sincro: false, t0: 0, costi: [], fermo: 0 };
		var tela = document.getElementById('canvas');
		var gl = tela && tela.getContext('webgl2');
		var pixel = new Uint8Array(4);
		B.aspetta = function () {
			if (!gl) return;
			var letto = gl.getParameter(gl.READ_FRAMEBUFFER_BINDING);
			var pacco = gl.getParameter(gl.PIXEL_PACK_BUFFER_BINDING);
			if (pacco) gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null);
			gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null);
			gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
			gl.bindFramebuffer(gl.READ_FRAMEBUFFER, letto);
			if (pacco) gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pacco);
		};
		var raf = window.requestAnimationFrame.bind(window);
		window.requestAnimationFrame = function (cb) {
			// Un fermo: il fotogramma seguente si chiede solo dopo. Intanto non gira niente.
			if (B.fermo > 0) {
				var quanto = B.fermo;
				B.fermo = 0;
				return setTimeout(function () { window.requestAnimationFrame(cb); }, quanto);
			}
			return raf(function (ts) {
				if (B.sincro) B.aspetta();
				B.t0 = performance.now();
				cb(ts);
			});
		};
		B.fine = function () {
			if (!B.sincro) return;
			var lavoro = performance.now() - B.t0;
			B.aspetta();
			B.costi.push(lavoro.toFixed(2) + ':' + (performance.now() - B.t0).toFixed(2));
		};
		B.leggi = function () { var c = B.costi; B.costi = []; return c.join(','); };
	})();
"""

var arena: Node
var sonda: Sonda
## Le voci di questo giro: tutte, o quelle scritte nell'indirizzo.
var voci: Array = VOCI
## I secondi di riscaldamento di questo giro: `RISCALDA`, o `caldo=` nell'indirizzo.
var riscaldamento := RISCALDA
## I secondi che si aspetta una caduta: `ASPETTA_LA_CADUTA`, o `aspetta=` nell'indirizzo.
var aspetta := ASPETTA_LA_CADUTA
var _pesando := false
var _scritta: Label
## Com'era ogni cosa spenta, per rimetterla esattamente com'era.
var _salvati := {}
var _pixel := {}


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), not voci.has(GUIDATO))
	if OS.has_feature("web"):
		JavaScriptBridge.eval(PESA_JS)
		var caldo: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('caldo') || '')", true)
		if caldo is String and (caldo as String).is_valid_float():
			riscaldamento = maxf(float(caldo), 0.0)
		var quanto: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('aspetta') || '')", true)
		if quanto is String and (quanto as String).is_valid_float():
			aspetta = maxf(float(quanto), 0.0)
	RenderingServer.frame_post_draw.connect(_dopo_il_disegno)
	_cartello()
	_lavora()


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_dopo_il_disegno):
		RenderingServer.frame_post_draw.disconnect(_dopo_il_disegno)


func _dopo_il_disegno() -> void:
	if _pesando and OS.has_feature("web"):
		JavaScriptBridge.eval("window.__pw_banco.fine()")


func _lavora() -> void:
	_scrivi("MISURO LA SCHEDA VIDEO · ASPETTO IL VIA")
	while float(arena.call("conto_alla_rovescia")) > 0.0 \
			or (arena.call("avversari") as Array).size() < Arena.NOMI.size():
		await get_tree().process_frame
	# Da qui le righe sono del banco: quelle della partita si chiudono.
	if sonda != null:
		sonda.fermati("banco")
	_metti_in_posa()
	await _fotogrammi(90)
	if voci.has(CADUTE):
		await _prova_delle_cadute()
		return
	if voci.has(GUIDATO):
		await _guidato()
		return
	var n := 0
	var inizio := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - inizio) / 1000.0 < riscaldamento:
		_scrivi("MISURO LA SCHEDA VIDEO · SCALDO · NON TOCCARE")
		n += 1
		await _misura(n, "caldo")
	for i in voci.size():
		_scrivi("MISURO LA SCHEDA VIDEO · %d DI %d · NON TOCCARE" % [i + 1, voci.size()])
		n += 1
		await _misura(n, "base")
		n += 1
		await _misura(n, voci[i])
	# L'ultima riga lo dice, così chi la legge sa che il giro è finito.
	n += 1
	await _misura(n, "base", true)
	_scrivi("FATTO · PUOI CHIUDERE")


func _prova_delle_cadute() -> void:
	# La partita non deve finire a metà prova, né annunciare l'ultimo minuto; e con tutti fermi il banco va avanti.
	arena.set("_tempo", 3600.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Questa scritta va letta prima di toccare: sotto l'orologio, e più grande.
	_scritta.offset_top = 128.0
	_scritta.add_theme_font_size_override("font_size", 32)
	_scrivi("TOCCA LO SCHERMO, POI NON TOCCARE PIÙ PER 6 MINUTI")
	if OS.has_feature("web"):
		JavaScriptBridge.eval(TOCCO_JS)
		while not bool(JavaScriptBridge.eval("!!window.__pw_banco.toccato", true)):
			await get_tree().process_frame
	_scrivi("CERCO CHE COSA RALLENTA · NON TOCCARE")
	# Le lettere della scritta e le prime cifre dell'orologio vanno alla scheda adesso.
	await _fotogrammi(480)
	var alto := arena.get_node_or_null("alto livello") as AltoLivello
	if alto != null:
		await alto.prepara_i_visibili()
	var n := 0
	for i in FILA_DELLE_CADUTE.size():
		var voci_insieme: Array = FILA_DELLE_CADUTE[i]
		var nome := "+".join(voci_insieme) if not voci_insieme.is_empty() else "base"
		for voce: String in voci_insieme:
			_spegni(voce)
		# Quello che compila, compila adesso.
		await _fotogrammi(60)
		await _ferma_tutto(FERMO)
		var dal_fermo := Time.get_ticks_msec()
		var da_veloce := INF
		while true:
			var da := float(Time.get_ticks_msec() - dal_fermo) / 1000.0
			var conto: Array = await _conta()
			var pesata: Array = await _pesa()
			var costo := _mediano(pesata[1])
			da_veloce = minf(da_veloce, costo)
			var cade := costo > da_veloce * CADUTO
			var finita := cade or da > aspetta
			n += 1
			_manda(n, nome, conto, pesata[0], pesata[1], finita and i == FILA_DELLE_CADUTE.size() - 1,
					"&prova=cadute&da=%.1f&cade=%d&veglia=%d" % [da, int(cade), _veglia()])
			if finita:
				break
		voci_insieme = voci_insieme.duplicate()
		voci_insieme.reverse()
		for voce: String in voci_insieme:
			_riaccendi(voce)
	_scrivi("FATTO · PUOI CHIUDERE")


func _guidato() -> void:
	arena.set("_tempo", 36000.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_scritta.visible = false
	await _fotogrammi(480)
	JavaScriptBridge.eval("window.__pw_guida = { chiesta: '', fatta: '', pronto: true }")
	var accese := PackedStringArray()
	var detto := ""
	while true:
		await _fotogrammi(12)
		var chiesta := str(JavaScriptBridge.eval("String(window.__pw_guida.chiesta)", true))
		if chiesta == detto:
			continue
		for i in range(accese.size() - 1, -1, -1):
			_riaccendi(accese[i])
		accese = chiesta.split("+", false)
		for voce in accese:
			_spegni(voce)
		detto = chiesta
		await _fotogrammi(4)
		var conto: Array = await _conta()
		JavaScriptBridge.eval("window.__pw_guida.fatta = '%s'; window.__pw_guida.conti = [%d, %d]" % [detto, int(conto[1]), int(conto[3])])


## Ferma tutto per `quanto` millesimi, e torna quanti ne sono passati davvero.
func _ferma_tutto(quanto: int) -> int:
	var prima := Time.get_ticks_msec()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__pw_banco.fermo = %d" % quanto)
	else:
		OS.delay_msec(quanto)
	await get_tree().process_frame
	return Time.get_ticks_msec() - prima


## Uno se il browser sta tenendo acceso lo schermo.
func _veglia() -> int:
	if not OS.has_feature("web"):
		return 0
	return int(bool(JavaScriptBridge.eval("!!(window.__pw_banco.veglia && !window.__pw_banco.veglia.released)", true)))


## Una misura: si spegne la voce («base» e «caldo» non spengono niente), si aspetta
## che si assesti, si conta, si pesa, si manda la riga e si riaccende.
func _misura(n: int, voce: String, ultima := false) -> void:
	_spegni(voce)
	await _fotogrammi(ASSESTA)
	var conto: Array = await _conta()
	var pesata: Array = await _pesa()
	_manda(n, voce, conto, pesata[0], pesata[1], ultima)
	_riaccendi(voce)
	await _fotogrammi(RIPOSA)


## Tutti fermi, sempre nello stesso posto: le voci si confrontano solo se
## l'inquadratura è la stessa. Gli avversari smettono di pensare e di camminare, ma
## la loro animazione continua e il contorno resta vivo.
func _metti_in_posa() -> void:
	var giocatore: Giocatore = arena.call("giocatore")
	var bots: Array = arena.call("avversari")
	var al_castello := AltoLivello.acceso() >= 0
	giocatore.global_position = DOVE_AL_CASTELLO if al_castello else DOVE_GIOCATORE
	giocatore.velocity = Vector3.ZERO
	if al_castello:
		(arena.get_node("alto livello") as AltoLivello).bagliore_fisso = true
		_ambiente().glow_enabled = AltoLivello.nuovo != AltoLivello.GRANDE # nel castello grande in partita non c'è mai
	giocatore.punta(GIRO_AL_CASTELLO if al_castello else 0.0, 4.0 if al_castello else -12.0)
	for i in bots.size():
		var bot := bots[i] as Avversario
		bot.set_physics_process(false)
		bot.velocity = Vector3.ZERO
		bot.global_position = DOVE_AL_CASTELLO + AL_CASTELLO[i % AL_CASTELLO.size()] if al_castello else POSTI[i % POSTI.size()]
		bot.rotation.y = PI


## I posti da cui si pesa (`v:lizza`), per mappa: dove sta chi gioca, giro, pendenza. I corpi gli stanno davanti, da quattro a dodici metri (tappa 24).
const POSTI_DEL_BANCO := {
	"castello": {"lizza": [DOVE_AL_CASTELLO, GIRO_AL_CASTELLO, 4.0], "porta": [Vector3(-23.6, 0.05, 3.4), 92.0, 5.0], "mastio": [Vector3(21.4, 0.05, -10.6), -14.0, 11.0],
			"lontano": [Vector3(-34.5, 0.05, 4.2), -80.0, 2.0], "muro": [Vector3(-23.6, 0.05, -4.4), 80.0, 7.0], "torre": [Vector3(-33.2, 0.05, 8.4), 112.0, 8.0],
			"striscio": [Vector3(-24.0, 0.05, -5.6), 88.0, 6.0], "cappella": [Vector3(38.0, 0.05, 17.4), 80.0, 5.0],
			"dentro": [Vector3(31.5, 0.05, -4.6), 135.0, 2.0], "soglia": [Vector3(26.2, 0.05, 8.6), 4.0, 3.0]},
	"castellone": {"partenza": [Vector3(-50.75, 0.05, 9.25), -180.0, 4.0], "ponte": [Vector3(-46.6, 0.05, 27.4), 42.6, 6.1], "lizza": [Vector3(-52.0, 0.05, 46.0), -64.9, 1.3], "borgo": [Vector3(-42.6, 0.05, -13.0), -21.4, 2.4],
			"mastio": [Vector3(7.5, 0.05, 19.6), 4.0, 13.7], "salone": [Vector3(-3.4, 0.05, -33.4), -44.5, 1.9], "segrete": [Vector3(-1.5, -4.95, 4.2), -38.5, -0.7],
			"chiostro": [Vector3(32.6, 0.05, 11.4), -34.8, 0.0], "cappella": [Vector3(15.6, 0.05, 39.0), 17.0, 3.6], "orti": [Vector3(58.6, 0.05, 31.6), 99.3, 3.9],
			"biblioteca": [Vector3(37.2, 0.05, -33.0), -27.5, 0.0]},
	"paese": {"tetti": [DOVE_GIOCATORE, 0.0, -12.0], "piazza": [Vector3(2.2, 0.05, 14.6), 3.0, 4.0], "vicoli": [Vector3(-39.8, 0.05, 7.0), 30.0, 4.0],
			"mercato": [Vector3(34.2, 0.05, 25.4), 0.0, 4.0]}}


static var dove_sta := "" ## il posto acceso adesso
static var tutti_davanti := false ## la voce «tutti»: tutti gli avversari davanti a chi gioca


func _vai(dove: String) -> void:
	dove_sta = dove
	var v: Array = POSTI_DEL_BANCO[String(arena.call("mappa_aperta"))][dove]
	var tu: Giocatore = arena.call("giocatore")
	tu.global_position = v[0]
	tu.velocity = Vector3.ZERO
	tu.punta(v[1], v[2])
	tu.reset_physics_interpolation()
	var bots: Array = arena.call("avversari")
	var giro := Basis(Vector3.UP, deg_to_rad(v[1]))
	for i in bots.size():
		# Dove si gioca in dieci gli altri quattro stanno lontano: si pesa quello che si vede con cinque davanti, come nelle altre mappe. `tutti`: tutti davanti.
		var fila := i if i < 5 or tutti_davanti else 0
		(bots[i] as Node3D).global_position = v[0] + giro * Vector3([-1.6, 1.4, -3.2, 3.0, 0.4, -2.2, 2.3, -0.6, 1.0, -1.4, 3.4][fila], 0.0, [-5.0, -7.0, -8.5, -10.0, -12.0, -6.4, -5.6, -9.4, -11.0, -10.4, -8.0][fila]) if fila == i else Vector3(0, -80, 0)
		(bots[i] as Node3D).rotation.y = deg_to_rad(v[1]) + PI


## «dieci», nella prova in dodici: i due in più come se non ci fossero, per pesare dieci e dodici nella stessa pagina e nella stessa posa (tappa 26).
func _i_due_in_piu(ci_sono: bool) -> void:
	for bot: Node3D in (arena.call("avversari") as Array).slice(9):
		if not ci_sono: # spegnerli non basta: `VistaCorpi` li riaccende a ogni fotogramma. Tornano col posto (`_vai`)
			bot.global_position = Vector3(0, -80, 0)
		bot.process_mode = Node.PROCESS_MODE_INHERIT if ci_sono else Node.PROCESS_MODE_DISABLED


func _guarda(da_dove: String) -> void:
	Preferenze.prova("visuale", da_dove)
	(arena.call("giocatore") as Giocatore).visuale_subito()


## «senza_vista»: il PAESE senza la sua tabella di quello che si vede, per confrontarlo alla pari con una mappa che non ce l'ha (tappa 24).
func _tabella_della_vista(accesa: bool) -> void:
	for v in Vista.di(arena):
		v.set_process(accesa)
		if not accesa:
			v.mostra(v.tutti())


func _spegni(voce: String) -> void:
	if voce == "senza_vista":
		_tabella_della_vista(false)
		return
	if voce.begins_with("v:"):
		_vai(voce.trim_prefix("v:"))
		return
	if voce == "tutti":
		tutti_davanti = true
		_vai(dove_sta) # chi guida dice prima il posto: senza rimetterli, davanti ne restavano cinque (visto il 30/12/2026)
		return
	if voce == "dieci":
		_i_due_in_piu(false)
		return
	if voce == "occhi": # la prima persona, dallo stesso posto e con la stessa mira (tappa 25)
		_guarda("occhi")
		return
	if voce.begins_with("d:"):
		(arena.get_node("alto livello") as AltoLivello).togli(voce, true)
		return
	if voce.begins_with("n:"): # via tutti i nodi di una classe che adesso si vedono: particelle, scritte, quadretti (tappa 24)
		_salvati[voce] = arena.find_children("*", voce.trim_prefix("n:"), true, false).filter(func(n: Node) -> bool: return (n as Node3D).visible)
		for n: Node3D in _salvati[voce]:
			n.visible = false
		return
	var vp := get_viewport()
	var alto := arena.get_node_or_null("alto livello") as AltoLivello
	match voce:
		"intero", "erba", "pietra", "visibili", "disegno", "rilievo", "fronde", "viva", "coperti", "rozzi":
			if alto != null:
				alto.togli(voce, true)
		"snello":
			_snello(true)
		"fermi":
			get_tree().paused = true
		"gelo": # fermo anche il vento negli shader: per confrontare due immagini
			get_tree().paused = true
			Engine.time_scale = 0.0
		"bagliore":
			_ambiente().glow_enabled = false
		"cielo":
			_ambiente().background_mode = Environment.BG_COLOR
		"antialias":
			_salvati["msaa"] = vp.msaa_3d
			vp.msaa_3d = Viewport.MSAA_DISABLED
		"animazioni":
			for corpo in _corpi():
				(corpo.get("_albero") as AnimationTree).active = false
				(corpo.get("_torsione") as SkeletonModifier3D).active = false
		"pieno":
			Corpo.ritmo_pieno = true
		"corpi":
			for bot in arena.call("avversari"):
				(bot as Node3D).visible = false
			(arena.call("giocatore") as Giocatore).corpo().visible = false
		"contorni":
			for bot in arena.call("avversari"):
				# Il contorno si riaccende a ogni fotogramma: per spegnerlo si ferma chi
				# lo riaccende.
				(bot as Node).set_process(false)
				((bot as Node).get("_corpo") as Corpo).accendi_contorni(false)
		"pubblico":
			var pubblico := arena.get_node_or_null("tribune") as Node3D
			if pubblico != null:
				pubblico.visible = false
		"pixel":
			for nodo in arena.find_children("*", "MeshInstance3D", true, false):
				var pezzo := nodo as MeshInstance3D
				var materiale := pezzo.material_override as BaseMaterial3D
				if materiale == null or materiale.shading_mode != BaseMaterial3D.SHADING_MODE_PER_VERTEX:
					continue
				_salvati[pezzo] = materiale
				pezzo.material_override = _per_pixel(materiale)
		"interfaccia":
			(arena.get("_comandi") as CanvasLayer).visible = false
		"risoluzione":
			_salvati["modo"] = vp.scaling_3d_mode
			_salvati["scala"] = vp.scaling_3d_scale
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = Resa.SCALA_MINIMA
		"vuota":
			var camera := vp.get_camera_3d()
			_salvati["maschera"] = camera.cull_mask
			camera.cull_mask = 0


func _riaccendi(voce: String) -> void:
	if voce == "senza_vista":
		_tabella_della_vista(true)
		return
	if voce == "tutti":
		tutti_davanti = false
		return
	if voce == "dieci":
		_i_due_in_piu(true)
		return
	if voce == "occhi":
		_guarda("dietro")
		return
	if voce.begins_with("d:"):
		(arena.get_node("alto livello") as AltoLivello).togli(voce, false)
		return
	if voce.begins_with("n:"):
		for n: Node3D in _salvati[voce]:
			if is_instance_valid(n):
				n.visible = true
		return
	var vp := get_viewport()
	var alto := arena.get_node_or_null("alto livello") as AltoLivello
	match voce:
		"intero", "erba", "pietra", "visibili", "disegno", "rilievo", "fronde", "viva", "coperti", "rozzi":
			if alto != null:
				alto.togli(voce, false)
		"snello":
			_snello(false)
		"fermi":
			get_tree().paused = false
		"gelo":
			get_tree().paused = false
			Engine.time_scale = 1.0
		"bagliore":
			_ambiente().glow_enabled = true
		"cielo":
			_ambiente().background_mode = Environment.BG_SKY
		"antialias":
			vp.msaa_3d = _salvati["msaa"]
		"animazioni":
			for corpo in _corpi():
				(corpo.get("_albero") as AnimationTree).active = true
				(corpo.get("_torsione") as SkeletonModifier3D).active = true
		"pieno":
			Corpo.ritmo_pieno = false
		"corpi":
			for bot in arena.call("avversari"):
				(bot as Node3D).visible = true
			(arena.call("giocatore") as Giocatore).corpo().visible = true
		"contorni":
			for bot in arena.call("avversari"):
				(bot as Node).set_process(true)
		"pubblico":
			var pubblico := arena.get_node_or_null("tribune") as Node3D
			if pubblico != null:
				pubblico.visible = true
		"pixel":
			for pezzo in _salvati:
				if pezzo is MeshInstance3D:
					(pezzo as MeshInstance3D).material_override = _salvati[pezzo]
		"interfaccia":
			(arena.get("_comandi") as CanvasLayer).visible = true
		"risoluzione":
			vp.scaling_3d_mode = _salvati["modo"]
			vp.scaling_3d_scale = _salvati["scala"]
		"vuota":
			vp.get_camera_3d().cull_mask = _salvati["maschera"]
	# Guidato, le voci accese insieme sono più d'una: ognuna ha ancora bisogno del suo.
	if not voci.has(GUIDATO):
		_salvati.clear()


## Gli sprechi di ogni fotogramma, tolti o rimessi (`web/pagina.html`).
func _snello(si: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window.__pw_snello) window.__pw_snello.acceso = %s" % str(si))


## I sei corpi: il tuo e quelli degli avversari.
func _corpi() -> Array[Corpo]:
	var tutti: Array[Corpo] = [(arena.call("giocatore") as Giocatore).corpo()]
	for bot in arena.call("avversari"):
		var corpo := (bot as Node).get("_corpo") as Corpo
		if corpo != null:
			tutti.append(corpo)
	return tutti


func _ambiente() -> Environment:
	for figlio in arena.get_children():
		if figlio is WorldEnvironment:
			return (figlio as WorldEnvironment).environment
	return Environment.new()


## Lo stesso materiale, con la luce calcolata su ogni pixel.
func _per_pixel(vero: BaseMaterial3D) -> BaseMaterial3D:
	if not _pixel.has(vero):
		var copia := vero.duplicate() as BaseMaterial3D
		copia.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		_pixel[vero] = copia
	return _pixel[vero]


## I fotogrammi al secondo come li vede chi gioca, le chiamate di disegno e, dove il
## motore lo sa (sul PC, non nel browser), il tempo della scheda.
func _conta() -> Array:
	var vp := get_viewport().get_viewport_rid()
	var chiamate := 0
	var triangoli := 0
	var gpu := 0.0
	var inizio := Time.get_ticks_usec()
	for i in CONTA:
		await get_tree().process_frame
		chiamate += RenderingServer.viewport_get_render_info(vp,
				RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		triangoli += RenderingServer.viewport_get_render_info(vp,
				RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var secondi := float(Time.get_ticks_usec() - inizio) / 1000000.0
	return [float(CONTA) / secondi, float(chiamate) / CONTA, gpu / CONTA, triangoli / CONTA]


## Il costo vero di ogni fotogramma, aspettando la scheda, e quanto di quel costo
## è lavoro del gioco. Solo nel browser. Torna `[lavori, costi]`.
func _pesa() -> Array:
	var lavori := PackedFloat64Array()
	var costi := PackedFloat64Array()
	if not OS.has_feature("web"):
		return [lavori, costi]
	JavaScriptBridge.eval("window.__pw_banco.costi = []; window.__pw_banco.sincro = true;")
	_pesando = true
	await _fotogrammi(PESA)
	_pesando = false
	JavaScriptBridge.eval("window.__pw_banco.sincro = false;")
	var letti: Variant = JavaScriptBridge.eval("window.__pw_banco.leggi()", true)
	if letti is String:
		for coppia in String(letti).split(",", false):
			var due := coppia.split(":")
			lavori.append(float(due[0]))
			costi.append(float(due[1]))
	# I primi due stanno a cavallo dell'accensione: il primo fotogramma non aveva
	# aspettato la scheda prima di cominciare.
	return [lavori.slice(2), costi.slice(2)]


func _manda(n: int, voce: String, conto: Array, lavori: PackedFloat64Array,
		costi: PackedFloat64Array, ultima := false, altro := "") -> void:
	var ordinati := costi.duplicate()
	ordinati.sort()
	var massimo := ordinati[ordinati.size() - 1] if not ordinati.is_empty() else -1.0
	var vp := get_viewport()
	var testo := ("scena=banco&voce=%s&n=%d&fps=%.1f&costo=%.1f&lavoro=%.1f&costo_max=%.1f"
			+ "&pesati=%d&chiamate=%d&gpu=%.1f&scala=%.2f&msaa=%d") % [
		voce, n, float(conto[0]), _mediano(costi), _mediano(lavori), massimo, ordinati.size(),
		int(round(float(conto[1]))), float(conto[2]), vp.scaling_3d_scale, vp.msaa_3d]
	testo += "&triangoli=%d&mappa=%s" % [int(conto[3]), String(arena.call("mappa_aperta"))] + altro
	if ultima:
		testo += "&ultima=1"
	if sonda != null:
		sonda.manda(testo)
	else:
		print("banco: ", testo)


static func _mediano(valori: PackedFloat64Array) -> float:
	if valori.is_empty():
		return -1.0
	var ordinati := valori.duplicate()
	ordinati.sort()
	return ordinati[ordinati.size() / 2]


func _fotogrammi(quanti: int) -> void:
	for i in quanti:
		await get_tree().process_frame


func _cartello() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 50
	add_child(strato)
	_scritta = Label.new()
	_scritta.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_scritta.offset_top = 64.0
	_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scritta.add_theme_font_size_override("font_size", 20)
	_scritta.add_theme_color_override("font_color", Color.WHITE)
	_scritta.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_scritta.add_theme_constant_override("outline_size", 8)
	strato.add_child(_scritta)


func _scrivi(testo: String) -> void:
	if _scritta != null:
		_scritta.text = testo
