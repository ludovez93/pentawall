class_name BottoneVisiera
extends Button

## **Il bottone della Visiera**: `BottoneVisiera.oro("GIOCA", 41)` è l'azione prima, uno per schermata;
## `BottoneVisiera.contorno("Esci")` sono tutte le altre. Il posto lo dà la schermata, in punti
## (`SchermataVisiera.posa`). Toccato, quello d'oro si stringe dentro la gomma nera.

var scritta := ""
var corpo := 17.0
var d_oro := false
## Il posto in punti del disegno, e se segue il bordo destro: li usa `SchermataVisiera`.
var posto := Rect2()
var _u := 1.0


static func oro(testo: String, corpo_ := 41.0) -> BottoneVisiera:
	return _nuovo(testo, corpo_, true)


static func contorno(testo: String, corpo_ := 17.0) -> BottoneVisiera:
	return _nuovo(testo, corpo_, false)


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
	var p := Penna.new(self, _u)
	var giu := button_pressed or get_draw_mode() == DRAW_PRESSED
	var mio := Rect2(Vector2.ZERO, size)
	var forma := Visiera.sagoma(mio)
	if not d_oro:
		p.tela.draw_colored_polygon(forma, Color(Visiera.GOMMA, 0.75 if giu else 0.42))
		p.bordo(forma, Visiera.BIANCO if giu else Visiera.CONTORNO, 2.0)
	else:
		var grosso := minf(minf(size.x / _u / Visiera.RIQUADRO.x, size.y / _u / Visiera.RIQUADRO.y), 1.0)
		_allargata(p, forma, 5.5 * grosso, Visiera.ORO)
		_allargata(p, forma, 3.5 * grosso, Visiera.GOMMA)
		if giu:
			forma = Visiera.sagoma(mio.grow(-3.0 * _u))
		_sfumato(forma)
	var vero := p.corpo_vero(corpo)
	var stile := Visiera.S_TITOLO if d_oro else Visiera.S_NOME
	var font := Visiera.carattere(stile, vero)
	var larga := font.get_string_size(scritta, HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x
	draw_string(font, Vector2((size.x - larga) * 0.5, size.y * 0.5 + float(vero) * 0.36), scritta,
			HORIZONTAL_ALIGNMENT_LEFT, -1, vero, Visiera.SULL_ORO if d_oro else Visiera.BIANCO)


func _allargata(p: Penna, forma: PackedVector2Array, di: float, colore: Color) -> void:
	for pezzo in Geometry2D.offset_polygon(forma, di * _u, Geometry2D.JOIN_ROUND):
		p.pieno(pezzo, colore)


## L'oro che sfuma dall'alto al basso, coi due riflessi obliqui.
func _sfumato(forma: PackedVector2Array) -> void:
	var tre := [Color("ffcf4a"), Visiera.ORO, Color("f2a60a")]
	for meta in 2:
		var fascia := PackedVector2Array([Vector2(-9, size.y * 0.5 * meta), Vector2(size.x + 9, size.y * 0.5 * meta),
				Vector2(size.x + 9, size.y * 0.5 * (meta + 1)), Vector2(-9, size.y * 0.5 * (meta + 1))])
		for pezzo in Geometry2D.intersect_polygons(forma, fascia):
			var tinte := PackedColorArray()
			for q in pezzo:
				tinte.append((tre[meta] as Color).lerp(tre[meta + 1], clampf(q.y / (size.y * 0.5) - meta, 0.0, 1.0)))
			draw_polygon(pezzo, tinte)
	for lampo in [[300.0, 328.0], [338.0, 346.0]]:
		var k := size / Visiera.RIQUADRO
		var striscia := PackedVector2Array([Vector2(lampo[0], -4) * k, Vector2(lampo[1], -4) * k,
				Vector2(lampo[1] - 32.0, 86) * k, Vector2(lampo[0] - 32.0, 86) * k])
		for pezzo in Geometry2D.intersect_polygons(forma, striscia):
			draw_colored_polygon(pezzo, Color(1, 1, 1, 0.20))
