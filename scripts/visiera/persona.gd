class_name VisieraPersona
extends SchermataVisiera

## **Un personaggio a figura intera** (2/01/2027, tappa 29, lavoro 8): si gira col dito e si sceglie. Ci si arriva toccandone uno fra i
## `VisieraPersonaggi`, e da qui si torna lì.
##
## È il corpo vero del gioco (`Corpo`), in un mondo suo con la luce di sempre. **Nasce quando la schermata si apre e sparisce quando si chiude**, coi suoi
## disegni: in partita non ne resta niente (`Umano.tieni_solo`). La pelle è una copia sua: quella di tutti, coi castelli, prende il sole della mappa.

signal chiusa
signal scelto(chi: String)

const X := 440.0
const X1 := 812.0
## Dove sta il corpo, in punti del disegno: fra il bordo della fascia sicura e la colonna.
const POSTO := Rect2(62, 8, 360, 388)
## La camera: quanti metri stanno in altezza, a che quota guarda, e da quanto lontano. Ci stanno le ali di CORVO e le corna di TORO.
const METRI := 2.36
const A_META := 1.02
const LONTANA := 7.0
## Appena arrivato si vede di tre quarti; poi lo gira il dito: da un bordo all'altro del suo posto fa un giro.
const DI_TRE_QUARTI := 0.55
## Un angolo di nessuna mappa: coi piedi sullo zero avrebbe cercato i gradini del castello.
const ALTROVE := Vector3(0, 500, 0)
## Quanti pixel veri in altezza al massimo: sull'iPhone 17 Pro sono 1164, su uno schermo più fitto non serve di più.
const PIU_FITTO := 1300

var _chi := "TU"
var _nome := ""
var _riga := ""
var _vista: SubViewport = null
var _corpo: Corpo = null
var _pelli: Array[ShaderMaterial] = []
var _giostra: Node3D
var _tela_corpo := TextureRect.new()
var _dito := Control.new()
var _scegli: BottoneVisiera


func _init() -> void:
	super()
	_tela_corpo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tela_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tela_corpo)
	_dito.gui_input.connect(_gira)
	add_child(_dito)
	posa_l_indietro().pressed.connect(func() -> void: chiusa.emit())
	_scegli = posa(BottoneVisiera.oro("SCEGLI"), X, 299, X1 - X, 82)
	_scegli.pressed.connect(func() -> void:
		scelto.emit(_chi)
		_come_sta())


## `chi` è il nome del corpo (`Corpo.PERSONAGGI`), `nome` e `riga` come si legge.
func prepara(mappa: String, chi: String, nome: String, riga: String) -> void:
	muro = Visiera.della_mappa("stanza", mappa)
	_ferma_il_muro()
	_chi = chi
	_nome = nome
	_riga = riga
	_come_sta()
	_metti_in_scena()


## Chi si vede adesso.
func chi() -> String:
	return _chi


func _come_sta() -> void:
	_scegli.visible = Preferenze.personaggio() != _chi
	ridisegna()


func chiudi() -> void:
	super()
	_togli_di_scena()
	Umano.tieni_solo(Arena.corpi_in_campo(Arena.mappa))


# ------------------------------------------------------------------ il corpo

## Prima il corpo e poi le sue pelli: al contrario il motore le cerca ancora, e scrive quattro errori.
func _togli_di_scena() -> void:
	if _vista == null:
		return
	_tela_corpo.texture = null
	_vista.free()
	_vista = null
	_corpo = null
	_pelli.clear()


## **Il primo personaggio guardato fermava il menù per un terzo di secondo** (n. 19): qui il corpo ha una luce tutta sua, e i suoi programmi si compilavano
## in quel momento. Si compilano una volta per pagina dietro la Home, disegnandone uno che non si vede. Lo shader si tiene, o morirebbe con lui.
static var _gia_caldo: Shader = null
static func scalda(da: Node) -> void:
	if _gia_caldo != null:
		return
	_gia_caldo = load(Umano.UMANI + "umano.gdshader")
	var prova := VisieraPersona.new()
	prova.visible = false
	da.add_child(prova)
	prova._metti_in_scena()
	for i in 2:
		await da.get_tree().process_frame
		if not is_instance_valid(prova) or not prova.is_inside_tree():
			return
	prova._togli_di_scena()
	prova.queue_free()


