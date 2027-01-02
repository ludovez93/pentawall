class_name Ingresso
extends Control

## **La porta del gioco**: la Home e le schermate che si aprono da lei, e la partita che intanto si prepara dietro.
##
## Fino al 17/09/2026 il gioco si apriva nel poligono, che è un banco di prova; poi su una schermata col nome e GIOCA;
## dal 03/10/2026 col personaggio in piedi su un palco. **Dal 26/12/2026 (tappa 20, passo C2) è «La visiera»**: le
## schermate stanno in `scripts/visiera/` e disegnano soltanto; che cosa succede quando le si tocca sta qui.
##
## I banchi di prova stanno dietro cinque tocchi sulla versione, dentro Impostazioni, Informazioni
## (`VisieraImpostazioni`).

## La vetrina dove l'arena si prepara: una finestra invisibile, piccola, col suo
## mondo. Ci si disegna l'arena un pezzo alla volta solo per compilarne gli shader.
const MISURA_VETRINA := Vector2i(128, 72)
## Cambiando mappa, la preparazione comincia quando il riflesso ha finito di cambiare: i suoi primi fotogrammi sono
## pesanti, e lo farebbero saltare.
const DOPO_IL_CAMBIO := CascoVisiera.CAMBIO + 0.05

var _home: VisieraHome
var _scelta: VisieraMappa
var _impostazioni: VisieraImpostazioni
var _caricamento: VisieraCaricamento
var _benvenuto: VisieraBenvenuto
## I quattro menù, per nome: nascono la prima volta che si aprono.
var _menu := {}
var _persona: VisieraPersona
var _vetrina: SubViewport
var _arena_pronta: Node = null
var _gioca_chiesto := false
var _quota := 0.0
## La mappa toccata nell'elenco: se sta in un file a parte (`Pacchetto`) comincia ad arrivare appena la si sceglie.
var _chiesta := ""
## Dove comincia sulla barra la preparazione dell'arena: più avanti dell'inizio se prima c'è stato da scaricare.
var _inizio := 0.0
## Quale preparazione è in corso: cambiando mappa se ne comincia un'altra, e quella di prima, al suo
## passo seguente, vede che il numero è cambiato e si ferma.
var _giro := 0
## Se quella preparata è un'arena a squadre, e con che personaggio si gioca.
var _in_divisa := 0
var _con_chi := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Chi torna qui dal podio non deve ritrovarsi in partita al tocco seguente.
	Arena.modo_partita = false
	_leggi_l_indirizzo()
	_home = VisieraHome.new()
	add_child(_home)
	_home.gioca.connect(_comincia)
	_home.mappa.connect(_scegli_la_mappa)
	_home.impostazioni.connect(_apri_le_impostazioni)
	_home.modo_scelto.connect(_cambia_modalita)
	_home.menu.connect(_apri_il_menu)
	Arena.mappa = Mappe.per(Modalita.scelta())
	_home.mostra(Arena.mappa)
	if Preferenze.visto("benvenuto") or Arena.banco_scheda:
		_home.apri()
	else:
		_dai_il_benvenuto()
	_gioca_chiesto = Arena.banco_scheda
	_disegna_subito()
	# Prima la Home, intera, sullo schermo; poi i suoni e la partita, che costano.
	await _un_fotogramma()
	_dillo_alla_pagina()
	add_child(Suoni.new())
	Suoni.musica("musica_ingresso")
	_prepara_l_arena()
	# Se lo schermo cambia misura (la barra del browser che va via) le lettere si preparano a quella con cui si gioca.
	get_viewport().size_changed.connect(_prepara_le_lettere)


## Nella pagina il fotogramma si compone subito nello schermo vero, senza due copie intere (`web/pagina.html`, «Godot disegna subito nello schermo»).
## Così esce capovolto: lo raddrizza il foglio di stile.
func _disegna_subito() -> void:
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.__pw_schermo", true)):
		RenderingServer.viewport_set_render_direct_to_screen(get_viewport().get_viewport_rid(), true)
		JavaScriptBridge.eval("document.getElementById('canvas').style.transform = 'scaleY(-1)'")


