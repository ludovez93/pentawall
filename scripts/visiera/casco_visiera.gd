class_name CascoVisiera
extends Control

## **Il casco a strati**: il casco con la visiera nera e, sommato sopra, il riflesso della mappa, che va avanti e
## indietro di tre punti. `mostra("paese")` sceglie la mappa; `spostato` lo porta a sinistra, in punti (187 nelle
## schermate a colonna larga); `materiale().set_shader_parameter("scoperto", 0.6)` è il caricamento.

## Misure dei due strati, in punti.
const CASCO := Vector2(384, 402)
const RIFLESSO := Rect2(57, 123, 312, 191)
const VA_E_VIENE := 3.0
## I caschi grandi degli altri, per «FUORI!»: l'immagine con la visiera nera, larga quanto dice, e il colore della
## lente. La visiera è la stessa di TU, nello stesso posto.
const GRANDI := {
	"TORO": {"immagine": "casco_grande_toro", "largo": 551.0, "lente": Vector3(1.0, 0.75, 0.31)},
	"BRACE": {"immagine": "casco_grande_brace", "largo": 382.0, "lente": Vector3(0.78, 0.60, 0.46)},
	"LAMPO": {"immagine": "casco_grande_lampo", "largo": 382.0, "lente": Vector3(0.80, 0.57, 0.95)},
	"QUARZO": {"immagine": "casco_grande_quarzo", "largo": 426.0, "lente": Vector3(0.92, 1.0, 0.80)},
	"NEBBIA": {"immagine": "casco_grande_nebbia", "largo": 465.0, "lente": Vector3(1.0, 0.52, 0.66)},
	# I quattro in più del castello grande (tappa 24): prima avevano il casco di chi gli presta il corpo.
	"CORVO": {"immagine": "casco_grande_corvo", "largo": 398.0, "lente": Vector3(1.0, 0.75, 0.31)},
	"GELO": {"immagine": "casco_grande_gelo", "largo": 382.0, "lente": Vector3(0.80, 0.92, 1.0)},
	"DUNA": {"immagine": "casco_grande_duna", "largo": 428.0, "lente": Vector3(0.80, 0.57, 0.95)},
	"MOSTO": {"immagine": "casco_grande_mosto", "largo": 504.0, "lente": Vector3(1.0, 0.52, 0.66)},
}
const GIRO := 9.0
## Quanto dura il cambio di mappa: il riflesso nuovo entra da destra, il casco sfuma.
const CAMBIO := 0.35

var spostato := 0.0:
	set(v):
		spostato = v
		disponi()
var _u := 1.0
var _largo := CASCO.x
var _casco: TextureRect
var _riflesso: TextureRect
## Il casco della mappa nuova, che sfuma sopra a quello di prima mentre si cambia.
var _nuovo: TextureRect
var _mappa := ""
var _cambio: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_casco = _strato()
	_nuovo = _strato()
	_nuovo.visible = false
	_riflesso = _strato()
	var pelle := ShaderMaterial.new()
	pelle.shader = load("res://scripts/visiera/riflesso.gdshader")
	pelle.set_shader_parameter("maschera", Visiera.immagine("maschera"))
	_riflesso.material = pelle


func _strato() -> TextureRect:
	var strato := TextureRect.new()
	strato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	strato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strato)
	return strato


func mostra(mappa: String) -> void:
	if _cambio != null:
		_cambio.kill()
		_cambio = null
	_mappa = mappa
	_nuovo.visible = false
	materiale().set_shader_parameter("passaggio", 0.0)
	_casco.texture = Visiera.della_mappa("casco", mappa)
	_riflesso.texture = Visiera.della_mappa("riflesso", mappa)


## Come `mostra`, ma si vede cambiare.
func passa_a(mappa: String) -> void:
	if mappa == _mappa:
		return
	mostra(_mappa)
	_mappa = mappa
	materiale().set_shader_parameter("seconda", Visiera.della_mappa("riflesso", mappa))
	_nuovo.texture = Visiera.della_mappa("casco", mappa)
	_nuovo.modulate.a = 0.0
	_nuovo.visible = true
	_cambio = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cambio.tween_method(func(t: float) -> void:
		materiale().set_shader_parameter("passaggio", t)
		_nuovo.modulate.a = t, 0.0, 1.0, CAMBIO)
	_cambio.tween_callback(func() -> void: mostra(mappa))


## La mappa che c'è nella visiera, o quella che ci sta arrivando.
func mappa_mostrata() -> String:
	return _mappa


## Il casco grande di un altro, con la mappa dove lo si è incontrato. Falso se quel casco non c'è.
func mostra_di(chi: String, mappa: String) -> bool:
	if not GRANDI.has(chi):
		return false
	_casco.texture = Visiera.immagine(GRANDI[chi]["immagine"])
	_riflesso.texture = Visiera.della_mappa("riflesso", mappa)
	_largo = GRANDI[chi]["largo"]
	materiale().set_shader_parameter("tinta", GRANDI[chi]["lente"])
	disponi()
	return true


func materiale() -> ShaderMaterial:
	return _riflesso.material


func unita(quanto: float) -> void:
	_u = quanto
	disponi()


func disponi() -> void:
	var via := Vector2(-spostato * _u, 0.0)
	_casco.position = via
	_casco.size = Vector2(_largo, CASCO.y) * _u
	_nuovo.position = via
	_nuovo.size = CASCO * _u
	_riflesso.position = via + RIFLESSO.position * _u
	_riflesso.size = RIFLESSO.size * _u


## Il va e vieni si conta dall'orologio, non da quando è nato: passando da una schermata all'altra, che hanno un
## casco ciascuna, il riflesso non salta.
func _process(_delta: float) -> void:
	if is_visible_in_tree():
		materiale().set_shader_parameter("scorre", VA_E_VIENE / RIFLESSO.size.x * sin(Time.get_ticks_msec() * 0.001 * TAU / GIRO))
