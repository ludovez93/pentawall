class_name Ingresso
extends Control

## La schermata d'ingresso.
##
## Fino al 17/09/2026 il gioco si apriva nel **poligono**, che è un banco di prova;
## dal 17/09 su una schermata scura col nome e GIOCA. **Dal 03/10/2026 (tappa 8,
## blocco I) c'è il tuo personaggio**: in piedi su una pedana al neon, col blaster in
## mano, che respira mentre la camera gli gira attorno piano, con la musica
## d'ingresso. È il primo secondo del gioco, quello che decide se sembra vero.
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
## intero — il personaggio deve restare di tre quarti, armato verso chi guarda.
const GIRO_CAMERA := 0.42
const PERIODO_CAMERA := 14.0
const CENTRO := Vector3(0.0, 1.0, 0.0)

## La vetrina dove l'arena si prepara: una finestra invisibile, piccola, col suo
## mondo. Ci si disegna l'arena un pezzo alla volta solo per compilarne gli shader.
const MISURA_VETRINA := Vector2i(128, 72)

## Chi ha appena cambiato l'aspetto dal banco di prova ritrova il banco aperto: si
## confrontano le varianti una dopo l'altra, senza rifare ogni volta i cinque tocchi.
static var banco_al_ritorno := false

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
## I pulsanti della riga delle modalità, nello stesso ordine di `Modalita.NOMI`.
var _modalita: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scena()
	_velo()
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
		# La variante dell'aspetto dall'indirizzo (`?aspetto=4`): è il pulsante ASPETTO
		# del banco di prova, per chi misura dal browser senza toccare lo schermo.
		var aspetto: Variant = JavaScriptBridge.eval(
				"String(new URLSearchParams(window.location.search).get('aspetto') || '')", true)
		if aspetto is String and (aspetto as String).is_valid_int():
			Aspetto.scegli(int(aspetto))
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
	_gioca_chiesto = Arena.banco_scheda
	add_child(Suoni.new())
	Suoni.musica("musica_ingresso")
	_prepara_l_arena()


func _process(delta: float) -> void:
	_tempo += delta
	if _camera != null:
		var giro := sin(_tempo * TAU / PERIODO_CAMERA) * GIRO_CAMERA - 0.35
		var dove := Vector3(sin(giro) * 4.6, 1.5, cos(giro) * 4.6)
		# Si guarda un po' a sinistra del personaggio, così lui sta nella metà destra
		# dello schermo e la sinistra resta al nome e a GIOCA.
		var verso := (CENTRO - dove).normalized()
		var destra := verso.cross(Vector3.UP).normalized()
		_camera.look_at_from_position(dove, CENTRO - destra * 1.05)
	if _corpo != null:
		_corpo.aggiorna(Vector3.ZERO, true, 0.0, delta)


# ------------------------------------------------------------------ il palco

## Il palco: una pedana tonda al neon in una stanza buia, due luci di taglio nei
## colori dell'arena e il personaggio in mezzo. Sta dietro all'interfaccia, nella
## stessa finestra: è un mondo 3D come l'arena, solo più piccolo. Nelle varianti di
## giorno è un angolo dell'arena (`_angolo_d_arena`).
func _scena() -> void:
	_palco = Node3D.new()
	_palco.name = "palco"
	add_child(_palco)
	var di_giorno := Aspetto.scelta() in [Aspetto.GIOCATTOLO, Aspetto.GONFIABILE, Aspetto.PISTA]

	var mondo := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.03, 0.025, 0.07)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.42, 0.38, 0.62)
	ambiente.ambient_light_energy = 0.55
	ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.9
	ambiente.glow_bloom = 0.1
	ambiente.glow_hdr_threshold = 1.0
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color(0.10, 0.07, 0.22)
	ambiente.fog_density = 0.035
	mondo.environment = ambiente
	_palco.add_child(mondo)

	var chiave := DirectionalLight3D.new()
	chiave.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	chiave.light_energy = 1.25
	chiave.light_color = Color(1.0, 0.95, 0.92)
	_palco.add_child(chiave)
	# Le due luci di taglio: ciano da una parte, viola dall'altra, come i neon.
	_luce(Vector3(-2.6, 2.4, -1.6), Color(0.35, 0.95, 1.0), 7.0)
	_luce(Vector3(2.4, 2.6, -1.8), Vestizione.NEON, 7.0)
	_luce(Vector3(0.0, 0.5, 1.8), Color(0.55, 0.45, 1.0), 1.8)
	if di_giorno:
		_angolo_d_arena(ambiente)
	else:
		_stanza_al_neon()

	_corpo = Corpo.crea("TU")
	_palco.add_child(_corpo)
	# Girato di tre quarti verso chi guarda: il blaster punta fuori dallo schermo.
	_corpo.rotation.y = PI - 0.45

	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.current = true
	_palco.add_child(_camera)
	_camera.look_at_from_position(Vector3(-1.5, 1.55, 4.2), Vector3(0.0, 1.05, 0.0))