## Con GIOCA già toccato si finiscono sotto al conto alla rovescia (`Comandi`).
func _prepara_le_lettere() -> void:
	if not _gioca_chiesto:
		LettereVisiera.prepara(self)


## Quello che si chiede scrivendo l'indirizzo della pagina: serve a chi misura dal browser.
func _leggi_l_indirizzo() -> void:
	# Il banco della scheda video (`BancoScheda`): con `?scheda` nell'indirizzo si
	# entra da soli, appena l'arena è pronta, e si misura.
	Arena.banco_scheda = false
	Arena.voci_banco = []
	if not OS.has_feature("web"):
		return
	var cerca: Variant = JavaScriptBridge.eval("String(window.location.search || '')", true)
	Arena.banco_scheda = cerca is String and (cerca as String).contains("scheda")
	for voce in _dall_indirizzo("scheda").split(",", false):
		if BancoScheda.VOCI.has(voce) or voce in [BancoScheda.CADUTE, BancoScheda.GUIDATO]:
			Arena.voci_banco.append(voce)
	# La scala della scena (`?scala=0.8`, tappa 14): la prova della risoluzione sul telefono. Senza, non cambia niente.
	var scala := _dall_indirizzo("scala")
	Resa.scala_chiesta = float(scala) if scala.is_valid_float() else 0.0
	# La modalità (`?modo=gara`) e la mappa (`?mappa=paese`).
	var modo := _dall_indirizzo("modo").to_lower()
	if Modalita.CHIAVI.has(modo):
		Modalita.scegli(Modalita.CHIAVI.find(modo))
	var quale := _dall_indirizzo("mappa")
	if Mappe.pronte().has(quale):
		Mappe.scegli(quale)


## Nel browser, sopra al gioco che si accende c'è la schermata di caricamento della pagina (`web/pagina.html`): se ne va
## quando la Home è sullo schermo, e la volta dopo si apre con la stessa mappa nella visiera.
func _dillo_alla_pagina() -> void:
	if not OS.has_feature("web"):
		return
	await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.pwPronto && window.pwPronto();")
	_ricorda_la_mappa()


func _ricorda_la_mappa() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('pw_mappa', '%s'); } catch (e) {}" % Arena.mappa)


func _dall_indirizzo(voce: String) -> String:
	var letta: Variant = JavaScriptBridge.eval(
			"String(new URLSearchParams(window.location.search).get('%s') || '')" % voce, true)
	return letta if letta is String else ""


# ------------------------------------------------------------------ le schermate

func home() -> VisieraHome:
	return _home


func _cambia_modalita(quale: int) -> void:
	if quale == Modalita.scelta():
		return
	Modalita.scegli(quale)
	# Una mappa può non valere per tutte le modalità: cambiando modalità può cambiare lei. Prima lei e poi le lettere, che sono anche quelle dei nomi di chi ci gioca.
	_apri_la_mappa()
	_prepara_le_lettere()


## Che arena vuole la mappa: 0 quella di tutti, 1 in dodici per lo Scontro (`?dodici=1`), 2 a squadre. Le ultime due hanno le stesse divise e altre partenze.
func _che_divisa(quale: String) -> int:
	return 2 if Mappe.a_squadre(quale) else int(Mappe.in_divisa(quale))


## **La mappa su cui si va adesso**: quella scelta, o quella di serie se nella modalità non ci si gioca. La Home
## resta dov'è e cambia il riflesso; l'arena si riprepara solo se è un'altra. Un tocco su GIOCA dato prima non si perde.
func _apri_la_mappa() -> void:
	var quale := Mappe.per(Modalita.scelta())
	_home.mostra(quale)
	# Lo stesso castello a squadre è un'altra arena: altre divise, altri in campo, altre partenze.
	if quale == Arena.mappa and _giro > 0 and _in_divisa == _che_divisa(quale):
		if _con_chi == Corpo.scelto(quale):
			return
		if _arena_pronta != null:
			_cambia_chi_gioca()
			return
	Arena.mappa = quale
	_ricorda_la_mappa()
	_prepara_l_arena(DOPO_IL_CAMBIO)


