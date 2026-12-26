class_name Ingresso
extends Control

## La schermata d'ingresso.
##
## Fino al 17/09/2026 il gioco si apriva nel **poligono**, che è un banco di prova;
## dal 17/09 su una schermata scura col nome e GIOCA. **Dal 03/10/2026 (tappa 8,
## blocco I) c'è il tuo personaggio**: in piedi su una pedana al neon, col blaster in
## mano, che respira mentre la camera gli gira attorno piano, con la musica
## d'ingresso. È il primo secondo del gioco, quello che decide se sembra vero. **Dal 25/12/2026 (tappa 18,
## passo 6) sta dentro la mappa in cui si va a giocare** (`Fondale`), e la mappa si legge e si cambia
## accanto a GIOCA (`CartaMappa`, `SceltaMappa`): «Non trovo piazza», ha detto Ludovico davanti a una Home
## uguale per tutte.
##
## I banchi di prova non spariscono — servono a noi — ma stanno **dietro un
## gesto**: cinque tocchi sulla riga della versione, in basso a destra. È la
## stessa riga che dice quale pubblicazione sta servendo la pagina, e che si
## guarda quando un difetto «non si è chiuso» (`LEARNED.md` § 32).
##
## Il pulsante del dardo (19 o 24) se n'è andato da qui: dal 03/10/2026 si parte a
## 24, e la manopola resta nei banchi di prova.

const TOCCHI_PER_APRIRE := 5

## Quanto gira la camera attorno al personaggio: avanti e indietro, non un giro
## intero — il personaggio deve restare di tre quarti, armato verso chi guarda. Poco: il fondo è una
## foto (`Fondale`), e oltre si vedrebbe che le cose alte non hanno un dietro.
const GIRO_CAMERA := 0.10
const PERIODO_CAMERA := 14.0

## La fascia sicura dell'iPhone ai due lati, in punti della tela: 62 dello schermo. Lì sotto stanno
## l'isola nera e gli angoli tondi, e niente che si legga o si tocchi.
const FASCIA := 112.0
## Dove comincia la colonna di sinistra: le lamelle pendono, e in basso sporgono di altri dodici.
const COLONNA := FASCIA + 12.0

## La vetrina dove l'arena si prepara: una finestra invisibile, piccola, col suo
## mondo. Ci si disegna l'arena un pezzo alla volta solo per compilarne gli shader.
const MISURA_VETRINA := Vector2i(128, 72)

var _versione := "locale"
var _riga_versione: Button
var _tocchi := 0
var _banco: HBoxContainer
var _palco: Node3D
var _camera: Camera3D
var _corpo: Corpo
var _tempo := 0.0
var _gioca: Button
var _attesa: Label
var _vetrina: SubViewport
var _arena_pronta: Node = null
var _gioca_chiesto := false
var _quota := 0.0
## Quale preparazione è in corso: cambiando mappa se ne comincia un'altra, e quella di prima, al suo
## passo seguente, vede che il numero è cambiato e si ferma.
var _giro := 0
var _fondale: MeshInstance3D
## Tutto quello che si legge e si tocca sulla Home: si fa da parte quando si apre la scelta della mappa.
var _comandi: Control
## La mappa su cui si va, accanto a GIOCA; e sotto, in GARA e nella PALLA, dove si gioca sulle altre.
var _carta: CartaMappa
var _nota: Label
var _scelta: SceltaMappa
## I pulsanti della riga delle modalità, nello stesso ordine di `Modalita.NOMI`.
var _modalita: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scena()
	_velo()
	_comandi = Control.new()
	_comandi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_comandi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_comandi)
	_titolo()
	_pulsanti()
	_leggi_la_versione()
	# Chi torna qui dal podio non deve ritrovarsi in partita al tocco seguente.
	Arena.modo_partita = false
	# Il banco della scheda video (`BancoScheda`): con `?scheda` nell'indirizzo si
	# entra da soli, appena l'arena è pronta, e si misura.
	Arena.banco_scheda = false
	Arena.voci_banco = []
	if OS.has_feature("web"):
		var cerca: Variant = JavaScriptBridge.eval("String(window.location.search || '')", true)
		Arena.banco_scheda = cerca is String and (cerca as String).contains("scheda")
		var scelte: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('scheda') || '')", true)
		if scelte is String and (scelte as String) != "":
			for voce in (scelte as String).split(",", false):
				if BancoScheda.VOCI.has(voce):
					Arena.voci_banco.append(voce)
		# La scala della scena dall'indirizzo (`?scala=0.8`, tappa 14): la prova della
		# risoluzione sul telefono. Senza, non cambia niente.
		var scala: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('scala') || '')", true)
		Resa.scala_chiesta = 0.0
		if scala is String and (scala as String).is_valid_float():
			Resa.scala_chiesta = float(scala)
		# La modalità dall'indirizzo (`?modo=gara`), per chi misura dal browser.
		var modo: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('modo') || '')", true)
		if modo is String and Modalita.NOMI.has((modo as String).to_upper()):
			Modalita.scegli(Modalita.NOMI.find((modo as String).to_upper()))
			_scrivi_le_modalita()
		# E la mappa (`?mappa=piana`), per lo stesso motivo.
		var quale: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('mappa') || '')", true)
		if quale is String and Mappe.pronte().has(quale as String):
			Mappe.scegli(quale as String)
	_gioca_chiesto = Arena.banco_scheda
	add_child(Suoni.new())
	Suoni.musica("musica_ingresso")
	_apri_la_mappa()