## La stanza buia delle varianti al chiuso: pedana e anelli al neon, pavimento quasi nero,
## strisce al neon sul fondo.
func _stanza_al_neon() -> void:
	# La pedana: un disco smussato scuro con l'anello al neon sul bordo.
	var pedana := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.25
	disco.bottom_radius = 1.32
	disco.height = 0.22
	disco.radial_segments = 48
	pedana.mesh = disco
	pedana.position = Vector3(0, -0.11, 0)
	var lamiera := Vestizione.materiale_di("soffitto").duplicate() as StandardMaterial3D
	lamiera.albedo_color = Color(0.16, 0.14, 0.26)
	lamiera.emission_energy_multiplier = 0.0
	pedana.material_override = lamiera
	_palco.add_child(pedana)
	for raggio in [1.27, 2.2, 3.4]:
		var anello := MeshInstance3D.new()
		var toro := TorusMesh.new()
		toro.inner_radius = raggio - (0.035 if raggio > 1.3 else 0.05)
		toro.outer_radius = raggio
		toro.rings = 72
		toro.ring_segments = 6
		anello.mesh = toro
		anello.scale = Vector3(1, 0.3, 1)
		anello.position = Vector3(0, 0.0 if raggio < 1.3 else -0.2, 0)
		anello.material_override = Muratura.acceso(Vestizione.NEON if raggio < 3.0
				else Color(0.30, 0.99, 0.95), 0.9 if raggio < 1.3 else 0.5)
		anello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_palco.add_child(anello)
	# Il pavimento della stanza, quasi nero, perché la pedana si stacchi.
	var pavimento := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(40, 40)
	pavimento.mesh = piano
	pavimento.position = Vector3(0, -0.21, 0)
	pavimento.material_override = Muratura.tinta_unita(Color(0.06, 0.05, 0.11), 0.35)
	_palco.add_child(pavimento)
	# Sul fondo, le strisce al neon di una palestra lontana.
	for i in 4:
		var striscia := MeshInstance3D.new()
		var tubo := BoxMesh.new()
		tubo.size = Vector3(9.0, 0.06, 0.06)
		striscia.mesh = tubo
		striscia.position = Vector3(2.5, 0.5 + 1.2 * i, -7.5)
		striscia.material_override = Muratura.acceso(Vestizione.NEON if i % 2 == 0
				else Color(0.30, 0.99, 0.95), 0.75)
		_palco.add_child(striscia)