## Con un altro personaggio un'arena già pronta resta quella: cambiano chi gioca, e le lettere e il casco di chi entra al suo posto.
func _cambia_chi_gioca() -> void:
	_con_chi = Corpo.scelto(Arena.mappa)
	Umano.tieni_solo(Arena.corpi_in_campo(Arena.mappa))
	(_arena_pronta as Arena).giocatore().cambia_personaggio()
	_prepara_le_lettere()
	_scalda_le_schermate(_giro)


func _scegli_la_mappa() -> void:
	if _scelta == null:
		_scelta = VisieraMappa.new()
		add_child(_scelta)
		_scelta.scelta.connect(func(chiave: String) -> void:
			_chiesta = chiave
			Mappe.scegli(chiave))
		_scelta.chiusa.connect(_chiudi_la_mappa)
	_scelta.prepara(Arena.mappa, Modalita.scelta())
	_home.vai_a(_scelta)


## Indietro conferma: la partita si riprepara adesso, non a ogni mappa guardata.
func _chiudi_la_mappa() -> void:
	_home.chiudi()
	_home.mostra(Mappe.per(Modalita.scelta()))
	_scelta.vai_a(_home, true)
	_apri_la_mappa()


func _apri_le_impostazioni() -> void:
	if _impostazioni == null:
		_impostazioni = VisieraImpostazioni.new()
		add_child(_impostazioni)
		_impostazioni.chiusa.connect(func() -> void: _impostazioni.vai_a(_home, true))
		_impostazioni.attrezzo.connect(func(scena: String) -> void: get_tree().change_scene_to_file(scena))
		_impostazioni.ricominciato.connect(_ricomincia)
	_impostazioni.prepara(Arena.mappa)
	_home.vai_a(_impostazioni)


## I quattro menù della Home: ognuno torna qui con la freccia.
func _apri_il_menu(quale: String) -> void:
	if not _menu.has(quale):
		var nuovo: SchermataVisiera
		match quale:
			"Sfide":
				nuovo = VisieraSfide.new()
			"Personaggi":
				nuovo = VisieraPersonaggi.new()
				(nuovo as VisieraPersonaggi).aperto.connect(_mostra_la_persona.bind(nuovo))
			"Classifica":
				nuovo = VisieraClassifica.new()
			_:
				nuovo = VisieraNovita.new()
				(nuovo as VisieraNovita).vai.connect(func(mappa: String) -> void: _vai_alla_novita(nuovo, mappa))
		add_child(nuovo)
		nuovo.connect("chiusa", func() -> void:
			nuovo.vai_a(_home, true)
			# Come per la mappa: con un altro personaggio si cambia chi gioca uscendo, non a ognuno che si guarda.
			if quale == "Personaggi":
				_apri_la_mappa())
		_menu[quale] = nuovo
	_menu[quale].call("prepara", Arena.mappa)
	_home.vai_a(_menu[quale])


## Un personaggio a figura intera. Sceglierlo lo salva e basta: chi gioca cambia tornando alla Home.
func _mostra_la_persona(chi: String, nome: String, riga: String, da: VisieraPersonaggi) -> void:
	if _persona == null:
		_persona = VisieraPersona.new()
		add_child(_persona)
		_persona.scelto.connect(Preferenze.scegli_personaggio)
		_persona.chiusa.connect(func() -> void:
			da.ridisegna()
			_persona.vai_a(da, true))
	_persona.prepara(Arena.mappa, chi, nome, riga)
	da.vai_a(_persona)


func persona() -> VisieraPersona:
	return _persona