func _process(delta: float) -> void:
	_tempo += delta
	if _camera != null:
		var giro := Basis(Vector3.UP, sin(_tempo * TAU / PERIODO_CAMERA) * GIRO_CAMERA)
		_camera.look_at_from_position(giro * Fondale.OCCHIO, giro * Fondale.GUARDA)
	if _corpo != null:
		_corpo.aggiorna(Vector3.ZERO, true, 0.0, delta)


# ------------------------------------------------------------------ il palco

## Il palco: il personaggio in piedi sulla pedana, **dentro la mappa scelta** (`Fondale`). Sta dietro
## all'interfaccia, nella stessa finestra: è un mondo 3D come l'arena, solo più piccolo, con lo stesso
## sole (`Giocattolo.illumina`). Il cielo che si vede sta già nella foto.
func _scena() -> void:
	_palco = Node3D.new()
	_palco.name = "palco"
	add_child(_palco)

	var mondo := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.9
	ambiente.glow_hdr_threshold = 1.0
	mondo.environment = ambiente
	_palco.add_child(mondo)
	_palco.add_child(DirectionalLight3D.new())
	Giocattolo.illumina(_palco, ambiente)
	# Il cielo non si disegna, ma resta nell'ambiente: senza, i materiali della Home vorrebbero due
	# varianti di shader che l'arena non ha.
	ambiente.background_mode = Environment.BG_COLOR

	_fondale = Fondale.crea()
	_palco.add_child(_fondale)
	Giocattolo._posa(_palco, Fondale.pedana(), Giocattolo._materiale_dei_moduli(), "pedana")
	# L'ombra della pedana sul pavimento della foto, e quella dei piedi sulla pedana.
	var terra := Node3D.new()
	terra.scale = Vector3(2.7, 1.0, 2.7)
	_palco.add_child(terra)
	Aspetto.ombra(terra)

	_corpo = Corpo.crea("TU")
	_palco.add_child(_corpo)
	Aspetto.ombra(_corpo)
	# Girato di tre quarti verso chi guarda: il blaster punta fuori dallo schermo.
	_corpo.position.y = Fondale.ALTA_PEDANA
	_corpo.rotation.y = PI - 0.30

	_camera = Camera3D.new()
	_camera.fov = Fondale.CAMPO
	_camera.current = true
	_palco.add_child(_camera)
	_camera.look_at_from_position(Fondale.OCCHIO, Fondale.GUARDA)


