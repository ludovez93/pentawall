class_name CascoVisiera
extends Control

## **Il casco a strati**: il casco con la visiera nera e, sommato sopra, il riflesso della mappa, che va avanti e
## indietro di tre punti. `mostra("paese")` sceglie la mappa; `spostato` lo porta a sinistra, in punti (187 nelle
## schermate a colonna larga); `materiale().set_shader_parameter("scoperto", 0.6)` è il caricamento.

## Misure dei due strati, in punti.
const CASCO := Vector2(384, 402)
const RIFLESSO := Rect2(57, 123, 312, 191)
const VA_E_VIENE := 3.0
const GIRO := 9.0

var spostato := 0.0:
	set(v):
		spostato = v
		disponi()
var _u := 1.0
var _casco: TextureRect
var _riflesso: TextureRect
var _tempo := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_casco = _strato()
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
	_casco.texture = Visiera.della_mappa("casco", mappa)
	_riflesso.texture = Visiera.della_mappa("riflesso", mappa)


func materiale() -> ShaderMaterial:
	return _riflesso.material


func unita(quanto: float) -> void:
	_u = quanto
	disponi()


func disponi() -> void:
	var via := Vector2(-spostato * _u, 0.0)
	_casco.position = via
	_casco.size = CASCO * _u
	_riflesso.position = via + RIFLESSO.position * _u
	_riflesso.size = RIFLESSO.size * _u


func _process(delta: float) -> void:
	_tempo += delta
	materiale().set_shader_parameter("scorre", VA_E_VIENE / RIFLESSO.size.x * sin(_tempo * TAU / GIRO))