## Dalle novità a una mappa che si gioca già: si torna alla Home con quella scelta, in una modalità dove vale.
func _vai_alla_novita(da: SchermataVisiera, mappa: String) -> void:
	if not Mappe.pronte().has(mappa):
		return
	if not Mappe.ci_si_gioca(mappa, Modalita.scelta()):
		Modalita.scegli(int(Mappe.dati(mappa)["modi"][0]))
	_chiesta = mappa
	Mappe.scegli(mappa)
	_home.chiudi()
	_apri_la_mappa()
	da.vai_a(_home, true)


func menu(quale: String) -> SchermataVisiera:
	return _menu.get(quale)


# ------------------------------------------------------------------ la prima volta

func _dai_il_benvenuto() -> void:
	if _benvenuto == null:
		_benvenuto = VisieraBenvenuto.new()
		add_child(_benvenuto)
		_benvenuto.gioca.connect(func() -> void:
			Preferenze.segna_visto("benvenuto")
			_comincia())
		_benvenuto.menu.connect(func() -> void:
			Preferenze.segna_visto("benvenuto")
			_benvenuto.vai_a(_home))
	_benvenuto.della_mappa(Arena.mappa)
	_benvenuto.apri()


func benvenuto() -> VisieraBenvenuto:
	return _benvenuto


## «Ricomincia da capo»: si riparte dal benvenuto, come chi apre il gioco la prima volta.
func _ricomincia() -> void:
	_impostazioni.conferma().chiudi()
	_dai_il_benvenuto()
	_apri_la_mappa()


func _comincia() -> void:
	if _arena_pronta != null:
		_entra()
		return
	# L'arena si sta ancora preparando: si vede a che punto è, e si entra appena è pronta.
	_gioca_chiesto = true
	VestitoStampi.in_fretta = true
	if Mappe.pronta(Arena.mappa):
		LettereVisiera.sospendi()
	elif Pacchetto.c_e(Arena.mappa) and Pacchetto.stato(Arena.mappa)[0] == Pacchetto.FERMO:
		Pacchetto.prendi(Arena.mappa)
	if _caricamento == null:
		_caricamento = VisieraCaricamento.new()
		add_child(_caricamento)
		_caricamento.riprova.connect(func() -> void: Pacchetto.prendi(Arena.mappa))
		_caricamento.indietro.connect(_torna_alla_home)
	_caricamento.racconta(Arena.mappa, _quota)
	(_benvenuto if _benvenuto != null and _benvenuto.visible else _home).vai_a(_caricamento)


## Mentre si scarica una mappa si può tornare indietro: continua ad arrivare, e la Home dice a che punto è.
func _torna_alla_home() -> void:
	_gioca_chiesto = false
	VestitoStampi.in_fretta = false
	_caricamento.vai_a(_home, true)


## **Si entra nell'arena già pronta**: è già dietro la Home (`_portala_dietro`), la
## si accende e la si fa entrare in campo. Niente da costruire e niente da compilare:
## dal telefono, il 03/10/2026, questo era un fotogramma da 15,5 secondi.
func _entra() -> void:
	var arena := _arena_pronta
	_arena_pronta = null
	VestitoStampi.in_fretta = false
	Visiera.tieni_solo(Arena.mappa)
	Arena.modo_partita = true
	_dietro = null
	get_tree().root.disable_3d = false
	get_tree().current_scene = arena
	arena.process_mode = Node.PROCESS_MODE_INHERIT
	arena.call("entra_in_campo")
	queue_free()


## Una mappa a stampi sta metà dell'attesa a mettersi in piedi: la barra lo segue, isolato per isolato.
const META_STRADA := 0.5
var _costruita := 0.15


func _segui_la_costruzione(arena: Node, giro: int) -> void:
	var finita := [false]
	arena.connect("preparata", func() -> void: finita[0] = true, CONNECT_ONE_SHOT)
	while giro == _giro and not finita[0]:
		_avanti(META_STRADA * VestitoStampi.fatta)
		await _un_fotogramma()


func _avanti(quota: float) -> void:
	_quota = lerpf(_inizio, 1.0, quota)
	if _caricamento != null and _caricamento.visible:
		_caricamento.avanti(_quota)