## Un velo navy a sinistra, dove stanno il nome e GIOCA: il personaggio resta a
## destra, pulito, e le scritte si leggono anche sopra la foto.
func _velo() -> void:
	var velo := GradientTexture2D.new()
	velo.width = 256
	velo.height = 4
	velo.fill_from = Vector2(0.0, 0.5)
	velo.fill_to = Vector2(1.0, 0.5)
	var sfumatura := Gradient.new()
	sfumatura.set_color(0, Color(Comandi.NAVY, 0.80))
	sfumatura.set_color(1, Color(Comandi.NAVY, 0.0))
	sfumatura.add_point(0.45, Color(Comandi.NAVY, 0.55))
	velo.gradient = sfumatura
	var quadro := TextureRect.new()
	quadro.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	quadro.offset_right = 900
	quadro.texture = velo
	quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quadro.stretch_mode = TextureRect.STRETCH_SCALE
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quadro)


# ------------------------------------------------------------------ l'interfaccia

func _titolo() -> void:
	var nome := Label.new()
	nome.text = "PENTAWALL"
	nome.set_anchors_preset(Control.PRESET_TOP_LEFT)
	nome.position = Vector2(COLONNA - 6, 72)
	nome.add_theme_font_override("font", _titolo_spaziato())
	nome.add_theme_font_size_override("font_size", 104)
	nome.add_theme_color_override("font_color", Color(1, 1, 1, 0.98))
	nome.add_theme_color_override("font_outline_color", Color(Comandi.NAVY, 0.75))
	nome.add_theme_constant_override("outline_size", 12)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comandi.add_child(nome)

	var filo := ColorRect.new()
	filo.color = Comandi.ORO
	filo.position = Vector2(COLONNA, 200)
	filo.size = Vector2(120, 4)
	filo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comandi.add_child(filo)

	var sotto := Label.new()
	# Il rimbalzo non è il soggetto del gioco (DECISIONI § 20, 05/10/2026): la riga dice la
	# regola che il gioco ha dal 1999, ed è quella che lo distingue dagli sparatutto accanto.
	sotto.text = "QUI NON SI MUORE: SI FANNO PUNTI"
	sotto.position = Vector2(COLONNA, 212)
	sotto.add_theme_font_override("font", Comandi.carattere_testo())
	sotto.add_theme_font_size_override("font_size", 24)
	_sulla_foto(sotto)
	_comandi.add_child(sotto)


## Una scritta che sta sulla foto, senza una lamella sotto: bianca col contorno navy, si legge sul cielo e
## sul pavimento giallo.
static func _sulla_foto(scritta: Control) -> void:
	scritta.add_theme_color_override("font_color", Color.WHITE)
	scritta.add_theme_color_override("font_outline_color", Color(Comandi.NAVY, 0.85))
	scritta.add_theme_constant_override("outline_size", 7)
	if scritta is Label:
		scritta.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Il carattere del titolo con le lettere staccate: a cento punti, attaccate,
## PENTAWALL è un blocco.
func _titolo_spaziato() -> Font:
	var variante := FontVariation.new()
	variante.base_font = Comandi.carattere_titolo()
	variante.spacing_glyph = 10
	return variante