## **Di giorno la Home è un angolo dell'arena** (problema 8 di `PROBLEMI.md`, tappa 13
## blocco C). Fino al 13/11/2026 la Home era la stanza buia al neon anche per le tre
## varianti di giorno, e Home e arena sembravano due giochi. Adesso il personaggio sta nel
## mondo in cui gioca: lo stesso cielo e lo stesso sole (`Giocattolo.illumina`), il tappeto
## a incastro del campo, una pedana imbottita e alle spalle i moduli imbottiti con le loro
## decalcomanie, fatti con le funzioni dell'arena (`Giocattolo._modulo`, `_decalchi`) e non
## disegnati a parte: quello che cambia nell'arena cambia anche qui.
func _angolo_d_arena(ambiente: Environment) -> void:
	Giocattolo.illumina(_palco, ambiente)
	var tappeto := StandardMaterial3D.new()
	tappeto.albedo_texture = load(Giocattolo.TAPPETO)
	tappeto.albedo_color = Giocattolo.CAMPO
	tappeto.roughness = 0.85
	tappeto.metallic_specular = 0.2
	# Quattro metri per giro, come i tappetini dell'arena.
	tappeto.uv1_scale = Vector3(10.0, 10.0, 1.0)
	var pavimento := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(40, 40)
	pavimento.mesh = piano
	pavimento.position = Vector3(0, -0.21, 0)
	pavimento.material_override = tappeto
	_palco.add_child(pavimento)

	var getto := Giocattolo.Getto.new()
	# La pedana: un tondo imbottito arancio col piede blu, come le basi dei piloni.
	getto.tondo(1.3, 0.21, 0.08, Giocattolo.ARANCIO, Transform3D(Basis(), Vector3(0, -0.21, 0)), 40)
	getto.tondo(1.36, 0.07, 0.03, Giocattolo.BLU, Transform3D(Basis(), Vector3(0, -0.205, 0)), 40)
	# Alle spalle, i pezzi di un'ala dell'arena: il muro lungo, una barriera bassa di
	# traverso, un cassone e un pilone. Nome, tinta e misure come nella pianta; nella PISTA
	# diventano quello che diventano nella sua arena (`Pista._muri`): muretto, gomme,
	# cassone, colonna.
	var pista := Aspetto.scelta() == Aspetto.PISTA
	var gomme := Giocattolo.Getto.new()
	var pannelli: Array[Dictionary] = []
	for pezzo: Array in [
			["ocra, il muro di fondo", "ocra", Vector2(13.0, 0.9), 3.4, Vector3(1.0, 0.0, -6.6), 0.0],
			["mattone, la barriera", "mattone", Vector2(4.6, 0.9), 1.6, Vector3(4.6, 0.0, -3.0), -62.0],
			["tribuna, cassone", "tribuna", Vector2(2.2, 2.2), 1.3, Vector3(-3.6, 0.0, -3.9), 18.0],
			["ocra, pilone", "ocra", Vector2(1.6, 1.6), 5.2, Vector3(-1.6, 0.0, -8.6), 0.0]]:
		var m := {"nome": pezzo[0], "tinta": pezzo[1], "misura": [pezzo[2].x, pezzo[2].y],
				"alto": pezzo[3], "quota": -0.21}
		var posto := Transform3D(Basis(Vector3.UP, deg_to_rad(pezzo[5])),
				pezzo[4] + Vector3(0, -0.21 + float(pezzo[3]) * 0.5, 0))
		var misura: Vector2 = pezzo[2]
		var alto := float(pezzo[3])
		if not pista:
			Giocattolo._modulo(getto, m, posto, pannelli, false)
		elif Arena._e_tondo(String(pezzo[0])):
			Pista._colonna(getto, misura.x * 0.5, alto, alto, posto, alto >= 5.0)
		elif minf(misura.x, misura.y) >= 1.3:
			Pista._cassone(getto, misura.x, misura.y, alto, posto, Pista.CASSONI[pezzo[1]], false)
		elif alto >= 3.0:
			Pista._muretto(getto, {"sponde": []}, misura.x, misura.y, alto, posto)
		else:
			Pista._muro_di_gomme(gomme, misura.x, misura.y, alto, posto)
	var materiale := Giocattolo._materiale_dei_moduli()
	Giocattolo._posa(_palco, getto.mesh(), materiale, "angolo d'arena")
	if pista:
		Giocattolo._posa(_palco, gomme.mesh(), materiale, "gomme")
	else:
		Giocattolo._decalchi(_palco, {"sponde": []}, pannelli)