## Quanto dura all'incirca preparare l'arena dopo lo scaricamento, in secondi: serve solo a dividere la barra.
const PREPARARLA := 6.0


## **Una mappa a parte prima si va a prendere** (`Pacchetto`). Da sola non parte: aspetta che la si tocchi nell'elenco, o GIOCA;
## se è già sul telefono si apre e basta. La barra è una per tutto: lo scaricamento ne prende quanto dura, misurato mentre va.
## Dice se la mappa c'è; se intanto se n'è scelta un'altra, quello che stava arrivando si butta.
func _porta_la_mappa(giro: int) -> bool:
	var mappa := Arena.mappa
	if Mappe.pronta(mappa):
		return true
	# Mentre arriva non c'è altro da fare: le lettere della partita si preparano adesso.
	LettereVisiera.prepara(self)
	var secondi := 0.0
	while giro == _giro:
		var s := Pacchetto.stato(mappa)
		match s[0]:
			Pacchetto.QUI:
				Pacchetto.prendi(mappa)
			Pacchetto.MANCA:
				if _gioca_chiesto or _chiesta == mappa:
					Pacchetto.prendi(mappa)
			Pacchetto.ARRIVA:
				secondi += get_process_delta_time()
				if s[1] > 0.0:
					_quota = maxf(_quota, secondi / (secondi * s[2] / s[1] + PREPARARLA))
			Pacchetto.PRONTO:
				if Pacchetto.monta(mappa):
					break
				s = [Pacchetto.FERMO, 0.0, 0.0, "rovinato"]
		_home.nota(Pacchetto.parola(mappa))
		if _caricamento != null and _caricamento.visible:
			_caricamento.scarica(s, String(Mappe.dati(mappa)["nome"]).to_lower())
			_caricamento.avanti(_quota)
		await _un_fotogramma()
	if giro != _giro:
		Pacchetto.lascia(mappa)
		return false
	_inizio = _quota
	_home.nota("")
	if _caricamento != null:
		_caricamento.scarica([], "")
	if _gioca_chiesto:
		LettereVisiera.sospendi()
	return true


# ------------------------------------------------------------------ la vetrina

## **L'arena si prepara dietro l'ingresso** (tappa 9, 03/10/2026).
##
## Dal telefono, premuto GIOCA, un fotogramma durava 15,5 secondi: l'arena nasceva
## tutta in quel momento, e il browser ci compilava dentro i suoi shader — 99
## programmi nel browser del PC, cinque per ogni materiale diverso. Adesso nasce qui,
## in una vetrina invisibile, mentre si guarda la Home: un passo di costruzione per
## fotogramma, poi un gruppo di materiali per fotogramma. Premuto GIOCA, l'arena pronta passa sullo
## schermo; se non lo è ancora, si vede a che punto è (`VisieraCaricamento`).
##
## Cambiando mappa si ricomincia da qui, con la Home che resta aperta: l'arena di prima si butta.
## `dopo`: quanti secondi si lasciano alla Home per finire di muoversi.
func _prepara_l_arena(dopo := 0.0) -> void:
	_giro += 1
	var giro := _giro
	_in_divisa = _che_divisa(Arena.mappa)
	_con_chi = Corpo.scelto(Arena.mappa)
	_arena_pronta = null
	_inizio = 0.0
	_avanti(0.0)
	_butta_la_vetrina()
	var da := Time.get_ticks_msec()
	await _un_fotogramma()
	while giro == _giro and Time.get_ticks_msec() - da < dopo * 1000.0:
		await _un_fotogramma()
	if giro != _giro or not await _porta_la_mappa(giro):
		return
	Umano.tieni_solo(Arena.corpi_in_campo(Arena.mappa))
	_vetrina = SubViewport.new()
	_vetrina.size = MISURA_VETRINA
	_vetrina.own_world_3d = true
	# Coi campioni della partita. Senza, nell'arena 13 shader su 13 si preparavano di nuovo tutti nel primo fotogramma dopo GIOCA: sul suo
	# iPhone, a gioco appena installato, cinque fermi e due secondi persi (28/12/2026).
	_vetrina.msaa_3d = Arena.campioni(Arena.mappa) as Viewport.MSAA
	_vetrina.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vetrina)
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	# Ferma finché non entra in campo: nessuno corre, nessun orologio gira.
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	Arena.in_preparazione = true
	VestitoStampi.fatta = 0.0
	_vetrina.add_child(arena)
	Arena.in_preparazione = false
	_segui_la_costruzione(arena, giro)
	await arena.preparata
	_costruita = maxf(0.15, META_STRADA * VestitoStampi.fatta)
	_avanti(_costruita)
	_prepara_le_lettere()
	await _scalda_l_arena(arena, giro)
	if giro != _giro:
		return
	# Pronta: la vetrina smette di disegnare, e l'arena va nel suo mondo ad aspettare GIOCA.
	_vetrina.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _portala_dietro(arena)
	if giro != _giro:
		return
	_arena_pronta = arena
	Pacchetto.segna("pronta")
	_avanti(1.0)
	if _gioca_chiesto:
		_entra()


