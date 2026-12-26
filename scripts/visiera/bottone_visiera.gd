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
## La freccia «indietro»: sta sempre nello stesso punto dello schermo e si disegna da sé (`SchermataVisiera.posa_l_indietro`).
var indietro := false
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
	if indietro:
		var q := Penna.new(self, _u)
		q.tondo(22, 22, 19, Color(Visiera.GOMMA, 0.72))
		SegniVisiera.indietro(q, 0, 0, tinta())
		q.posa()
		return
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
		d_oro_su(p, mio, giu)
	p.scritta(scritta, size.x * 0.5 / _u, size.y * 0.5 / _u + corpo * 0.36, corpo,
			Visiera.S_TITOLO if d_oro else Visiera.S_NOME, Visiera.SULL_ORO if d_oro else Visiera.BIANCO, Penna.CENTRO)
	p.posa()


## La sagoma d'oro con la gomma nera attorno, dentro `mio` (in punti dello schermo). `giu`: si stringe sotto il dito.
static func d_oro_su(p: Penna, mio: Rect2, giu := false) -> void:
	var forma := Visiera.sagoma(mio)
	var grosso := minf(minf(mio.size.x / p.u / Visiera.RIQUADRO.x, mio.size.y / p.u / Visiera.RIQUADRO.y), 1.0)
	p.pieno(p.allargata(forma, 5.5 * grosso), Visiera.ORO)
	p.pieno(p.allargata(forma, 3.5 * grosso), Visiera.GOMMA)
	if giu:
		forma = p.allargata(forma, -3.0)
	# L'oro sfuma dall'alto al basso, coi due riflessi obliqui.
	p.pieno(forma, Color("ffcf42"), Color("faaa08"))
	for lampo: Array in [[300.0, 328.0], [338.0, 346.0]]:
		var k := mio.size / Visiera.RIQUADRO
		var striscia := PackedVector2Array()
		for q: Vector2 in [Vector2(lampo[0], -4), Vector2(lampo[1], -4), Vector2(lampo[1] - 32.0, 86), Vector2(lampo[0] - 32.0, 86)]:
			striscia.append(mio.position + q * k)
		for pezzo in Geometry2D.intersect_polygons(forma, striscia):
			p.pieno(pezzo, Color(1, 1, 1, 0.20))