func _luce(dove: Vector3, colore: Color, forza: float) -> void:
	var luce := OmniLight3D.new()
	luce.position = dove
	luce.light_color = colore
	luce.light_energy = forza
	luce.omni_range = 7.0
	_palco.add_child(luce)


## Un velo scuro a sinistra, dove stanno il nome e GIOCA: il personaggio resta a
## destra, pulito, e le scritte si leggono anche sopra le luci.
func _velo() -> void:
	var velo := GradientTexture2D.new()
	velo.width = 256
	velo.height = 4
	velo.fill_from = Vector2(0.0, 0.5)
	velo.fill_to = Vector2(1.0, 0.5)
	var sfumatura := Gradient.new()
	sfumatura.set_color(0, Color(0.02, 0.02, 0.05, 0.88))
	sfumatura.set_color(1, Color(0.02, 0.02, 0.05, 0.0))
	sfumatura.add_point(0.42, Color(0.02, 0.02, 0.05, 0.55))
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
	nome.position = Vector2(84, 130)
	nome.add_theme_font_override("font", _titolo_spaziato())
	nome.add_theme_font_size_override("font_size", 104)
	nome.add_theme_color_override("font_color", Color(1, 1, 1, 0.98))
	nome.add_theme_color_override("font_outline_color", Color(Comandi.NAVY, 0.75))
	nome.add_theme_constant_override("outline_size", 12)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nome)

	var filo := ColorRect.new()
	filo.color = Comandi.ORO
	filo.position = Vector2(90, 262)
	filo.size = Vector2(120, 4)
	filo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(filo)

	var sotto := Label.new()
	# Il rimbalzo non è il soggetto del gioco (DECISIONI § 20, 05/10/2026): la riga dice la
	# regola che il gioco ha dal 1999, ed è quella che lo distingue dagli sparatutto accanto.
	sotto.text = "QUI NON SI MUORE: SI FANNO PUNTI"
	sotto.position = Vector2(90, 280)
	sotto.add_theme_font_override("font", Comandi.carattere_testo())
	sotto.add_theme_font_size_override("font_size", 24)
	sotto.add_theme_color_override("font_color", Color(Comandi.ARGENTO, 0.9))
	sotto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sotto)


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
	gioca.position = Vector2(90, 392)
	gioca.custom_minimum_size = Vector2(340, 112)
	gioca.add_theme_font_override("font", Comandi.carattere_titolo())
	gioca.add_theme_font_size_override("font_size", 46)
	gioca.add_theme_color_override("font_color", Comandi.NAVY)
	gioca.add_theme_color_override("font_pressed_color", Comandi.NAVY)
	gioca.add_theme_color_override("font_hover_color", Comandi.NAVY)
	# Oro e navy come in partita (tappa 11, C3a): il ciano veniva dalla Home al neon.
	for stato in ["normal", "hover", "focus"]:
		gioca.add_theme_stylebox_override(stato, Comandi.lamella(Comandi.ORO, 1.0))
	gioca.add_theme_stylebox_override("pressed", Comandi.lamella(Color(0.85, 0.63, 0.12), 1.0))
	gioca.pressed.connect(_comincia)
	add_child(gioca)
	_gioca = gioca

	# Sotto GIOCA, finché l'arena si prepara: quanto manca. Sparisce quando è pronta.
	_attesa = Label.new()
	_attesa.position = Vector2(92, 518)
	_attesa.add_theme_font_override("font", Comandi.carattere_testo())
	_attesa.add_theme_font_size_override("font_size", 22)
	_attesa.add_theme_color_override("font_color", Color(Comandi.ARGENTO, 0.9))
	_attesa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_attesa)
	_scrivi_l_attesa()

	# Il banco di prova: c'è, ma spento, finché non lo si chiama col gesto.
	_banco = HBoxContainer.new()
	_banco.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_banco.offset_left = 90
	_banco.offset_top = -150
	_banco.offset_bottom = -82
	_banco.add_theme_constant_override("separation", 14)
	_banco.visible = false
	add_child(_banco)
	_banco.add_child(_pulsante("ARENA LIBERA", Vector2(210, 68), Color(0.35, 0.45, 0.7),
			func() -> void: _vai("res://scenes/arena.tscn")))
	_banco.add_child(_pulsante("POLIGONO", Vector2(180, 68), Color(0.35, 0.4, 0.55),
			func() -> void: _vai("res://scenes/poligono.tscn")))
	_banco.add_child(_pulsante("ANGOLO", Vector2(170, 68), Color(0.35, 0.4, 0.55),
			func() -> void: _vai("res://scenes/angolo.tscn")))
	# L'aspetto (tappa 10): passa alla variante seguente e riprepara l'arena con
	# quella. La scelta resta salvata, e GIOCA dalla Home la usa. Sta in un pulsante a
	# sé, a destra del banco: sopra il banco, dal 23/10/2026, toccherebbe GIOCA, che è
	# sceso per far posto alla riga delle modalità.
	if Aspetto.NOMI.size() > 1:
		var aspetto := _pulsante("ASPETTO · %s" % Aspetto.nome(), Vector2(300, 68),
				Color(0.55, 0.35, 0.7), func() -> void:
					Aspetto.avanti()
					banco_al_ritorno = true
					get_tree().reload_current_scene())
		aspetto.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		aspetto.offset_left = 700
		aspetto.offset_right = 1000
		aspetto.offset_top = -150
		aspetto.offset_bottom = -82
		aspetto.visible = false
		add_child(aspetto)
		_banco.visibility_changed.connect(func() -> void: aspetto.visible = _banco.visible)
	if banco_al_ritorno:
		banco_al_ritorno = false
		_banco.visible = true

	_riga_versione = _pulsante("", Vector2(238, 52), Color(0, 0, 0), _tocco)
	_riga_versione.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_riga_versione.offset_left = -260
	_riga_versione.offset_right = -22
	_riga_versione.offset_top = -80
	_riga_versione.offset_bottom = -28
	_riga_versione.add_theme_font_size_override("font_size", 17)
	_riga_versione.add_theme_font_override("font", Comandi.carattere_testo())
	_riga_versione.add_theme_color_override("font_color", Color(1, 1, 1, 0.32))
	# Sul pavimento chiaro della Home di giorno il bianco velato spariva: il contorno navy
	# la tiene leggibile su tutti e due i fondi, discreta come prima.
	_riga_versione.add_theme_color_override("font_outline_color", Color(Comandi.NAVY, 0.55))
	_riga_versione.add_theme_constant_override("outline_size", 5)
	for stato in ["normal", "hover", "focus", "pressed"]:
		_riga_versione.add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	add_child(_riga_versione)
	_scrivi_la_versione()