## L'arena scaldata passa dalla vetrina allo schermo, ferma e senza disegnarsi, e il suo mondo si mette in piedi adesso
## (`Arena.metti_in_piedi`): a GIOCA non resta da spostare né da costruire niente.
var _dietro: Node = null


func _portala_dietro(arena: Node) -> void:
	_vetrina.remove_child(arena)
	get_tree().root.disable_3d = true
	get_tree().root.add_child(arena)
	_dietro = arena
	await arena.call("metti_in_piedi", func() -> bool: return _gioca_chiesto)


## Andando via per un attrezzo l'arena pronta, che non è più figlia della Home, se ne va con lei.
func _exit_tree() -> void:
	if _dietro != null:
		get_tree().root.disable_3d = false
		_dietro.queue_free()
		_dietro = null


## L'arena di prima esce subito dalla scena: se è a metà se ne accorge al suo passo seguente e lì si ferma
## (`Arena._respiro`); dopo si libera.
func _butta_la_vetrina() -> void:
	if _dietro != null:
		var pronta := _dietro
		_dietro = null
		get_tree().root.remove_child(pronta)
		get_tree().root.disable_3d = false
		get_tree().process_frame.connect(pronta.queue_free, CONNECT_ONE_SHOT)
	if _vetrina == null:
		return
	var vecchia := _vetrina
	_vetrina = null
	remove_child(vecchia)
	get_tree().process_frame.connect(vecchia.queue_free, CONNECT_ONE_SHOT)


## Il fotogramma dopo. Se intanto si è usciti dalla Home, questa sta per sparire: ci si ferma su un segnale
## che non arriva più.
func _un_fotogramma() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		await tree_entered


## Un avversario che esiste solo per scaldare quello che gli avversari avranno addosso in partita.
static func _la_comparsa() -> Corpo:
	var comparsa := Corpo.crea("QUARZO")
	comparsa.contorni(Color(0.03, 0.03, 0.06), Color(Avversario.ALONI[0]["colore"]),
			Avversario.SPESSORE_FILO)
	# E la sagoma del RADAR (tappa 11, blocco B), l'unico shader nuovo dei potenziamenti:
	# il velo del FANTASMA è lo shader del contorno, già qui sopra.
	comparsa.radar(true, Potenziamenti.TIPI["radar"]["colore"])
	return comparsa


## **Quello che l'inizio della partita chiede alle schermate** (`Comandi._scalda_le_schermate`): le righe, che hanno un loro programma, e i caschi grandi
## di chi sarà in campo, uno per fotogramma. Sotto al conto alla rovescia erano un fermo da 80 millesimi e cinque da 30. E la figura intera dei Personaggi.
func _scalda_le_schermate(giro: int) -> void:
	var riga := Control.new()
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.draw.connect(func() -> void: riga.draw_line(Vector2.ZERO, Vector2.ONE, Color(Visiera.GOMMA, 0.02), 1.0))
	add_child(riga)
	await _un_fotogramma()
	for chi: String in Arena.nomi_per(Arena.mappa):
		if giro != _giro:
			break
		chi = Corpo.PRESTATI.get(chi, chi)
		if CascoVisiera.GRANDI.has(chi):
			Visiera.immagine(CascoVisiera.GRANDI[chi]["immagine"])
			await _un_fotogramma()
	riga.queue_free()
	if giro == _giro and not _gioca_chiesto:
		await VisieraPersona.scalda(self)


