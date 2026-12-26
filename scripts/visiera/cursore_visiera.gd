class_name CursoreVisiera
extends Control

## **Il cursore della Visiera**: meno, la doppia riga con la manopola, più. Il valore va da 0 a 1. Si trascina la
## manopola, si tocca la riga dove la si vuole, o si va di un decimo coi due segni. `cambia` parla a ogni
## spostamento, `lasciato` quando il dito si alza: è lì che si salva.

signal cambia(valore: float)
signal lasciato(valore: float)

const ALTO := 48.0
## L'area da toccare esce di tanto dal disegno, ai due lati.
const MARGINE := 12.0
const SEGNO := 44.0
const RAGGIO := 17.0
const PASSO := 0.1

var posto := Rect2()
var nome := ""
var valore := 0.0:
	set(v):
		valore = clampf(v, 0.0, 1.0)
		queue_redraw()
## Finché la schermata entra.
var sordo := false
## Un valore a cui la manopola si attacca passandoci vicino; meno di zero, nessuno.
var tacca := -1.0
var _segno: Callable
var _u := 1.0
## Quanto dista il dito dal centro della manopola mentre la tiene; NAN se non la tiene.
var _presa := NAN


## `segno`: chi disegna dentro la manopola, `SegniVisiera.nota` e gli altri.
static func nuovo(nome_: String, valore_: float, segno: Callable) -> CursoreVisiera:
	var c := CursoreVisiera.new()
	c.nome = nome_
	c.set_meta("nome", nome_)
	c.valore = valore_
	c._segno = segno
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


func metti(dove: Rect2, unita: float) -> void:
	_u = unita
	position = dove.position
	size = dove.size
	queue_redraw()


## Dove sta il centro della manopola, in punti, dal bordo sinistro dell'area.
func manopola() -> float:
	return _da() + (_a() - _da()) * valore


func _da() -> float:
	return MARGINE + 36.0


func _a() -> float:
	return size.x / _u - MARGINE - 35.0


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if evento.pressed and not sordo:
			_giu(evento.position.x / _u)
		elif not evento.pressed and not is_nan(_presa):
			_presa = NAN
			queue_redraw()
			lasciato.emit(valore)
	elif evento is InputEventMouseMotion and not is_nan(_presa):
		accept_event()
		_porta(evento.position.x / _u - _presa)


func _giu(x: float) -> void:
	if x < SEGNO or x > size.x / _u - SEGNO:
		# Al decimo seguente, da quella parte.
		var verso := -1.0 if x < SEGNO else 1.0
		var decimi := valore / PASSO
		var nuovo_ := (floorf(decimi + 1.0 + 0.001) if verso > 0.0 else ceilf(decimi - 1.0 - 0.001)) * PASSO
		if not is_equal_approx(clampf(nuovo_, 0.0, 1.0), valore):
			valore = nuovo_
			cambia.emit(valore)
			lasciato.emit(valore)
		return
	_presa = x - manopola()
	if absf(_presa) > SEGNO * 0.5:
		_presa = 0.0
		_porta(x)
	queue_redraw()


func _porta(x: float) -> void:
	var nuovo_ := clampf(snappedf((x - _da()) / (_a() - _da()), 0.01), 0.0, 1.0)
	if tacca >= 0.0 and absf(nuovo_ - tacca) < 0.025:
		nuovo_ = tacca
	if not is_equal_approx(nuovo_, valore):
		valore = nuovo_
		cambia.emit(valore)


func _draw() -> void:
	var p := Penna.new(self, _u, MARGINE)
	var w := size.x / _u - 2.0 * MARGINE
	var y := ALTO * 0.5
	p.linea(PackedVector2Array([p.punto(3, y), p.punto(18, y)]), Visiera.BIANCO, 3.0)
	p.linea(PackedVector2Array([p.punto(w - 18, y), p.punto(w - 3, y)]), Visiera.BIANCO, 3.0)
	p.linea(PackedVector2Array([p.punto(w - 10.5, y - 7.5), p.punto(w - 10.5, y + 7.5)]), Visiera.BIANCO, 3.0)
	var m := manopola() - MARGINE
	for riga in [-2.5, 2.5]:
		p.rettangolo(35, y + riga - 1.0, w - 69, 2, Visiera.CONTORNO)
		p.rettangolo(35, y + riga - 1.0, m - 35, 2, Visiera.ORO)
	p.tondo(m, y, RAGGIO + 1.5, Visiera.ORO)
	p.tondo(m, y, RAGGIO - 1.5, Color("2a2720") if not is_nan(_presa) else Color("17161a"))
	_segno.call(p, m, y, Visiera.BIANCO)
	p.posa()