## **La riga delle modalità** (tappa 11, blocco D): SCONTRO · GARA · PALLA, sopra GIOCA e larga
## quanto lui. Quella scelta è piena e chiara, l'altra un vetro scuro; la scelta resta
## salvata (`Modalita`), e GIOCA entra in quella.
func _riga_delle_modalita() -> void:
	var riga := HBoxContainer.new()
	riga.position = Vector2(90, 326)
	riga.add_theme_constant_override("separation", 8)
	add_child(riga)
	var larga := (340.0 - 8.0 * float(Modalita.NOMI.size() - 1)) / float(Modalita.NOMI.size())
	for i in Modalita.NOMI.size():
		var pulsante := Button.new()
		pulsante.text = Modalita.NOMI[i]
		pulsante.custom_minimum_size = Vector2(larga, 52)
		pulsante.add_theme_font_override("font", Comandi.carattere_titolo())
		# In tre, ognuno largo un terzo di GIOCA: a 24 SCONTRO non ci stava.
		pulsante.add_theme_font_size_override("font_size", 24 if Modalita.NOMI.size() < 3 else 20)
		var quale := i
		pulsante.pressed.connect(func() -> void:
			Suoni.tocco()
			Modalita.scegli(quale)
			_scrivi_le_modalita())
		riga.add_child(pulsante)
		_modalita.append(pulsante)
	_scrivi_le_modalita()