## **Il riscaldamento**: ogni pezzo dell'arena si disegna una volta nella vetrina,
## un gruppo di materiali per fotogramma. Il browser compila uno shader quando lo
## disegna la prima volta, e in partita quel momento era tutto insieme; qui è a
## pezzi, mentre la Home resta viva. Dentro ci vanno anche le cose che in
## partita nascono dopo: un avversario col suo contorno e la targhetta, il dardo, le
## scintille. Tutto si disegna con la luce e l'ambiente
## dell'arena, così gli shader escono già nella variante che userà la partita.
func _scalda_l_arena(arena: Node, giro: int) -> void:
	await _scalda_le_schermate(giro)
	if giro != _giro:
		return
	var occhio := Camera3D.new()
	occhio.projection = Camera3D.PROJECTION_ORTHOGONAL
	occhio.size = 110.0  # l'arena intera, 80 × 80 dal 06/10/2026, col suo bordo
	occhio.far = 200.0
	arena.add_child(occhio)
	occhio.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD),
			Vector3(0.0, 80.0, 0.0))
	occhio.current = true

	var comparsa := _la_comparsa()
	arena.add_child(comparsa)
	# Coi nomi di tutti: le loro lettere nascono qui, e non mentre entrano in campo.
	var targhetta := Avversario.targhetta("".join(PackedStringArray(Arena.nomi_per(Arena.mappa))))
	targhetta.position = Vector3(0.0, 2.1, 0.0)
	comparsa.add_child(targhetta)
	var barra := Avversario.barra_della_vita()
	barra.position = targhetta.position
	comparsa.add_child(barra)

	# Tutto spento, poi un gruppo alla volta: un gruppo è uno shader.
	var gruppi := {}
	var visibili := {}
	# Il nome di un potenziamento si vede solo da vicino, e l'occhio del riscaldamento sta a ottanta metri: il suo shader si compilava in partita, la prima
	# volta che ci si passava accanto (quaranta millesimi, in tutte le mappe). Qui si legge da ovunque, e alla fine torna com'era.
	var solo_da_vicino := {}
	for nodo in arena.find_children("*", "GeometryInstance3D", true, false):
		var pezzo := nodo as GeometryInstance3D
		visibili[pezzo] = pezzo.visible
		pezzo.visible = false
		if pezzo is Label3D and pezzo.visibility_range_end > 0.0:
			solo_da_vicino[pezzo] = pezzo.visibility_range_end
			pezzo.visibility_range_end = 0.0
		var chiave := _chiave_del_pezzo(pezzo)
		if not gruppi.has(chiave):
			gruppi[chiave] = []
		(gruppi[chiave] as Array).append(pezzo)
		# Chi sta sotto un genitore spento non si disegnerebbe mai: i genitori si
		# accendono (i pezzi restano spenti finché non tocca a loro).
		var su := pezzo.get_parent()
		while su != null and su != arena:
			if su is Node3D and not (su as Node3D).visible:
				# Si annota com'era solo la prima volta: un pezzo che fa da genitore
				# a un altro è già annotato, e spento da noi un momento fa.
				if not visibili.has(su):
					visibili[su] = false
				(su as Node3D).visible = true
			su = su.get_parent()

	# Il primo fotogramma: dardo e scintille, due volte — davanti
	# all'occhio, lassù lontano da ogni lampada, e davanti alla camera del giocatore,
	# che sta sotto le lampade: in partita volano in tutti e due i posti, e per il
	# motore sono due varianti. Le scintille vivono nella loro simulazione: per
	# questi fotogrammi girano.
	var scintille := Scintille.attivo
	var giocatore := arena.call("giocatore") as Giocatore
	# Uno alla volta, e prima di tutti il cielo e il bagliore da soli: insieme erano dieci shader in un fotogramma, e la
	# Home, che adesso si vede già, restava ferma per tutto quel tempo.
	var fatti := 0
	# Dove la nitidezza può scendere sotto l'uno in partita ogni shader ha due programmi (`Resa.da_scaldare`): il giro si fa due volte.
	var nitidezze := Resa.da_scaldare()
	for nitidezza in nitidezze:
		_vetrina.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		_vetrina.scaling_3d_scale = nitidezza
		await _un_fotogramma()
		if giro != _giro:
			return
		for camera in [occhio, giocatore.camera()]:
			if scintille != null:
				scintille.process_mode = Node.PROCESS_MODE_ALWAYS
				scintille.scalda(camera)
				await _un_fotogramma()
				if giro != _giro:
					return
			Proiettile.scalda(arena, camera)
			await _un_fotogramma()
			if giro != _giro:
				return
		await _un_fotogramma()
		if giro != _giro:
			return

		for chiave in gruppi:
			# Coi pezzi si accendono anche quelli di cui sono figli: il gemello diradato di un vestito cotto sta sotto il suo
			# pezzo, che al suo turno era già spento. Non si disegnava mai, e il suo shader si compilava dopo GIOCA (25/12/2026).
			var accesi: Array[Node3D] = []
			for pezzo: Node in gruppi[chiave]:
				while pezzo != arena:
					if pezzo is Node3D and not (pezzo as Node3D).visible:
						(pezzo as Node3D).visible = true
						accesi.append(pezzo)
					pezzo = pezzo.get_parent()
			await _un_fotogramma()
			if giro != _giro:
				return
			for nodo in accesi:
				nodo.visible = false
			fatti += 1
			_avanti(lerpf(_costruita, 1.0, float(fatti) / float(gruppi.size() * nitidezze.size())))

	for nodo in visibili:
		if is_instance_valid(nodo):
			(nodo as Node3D).visible = visibili[nodo]
	for scritta in solo_da_vicino:
		if is_instance_valid(scritta):
			(scritta as Label3D).visibility_range_end = solo_da_vicino[scritta]
	if scintille != null:
		scintille.process_mode = Node.PROCESS_MODE_INHERIT
	# La scorta tiene in vita gli shader appena compilati, dell'arena e della comparsa. Uscendo dalla partita e
	# rientrando, non si rifanno.
	Scorta.tieni(arena)
	comparsa.queue_free()
	occhio.queue_free()