func _pulsanti() -> void:
	_riga_delle_modalita()
	var gioca := Button.new()
	gioca.text = "GIOCA"
	gioca.position = Vector2(COLONNA, 376)
	gioca.custom_minimum_size = Vector2(340, 120)
	gioca.add_theme_font_override("font", Comandi.carattere_titolo())
	gioca.add_theme_font_size_override("font_size", 68)
	gioca.add_theme_color_override("font_color", Comandi.NAVY)
	gioca.add_theme_color_override("font_pressed_color", Comandi.NAVY)
	gioca.add_theme_color_override("font_hover_color", Comandi.NAVY)
	# Oro e navy come in partita (tappa 11, C3a): il ciano veniva dalla Home al neon.
	for stato in ["normal", "hover", "focus"]:
		gioca.add_theme_stylebox_override(stato, Comandi.lamella(Comandi.ORO, 1.0))
	gioca.add_theme_stylebox_override("pressed", Comandi.lamella(Color(0.85, 0.63, 0.12), 1.0))
	gioca.pressed.connect(_comincia)
	_comandi.add_child(gioca)
	_gioca = gioca

	# Sotto GIOCA, finché l'arena si prepara: quanto manca. Sparisce quando è pronta.
	_attesa = Label.new()
	_attesa.position = Vector2(COLONNA, 508)
	_attesa.add_theme_font_override("font", Comandi.carattere_testo())
	_attesa.add_theme_font_size_override("font_size", 24)
	_sulla_foto(_attesa)
	_comandi.add_child(_attesa)
	_scrivi_l_attesa()
	_carta_della_mappa()

	# Il banco di prova: c'è, ma spento, finché non lo si chiama col gesto.
	_banco = HBoxContainer.new()
	_banco.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_banco.offset_left = COLONNA
	_banco.offset_top = -150
	_banco.offset_bottom = -82
	_banco.add_theme_constant_override("separation", 14)
	_banco.visible = false
	_comandi.add_child(_banco)
	_banco.add_child(_pulsante("ARENA LIBERA", Vector2(210, 68), Color(0.35, 0.45, 0.7),
			func() -> void: _vai("res://scenes/arena.tscn")))
	_banco.add_child(_pulsante("POLIGONO", Vector2(180, 68), Color(0.35, 0.4, 0.55),
			func() -> void: _vai("res://scenes/poligono.tscn")))
	_banco.add_child(_pulsante("ANGOLO", Vector2(170, 68), Color(0.35, 0.4, 0.55),
			func() -> void: _vai("res://scenes/angolo.tscn")))

	_riga_versione = _pulsante("", Vector2(300, 52), Color(0, 0, 0), _tocco)
	_riga_versione.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_riga_versione.offset_left = -FASCIA - 300
	_riga_versione.offset_right = -FASCIA
	_riga_versione.offset_top = -88
	_riga_versione.offset_bottom = -36
	_riga_versione.add_theme_font_size_override("font_size", 22)
	_riga_versione.add_theme_font_override("font", Comandi.carattere_testo())
	_riga_versione.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sulla_foto(_riga_versione)
	for stato in ["normal", "hover", "focus", "pressed"]:
		_riga_versione.add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	_comandi.add_child(_riga_versione)
	_scrivi_la_versione()


## **La riga delle modalità** (tappa 11, blocco D): SCONTRO · GARA · PALLA, sopra GIOCA e larga
## quanto lui. Quella scelta è piena e chiara, l'altra un vetro scuro; la scelta resta
## salvata (`Modalita`), e GIOCA entra in quella.
func _riga_delle_modalita() -> void:
	var riga := HBoxContainer.new()
	riga.position = Vector2(COLONNA, 304)
	riga.add_theme_constant_override("separation", 8)
	_comandi.add_child(riga)
	var larga := (340.0 - 8.0 * float(Modalita.NOMI.size() - 1)) / float(Modalita.NOMI.size())
	for i in Modalita.NOMI.size():
		var pulsante := Button.new()
		pulsante.text = Modalita.NOMI[i]
		pulsante.custom_minimum_size = Vector2(larga, 62)
		pulsante.add_theme_font_override("font", Comandi.carattere_titolo())
		pulsante.add_theme_font_size_override("font_size", 30)
		var quale := i
		pulsante.pressed.connect(func() -> void:
			Suoni.tocco()
			Modalita.scegli(quale)
			_scrivi_le_modalita()
			# Le mappe nuove sono solo dello SCONTRO: cambiando modalità può cambiare la mappa.
			_apri_la_mappa())
		riga.add_child(pulsante)
		_modalita.append(pulsante)
	_scrivi_le_modalita()


func _scrivi_le_modalita() -> void:
	for i in _modalita.size():
		var pulsante := _modalita[i]
		var scelta := i == Modalita.scelta()
		# Margini stretti: SCONTRO, in un terzo di GIOCA, ci sta solo così.
		var fondo := Comandi.lamella(Comandi.ORO, 1.0, 6, 6) if scelta \
				else Comandi.lamella(Comandi.NAVY, 0.88, 6, 6)
		for stato in ["normal", "hover", "focus", "pressed"]:
			pulsante.add_theme_stylebox_override(stato, fondo)
		var testo := Comandi.NAVY if scelta else Color.WHITE
		for colore in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			pulsante.add_theme_color_override(colore, testo)