func _metti_in_scena() -> void:
	_togli_di_scena()
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	_vista.transparent_bg = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vista)
	_tela_corpo.texture = _vista.get_texture()
	_giostra = Node3D.new()
	_giostra.position = ALTROVE
	_giostra.rotation.y = DI_TRE_QUARTI
	_vista.add_child(_giostra)
	var ambiente := Environment.new()
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.90, 0.94, 1.0)
	ambiente.ambient_light_energy = 0.87
	var mondo := WorldEnvironment.new()
	mondo.environment = ambiente
	_vista.add_child(mondo)
	# La luce gira con chi guarda: la schiena si vede come la faccia.
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.95, 0.86)
	sole.light_energy = 0.46
	sole.rotation_degrees = Vector3(-48.0, 180.0 - 38.0, 0.0)
	_giostra.add_child(sole)
	var occhio := Camera3D.new()
	# Il corpo guarda verso −Z: la camera gli sta davanti, e guarda lui.
	occhio.position = Vector3(0.0, A_META, -LONTANA)
	occhio.rotation.y = PI
	occhio.fov = rad_to_deg(2.0 * atan(METRI * 0.5 / LONTANA))
	occhio.near = 1.0
	occhio.far = 20.0
	_giostra.add_child(occhio)
	_corpo = Corpo.crea(Corpo.STELLA if _chi == "TU" else _chi, true)
	_corpo.position = ALTROVE
	_vista.add_child(_corpo)
	Aspetto.ombra(_corpo)
	for pezzo in _corpo._pezzi_di_pelle():
		var suo := "TU" if _corpo._e_blaster(pezzo) else _chi
		var pelle := ShaderMaterial.new()
		pelle.shader = load(Umano.UMANI + "umano.gdshader")
		pelle.set_shader_parameter(&"pelle", Umano._leggi(Umano._fotografia(suo)))
		pelle.set_shader_parameter(&"cielo", Umano._leggi(Umano.UMANI + "riflesso.png"))
		pezzo.set_surface_override_material(0, pelle)
		_pelli.append(pelle)
	_disponi()


func _gira(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and evento.button_mask & MOUSE_BUTTON_MASK_LEFT and _vista != null:
		_giostra.rotation.y -= evento.relative.x / maxf(_dito.size.x, 1.0) * TAU


## Quanto è girato, da fuori.
func girato() -> float:
	return _giostra.rotation.y


func _disponi() -> void:
	super()
	if not _si_dispone():
		return
	# Su uno schermo più stretto la colonna viene a sinistra e il corpo la segue: si sovrappone solo coi margini vuoti.
	var x := maxf(POSTO.position.x + scarto(), -12.0) + _colonna_dx
	_tela_corpo.position = Vector2(x, POSTO.position.y) * _u
	_tela_corpo.size = POSTO.size * _u
	_tela_corpo.modulate.a = _colonna_alfa
	_dito.position = _tela_corpo.position
	_dito.size = _tela_corpo.size
	if _vista != null:
		# Ai pixel veri dello schermo: la tela del gioco è alta 720 e si stira.
		var fitto := minf(get_viewport().get_screen_transform().get_scale().y, PIU_FITTO / maxf(_tela_corpo.size.y, 1.0))
		_vista.size = Vector2i(_tela_corpo.size * fitto)


func _a_ogni_fotogramma(delta: float) -> void:
	if _corpo != null:
		_corpo.aggiorna(Vector3.ZERO, true, 0.0, delta)


# ------------------------------------------------------------------ le scritte

func _disegna(p: Penna) -> void:
	var larga := p.scritta(_nome.to_upper(), X, 130, 43, Visiera.S_TITOLO)
	p.righe(X, X + larga, 139)
	p.scritta(_riga, X, 168, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	p.a_capo("È solo l’aspetto: corre, tira e si fa colpire come tutti gli altri. A squadre hai sempre la divisa blu.", X, 205, X1 - X, 13.5,
			Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	p.scritta("Giralo col dito.", X, 262, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	if not _scegli.visible:
		SegniVisiera.stella(p, X, 318, 30, Visiera.ORO)
		p.scritta("Sei tu", X + 40, 342, 26, Visiera.S_SCELTA, Visiera.ORO)
		if _chi != "TU":
			p.scritta("Fra gli avversari, il suo posto lo prende Stella.", X, 376, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