## La chiave dello shader di un pezzo: quella del suo primo materiale. Le scritte
## hanno un materiale loro, che dipende da come sono girate e ritagliate.
func _chiave_del_pezzo(pezzo: GeometryInstance3D) -> String:
	if pezzo is Label3D:
		var l := pezzo as Label3D
		return "scritta %d %s %s %d" % [l.billboard, l.shaded, l.double_sided, l.alpha_cut]
	if pezzo.material_override != null:
		return Scorta.chiave_di(pezzo.material_override)
	var mesh: Mesh = null
	if pezzo is MeshInstance3D:
		mesh = (pezzo as MeshInstance3D).mesh
		if mesh != null and mesh.get_surface_count() > 0:
			var m := (pezzo as MeshInstance3D).get_active_material(0)
			if m != null:
				return Scorta.chiave_di(m)
	elif pezzo is MultiMeshInstance3D and (pezzo as MultiMeshInstance3D).multimesh != null:
		mesh = (pezzo as MultiMeshInstance3D).multimesh.mesh
	elif pezzo is CPUParticles3D:
		mesh = (pezzo as CPUParticles3D).mesh
	if mesh != null and mesh.get_surface_count() > 0 and mesh.surface_get_material(0) != null:
		return Scorta.chiave_di(mesh.surface_get_material(0)) + " (ripetuto)"
	return pezzo.get_class()