# ------------------------------------------------------------------ la mappa

## **La carta della mappa** (tappa 18, passo 6), accanto a GIOCA e alta quanto lui e le modalità: foto, nome
## e una riga. Si tocca e si aprono tutte (`SceltaMappa`).
func _carta_della_mappa() -> void:
	_carta = CartaMappa.new(Vector2(314, 264))
	_carta.position = Vector2(COLONNA + 376, 232)
	_carta.pressed.connect(_scegli_la_mappa)
	_comandi.add_child(_carta)
	_nota = Label.new()
	_nota.position = Vector2(COLONNA + 350, 506)
	_nota.add_theme_font_override("font", Comandi.carattere_testo())
	_nota.add_theme_font_size_override("font_size", 24)
	_nota.add_theme_stylebox_override("normal", Comandi.lamella(Comandi.NAVY, 0.88, 14, 14))
	_nota.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comandi.add_child(_nota)


## **La mappa su cui si va adesso**: quella scelta, o quella di serie se nella modalità non ci si gioca. La
## Home resta dov'è: cambiano la carta e il fondo, e l'arena si riprepara solo se è un'altra. Un tocco su
## GIOCA dato prima non si perde.
func _apri_la_mappa() -> void:
	var quale := Mappe.per(Modalita.scelta())
	var altre := Mappe.senza(Modalita.scelta())
	var si_sceglie := altre.is_empty() and Mappe.pronte().size() > 1
	_carta.mostra(quale, "CAMBIA" if si_sceglie else "", si_sceglie,
			"" if altre.is_empty() else "LA %s SI GIOCA SOLO QUI" % Modalita.nome())
	_nota.text = "%s: SOLO NELLO SCONTRO" % (" E ".join(altre) if altre.size() < 3 else "LE ALTRE %d MAPPE" % altre.size())
	_nota.visible = not altre.is_empty()
	if quale == Arena.mappa and _giro > 0:
		return
	Arena.mappa = quale
	Fondale.mostra(_fondale, quale)
	_prepara_l_arena()


## Un tocco sulla carta: tutte le mappe. Chi aveva già toccato GIOCA ci ha ripensato: non si entra mentre
## sceglie.
func _scegli_la_mappa() -> void:
	if is_instance_valid(_scelta) or not Mappe.senza(Modalita.scelta()).is_empty() or Mappe.pronte().size() < 2:
		return
	Suoni.tocco()
	_gioca_chiesto = false
	_scrivi_l_attesa()
	_scelta = SceltaMappa.new()
	add_child(_scelta)
	_scelta.apri(FASCIA)
	create_tween().tween_property(_comandi, "modulate:a", 0.0, SceltaMappa.DURATA)
	_scelta.chiusa.connect(func() -> void:
		create_tween().tween_property(_comandi, "modulate:a", 1.0, SceltaMappa.DURATA))
	_scelta.scelta.connect(func(chiave: String) -> void:
		Mappe.scegli(chiave)
		_apri_la_mappa())


## La modalità scelta sulla Home: serve al collaudo.
func modalita_scelta() -> int:
	return Modalita.scelta()


## Il fondo di GIOCA: pieno, acceso, con un'ombra morbida sotto invece del bordo a
## caramella — il pulsante del 2026 è un oggetto illuminato, non un rilievo.
func _pieno(colore: Color, schiacciato: float) -> StyleBoxFlat:
	var stile := StyleBoxFlat.new()
	stile.bg_color = colore
	stile.set_corner_radius_all(28)
	stile.shadow_color = Color(colore.r, colore.g, colore.b, 0.35)
	stile.shadow_size = int(18 - schiacciato * 4)
	stile.shadow_offset = Vector2(0, 6 - schiacciato)
	stile.content_margin_top = schiacciato
	return stile


