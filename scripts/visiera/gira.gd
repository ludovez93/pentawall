class_name GiraTelefono
extends CanvasLayer

## **Gira il telefono**: il gioco sta solo in orizzontale, e nel browser il telefono si può tenere in piedi. Allora si vede
## la Home girata di lato (girando il telefono il casco si raddrizza), non si tocca niente di quello che c'è sotto, e una
## partita in corso si mette in pausa da sola. Sta sopra a tutto, una volta sola, per tutte le scene (`accendi`).

const NOME := "GiraTelefono"

var _tela: Control
## La Home girata di un quarto: il muro e il casco. Nasce la prima volta che serve.
var _palco: Control
var _muro: TextureRect
var _casco: CascoVisiera


## Da chiamare quando il gioco si apre: se c'è già, non ne nasce un altro.
static func accendi(albero: SceneTree) -> void:
	if albero.root.get_node_or_null(NOME) == null:
		var strato := GiraTelefono.new()
		strato.name = NOME
		albero.root.add_child.call_deferred(strato)


static func in_piedi(schermo: Vector2) -> bool:
	return schermo.y > schermo.x


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_STOP
	_tela.draw.connect(_disegna)
	add_child(_tela)


func _ready() -> void:
	get_viewport().size_changed.connect(_guarda)
	_guarda()


func _guarda() -> void:
	var schermo := get_viewport().get_visible_rect().size
	visible = in_piedi(schermo)
	if not visible:
		return
	if _palco == null:
		_palco = Control.new()
		_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_palco.rotation = PI * 0.5
		add_child(_palco)
		move_child(_palco, 0)
		_muro = TextureRect.new()
		_muro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_muro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_palco.add_child(_muro)
		_casco = CascoVisiera.new()
		_palco.add_child(_casco)
	_palco.position = Vector2(schermo.x, 0.0)
	_muro.size = Vector2(schermo.y, schermo.x)
	_muro.texture = Visiera.della_mappa("stanza", Arena.mappa)
	_casco.unita(schermo.x / Visiera.ALTO)
	_casco.mostra(Arena.mappa)
	_tela.queue_redraw()


## A ogni fotogramma finché è in piedi: la partita può cominciare, o tornare in campo, mentre il telefono è così.
func _process(_delta: float) -> void:
	if visible and not get_tree().paused:
		var scena := get_tree().current_scene
		if scena is Arena:
			(scena as Arena).comandi().metti_in_pausa()


func _disegna() -> void:
	var p := Penna.new(_tela, _tela.size.x / Visiera.ALTO)
	_segno(p, 48, 520)
	p.scritta("GIRA IL", 48, 674, 38, Visiera.S_TITOLO)
	p.scritta("TELEFONO", 48, 712, 38, Visiera.S_TITOLO)
	p.scritta("Si gioca con lo schermo in orizzontale.", 48, 742, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	p.posa()


## Il telefono in piedi che si sdraia: il disegno è largo 96, visto allo specchio.
func _segno(p: Penna, x: float, y: float) -> void:
	p.bordo(p.scatola(x + 58, y + 22, 30, 54, 6), Visiera.CONTORNO, 2.5)
	var sdraiato := p.scatola(x + 8, y + 52, 54, 30, 6)
	p.pieno(sdraiato, Color("17161a"))
	p.bordo(sdraiato, Visiera.ORO, 3.0)
	var arco := PackedVector2Array()
	for i in 9:
		var q := Vector2(46, 22).bezier_interpolate(Vector2(34, 22), Vector2(26, 29), Vector2(25, 41), i / 8.0)
		arco.append(p.punto(x + q.x, y + q.y))
	p.linea(arco, Visiera.BIANCO, 3.0)
	p.linea(PackedVector2Array([p.punto(x + 32, y + 35), p.punto(x + 25, y + 41), p.punto(x + 19, y + 34)]), Visiera.BIANCO, 3.0)