func _scrivi_le_modalita() -> void:
	for i in _modalita.size():
		var pulsante := _modalita[i]
		var scelta := i == Modalita.scelta()
		var fondo := Comandi.lamella(Comandi.ORO, 1.0) if scelta \
				else Comandi.lamella(Comandi.NAVY, 0.72)
		for stato in ["normal", "hover", "focus", "pressed"]:
			pulsante.add_theme_stylebox_override(stato, fondo)
		var testo := Comandi.NAVY if scelta else Color.WHITE
		for colore in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			pulsante.add_theme_color_override(colore, testo)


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
func _prepara_l_arena() -> void:
	# Prima il palco: che il primo disegno dell'ingresso arrivi intero.
	await get_tree().process_frame
	await get_tree().process_frame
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
	await _scalda_l_arena(arena)
	# Pronta: la vetrina smette di disegnare, e l'arena aspetta GIOCA.
	_vetrina.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_arena_pronta = arena
	_quota = 1.0
	_scrivi_l_attesa()
	if _gioca_chiesto:
		_entra()


## **Il riscaldamento**: ogni pezzo dell'arena si disegna una volta nella vetrina,
## un gruppo di materiali per fotogramma. Il browser compila uno shader quando lo
## disegna la prima volta, e in partita quel momento era tutto insieme; qui è a
## pezzi, mentre il palco continua a girare. Dentro ci vanno anche le cose che in
## partita nascono dopo: un avversario col suo contorno e la targhetta, il dardo, le
## scintille, il lampo dello sparo. Tutto si disegna con la luce e l'ambiente
## dell'arena, così gli shader escono già nella variante che userà la partita.
func _scalda_l_arena(arena: Node) -> void:
	var occhio := Camera3D.new()
	occhio.projection = Camera3D.PROJECTION_ORTHOGONAL
	occhio.size = 110.0  # l'arena intera, 80 × 80 dal 06/10/2026, col suo bordo
	occhio.far = 200.0
	arena.add_child(occhio)
	occhio.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD),
			Vector3(0.0, 80.0, 0.0))
	occhio.current = true

	var comparsa := Corpo.crea("QUARZO")
	arena.add_child(comparsa)
	comparsa.contorni(Color(0.03, 0.03, 0.06), Color(Avversario.ALONI[0]["colore"]),
			Avversario.SPESSORE_FILO)
	# E la sagoma del RADAR (tappa 11, blocco B), l'unico shader nuovo dei potenziamenti:
	# il velo del FANTASMA è lo shader del contorno, già qui sopra.
	comparsa.radar(true, Potenziamenti.TIPI["radar"]["colore"])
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

	# Il primo fotogramma: dardo, scintille e lampo dello sparo, due volte — davanti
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
		giocatore.corpo().scalda(camera)
	await get_tree().process_frame
	await get_tree().process_frame

	var fatti := 0
	for chiave in gruppi:
		for pezzo in gruppi[chiave]:
			(pezzo as GeometryInstance3D).visible = true
		await get_tree().process_frame
		for pezzo in gruppi[chiave]:
			(pezzo as GeometryInstance3D).visible = false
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
		_attesa.text = "ENTRI APPENA L'ARENA È PRONTA · %d%%" % percento
	else:
		_attesa.text = "PREPARO L'ARENA · %d%%" % percento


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
		if Aspetto.scelta() > 0:
			_riga_versione.text += " · %s" % Aspetto.nome().to_lower()