func _pulsante(testo: String, misura: Vector2, colore: Color, azione: Callable) -> Button:
	var pulsante := Button.new()
	pulsante.text = testo
	pulsante.custom_minimum_size = misura
	pulsante.add_theme_font_size_override("font_size", 24)
	pulsante.add_theme_font_override("font", Comandi.carattere_titolo())
	pulsante.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	for stato in ["normal", "hover", "focus"]:
		pulsante.add_theme_stylebox_override(stato, _sfondo(colore, 0.55))
	pulsante.add_theme_stylebox_override("pressed", _sfondo(colore, 0.85))
	pulsante.pressed.connect(azione)
	return pulsante


func _sfondo(colore: Color, opacita: float) -> StyleBoxFlat:
	var stile := StyleBoxFlat.new()
	stile.bg_color = Color(colore.r, colore.g, colore.b, opacita)
	stile.set_corner_radius_all(22)
	return stile


func _comincia() -> void:
	Suoni.tocco()
	if _arena_pronta == null:
		# L'arena si sta ancora preparando: si entra appena è pronta.
		_gioca_chiesto = true
		_scrivi_l_attesa()
		return
	_entra()


## **Si entra nell'arena già pronta**: la si porta dalla vetrina allo schermo, la
## si accende e la si fa entrare in campo. Niente da costruire e niente da compilare:
## dal telefono, il 03/10/2026, questo era un fotogramma da 15,5 secondi.
func _entra() -> void:
	var arena := _arena_pronta
	_arena_pronta = null
	Arena.modo_partita = true
	arena.get_parent().remove_child(arena)
	get_tree().root.add_child(arena)
	get_tree().current_scene = arena
	arena.process_mode = Node.PROCESS_MODE_INHERIT
	arena.call("entra_in_campo")
	queue_free()


# ------------------------------------------------------------------ la vetrina

## **L'arena si prepara dietro l'ingresso** (tappa 9, 03/10/2026).
##
## Dal telefono, premuto GIOCA, un fotogramma durava 15,5 secondi: l'arena nasceva
## tutta in quel momento, e il browser ci compilava dentro i suoi shader — 99
## programmi nel browser del PC, cinque per ogni materiale diverso. Adesso nasce qui,
## in una vetrina invisibile, mentre si guarda il palco: un passo di costruzione per
## fotogramma, poi un gruppo di materiali per fotogramma, e sotto GIOCA si legge
## quanto manca. Premuto GIOCA, l'arena pronta passa sullo schermo.
##
## Cambiando mappa si ricomincia da qui, con la Home che resta aperta: l'arena di prima si butta.
func _prepara_l_arena() -> void:
	_giro += 1
	var giro := _giro
	_arena_pronta = null
	_quota = 0.0
	_scrivi_l_attesa()
	_butta_la_vetrina()
	# Prima il palco: che il primo disegno dell'ingresso arrivi intero.
	await _un_fotogramma()
	await _un_fotogramma()
	if giro != _giro:
		return
	_vetrina = SubViewport.new()
	_vetrina.size = MISURA_VETRINA
	_vetrina.own_world_3d = true
	_vetrina.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vetrina)
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	# Ferma finché non entra in campo: nessuno corre, nessun orologio gira.
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	Arena.in_preparazione = true
	_vetrina.add_child(arena)
	Arena.in_preparazione = false
	await arena.preparata
	_quota = 0.15
	_scrivi_l_attesa()
	await _scalda_l_arena(arena, giro)
	if giro != _giro:
		return
	# Pronta: la vetrina smette di disegnare, e l'arena aspetta GIOCA.
	_vetrina.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_arena_pronta = arena
	_quota = 1.0
	_scrivi_l_attesa()
	if _gioca_chiesto:
		_entra()


## L'arena di prima esce subito dalla scena: se è a metà se ne accorge al suo passo seguente e lì si ferma
## (`Arena._respiro`); dopo si libera.
func _butta_la_vetrina() -> void:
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
	# La copia a puntini: finché tutti erano pupazzi la scaldava il corpo di chi gioca, che adesso è un'altra pelle.
	comparsa.prepara_a_diradarsi(true)
	return comparsa


