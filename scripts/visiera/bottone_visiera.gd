class_name BottoneVisiera
extends Button

## **Il bottone della Visiera**: `BottoneVisiera.oro("GIOCA", 41)` è l'azione prima, uno per schermata;
## `BottoneVisiera.contorno("Esci")` sono tutte le altre. Il posto lo dà la schermata, in punti
## (`SchermataVisiera.posa`). Toccato, quello d'oro si stringe dentro la gomma nera.

var scritta := ""
var corpo := 17.0
var d_oro := false
## Un'area e basta: il segno o la parola li disegna la schermata, che per il colore chiede a `tinta`.
var nudo := false
## Sta sul casco e non sulla colonna: su uno schermo stretto si sposta con lui.
var sul_casco := false
## Il posto in punti del disegno, e se segue il bordo destro: li usa `SchermataVisiera`.
var posto := Rect2()
var _u := 1.0


static func oro(testo: String, corpo_ := 41.0) -> BottoneVisiera:
	return _nuovo(testo, corpo_, true)


static func contorno(testo: String, corpo_ := 17.0) -> BottoneVisiera:
	return _nuovo(testo, corpo_, false)


## Un'area da toccare senza niente dentro. Il nome serve ai collaudi e al pilota.
static func area(nome: String) -> BottoneVisiera:
	var b := _nuovo(nome, 0.0, false)
	b.nudo = true
	return b


## Il colore di quello che ci sta sopra: oro finché il dito è giù.
func tinta(di_solito := Visiera.BIANCO) -> Color:
	return Visiera.ORO if is_pressed() else di_solito


static func _nuovo(testo: String, corpo_: float, oro_: bool) -> BottoneVisiera:
	var b := BottoneVisiera.new()
	b.scritta = testo
	b.corpo = corpo_
	b.d_oro = oro_
	b.set_meta("nome", testo)
	b.focus_mode = Control.FOCUS_NONE
	for stato in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	return b


## Dove sta, sullo schermo vero.
func metti(dove: Rect2, unita: float) -> void:
	_u = unita
	position = dove.position
	size = dove.size
	queue_redraw()


func _draw() -> void:
	if nudo:
		return
	var p := Penna.new(self, _u)
	var giu := button_pressed or get_draw_mode() == DRAW_PRESSED
	var mio := Rect2(Vector2.ZERO, size)
	var forma := Visiera.sagoma(mio)
	if not d_oro:
		p.pieno(forma, Color(Visiera.GOMMA, 0.75 if giu else 0.42))
		p.bordo(forma, Visiera.BIANCO if giu else Visiera.CONTORNO, 2.0)
	else:
		var grosso := minf(minf(size.x / _u / Visiera.RIQUADRO.x, size.y / _u / Visiera.RIQUADRO.y), 1.0)
		p.pieno(p.allargata(forma, 5.5 * grosso), Visiera.ORO)
		p.pieno(p.allargata(forma, 3.5 * grosso), Visiera.GOMMA)
		if giu:
			forma = p.allargata(forma, -3.0)
		# L'oro sfuma dall'alto al basso, coi due riflessi obliqui.
		p.pieno(forma, Color("ffcf42"), Color("faaa08"))
		_riflessi(p, forma)
	p.scritta(scritta, size.x * 0.5 / _u, size.y * 0.5 / _u + corpo * 0.36, corpo,
			Visiera.S_TITOLO if d_oro else Visiera.S_NOME, Visiera.SULL_ORO if d_oro else Visiera.BIANCO, Penna.CENTRO)
	p.posa()


func _riflessi(p: Penna, forma: PackedVector2Array) -> void:
	for lampo in [[300.0, 328.0], [338.0, 346.0]]:
		var k := size / Visiera.RIQUADRO
		var striscia := PackedVector2Array([Vector2(lampo[0], -4) * k, Vector2(lampo[1], -4) * k,
				Vector2(lampo[1] - 32.0, 86) * k, Vector2(lampo[0] - 32.0, 86) * k])
		for pezzo in Geometry2D.intersect_polygons(forma, striscia):
			p.pieno(pezzo, Color(1, 1, 1, 0.20))