## **Il riscaldamento**: ogni pezzo dell'arena si disegna una volta nella vetrina,
## un gruppo di materiali per fotogramma. Il browser compila uno shader quando lo
## disegna la prima volta, e in partita quel momento era tutto insieme; qui è a
## pezzi, mentre il palco continua a girare. Dentro ci vanno anche le cose che in
## partita nascono dopo: un avversario col suo contorno e la targhetta, il dardo, le
## scintille. Tutto si disegna con la luce e l'ambiente
## dell'arena, così gli shader escono già nella variante che userà la partita.
func _scalda_l_arena(arena: Node, giro: int) -> void:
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
	var targhetta := Avversario.targhetta("QUARZO")
	targhetta.position = Vector3(0.0, 2.1, 0.0)
	comparsa.add_child(targhetta)
	var tacche := Avversario.striscia_di_tacche()
	tacche.position = targhetta.position
	comparsa.add_child(tacche)

	# Tutto spento, poi un gruppo alla volta: un gruppo è uno shader.
	var gruppi := {}
	var visibili := {}
	for nodo in arena.find_children("*", "GeometryInstance3D", true, false):
		var pezzo := nodo as GeometryInstance3D
		visibili[pezzo] = pezzo.visible
		pezzo.visible = false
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
	for camera in [occhio, giocatore.camera()]:
		if scintille != null:
			scintille.process_mode = Node.PROCESS_MODE_ALWAYS
			scintille.scalda(camera)
		Proiettile.scalda(arena, camera)
	await _un_fotogramma()
	await _un_fotogramma()
	if giro != _giro:
		return

	var fatti := 0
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
		_quota = 0.15 + 0.85 * float(fatti) / float(gruppi.size())
		_scrivi_l_attesa()

	for nodo in visibili:
		if is_instance_valid(nodo):
			(nodo as Node3D).visible = visibili[nodo]
	if scintille != null:
		scintille.process_mode = Node.PROCESS_MODE_INHERIT
	# La scorta tiene in vita gli shader appena compilati: dell'arena, della
	# comparsa e del palco. Uscendo dalla partita e rientrando, non si rifanno.
	Scorta.tieni(arena)
	Scorta.tieni(_palco)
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


## La riga sotto GIOCA: quanto manca, o niente quando l'arena è pronta.
func _scrivi_l_attesa() -> void:
	if _attesa == null:
		return
	if _arena_pronta != null or _quota >= 1.0:
		_attesa.text = ""
		return
	var percento := int(round(_quota * 100.0))
	if _gioca_chiesto:
		_attesa.text = "ENTRI APPENA LA MAPPA È PRONTA · %d%%" % percento
	else:
		_attesa.text = "PREPARO LA MAPPA · %d%%" % percento


func _vai(scena: String) -> void:
	get_tree().change_scene_to_file(scena)


## Il gesto nascosto: cinque tocchi sulla riga della versione.
func _tocco() -> void:
	_tocchi += 1
	if _tocchi < TOCCHI_PER_APRIRE:
		return
	_banco.visible = true
	_riga_versione.add_theme_color_override("font_color", Color(0.35, 0.95, 0.92, 0.7))


## Se il banco di prova è aperto. Serve al collaudo, che deve poter dire se il
## gesto funziona senza guardare lo schermo.
func banco_aperto() -> bool:
	return _banco != null and _banco.visible


## Il personaggio sul palco: serve al collaudo.
func personaggio() -> Corpo:
	return _corpo


## La versione la conosce solo la pagina: `versione.txt` lo scrive la lavorazione
## accanto al gioco. Sul PC non c'è, e la riga dice «locale».
func _leggi_la_versione() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		window.__pw_v = window.__pw_v || '?';
		fetch('versione.txt', {cache: 'no-cache'})
			.then(function (r) { return r.text(); })
			.then(function (t) { window.__pw_v = t.trim().slice(0, 7); })
			.catch(function () {});
	""")
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var letta: Variant = JavaScriptBridge.eval("String(window.__pw_v || '?')", true)
		if letta is String:
			_versione = String(letta)
		_scrivi_la_versione())


func _scrivi_la_versione() -> void:
	if _riga_versione != null:
		_riga_versione.text = "versione %s" % _versione
		_riga_versione.text += " · %s" % Aspetto.NOME.to_lower()
