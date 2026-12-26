class_name Penna
extends RefCounted

## **La penna della Visiera**: disegna su un Control, dentro la sua `_draw`, con le misure in punti di
## `misure-A.md`. Si fa una volta per disegno: `var p := Penna.new(self, unita, spostamento)`.
## `spostamento` sono i punti da aggiungere a ogni x, per tenere una colonna attaccata al bordo destro.

const SINISTRA := -1
const CENTRO := 0
const DESTRA := 1

var tela: CanvasItem
var u := 1.0
var dx := 0.0
## Quanto si vede tutto quello che si disegna da qui in poi: serve alle entrate e alle uscite.
var alfa := 1.0


func _init(su: CanvasItem, unita: float, spostamento := 0.0) -> void:
	tela = su
	u = unita
	dx = spostamento


func punto(x: float, y: float) -> Vector2:
	return Vector2((x + dx) * u, y * u)


func riquadro(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(punto(x, y), Vector2(w, h) * u)


func _tinta(colore: Color) -> Color:
	return Color(colore, colore.a * alfa)


# ------------------------------------------------------------------ scritte

func corpo_vero(corpo: float) -> int:
	return maxi(int(round(corpo * u)), 1)


## Quanto è larga una scritta, in punti.
func larga(testo: String, corpo: float, stile: Dictionary) -> float:
	var vero := corpo_vero(corpo)
	return Visiera.carattere(stile, vero).get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x / u


## Una scritta: `x` è il suo bordo sinistro, il suo centro o il suo bordo destro secondo `lato`, `base` la
## riga su cui si posa. `ombra` è per quelle che stanno sulla scena nuda. Rende la larghezza, in punti.
func scritta(testo: String, x: float, base: float, corpo: float, stile: Dictionary, colore := Visiera.BIANCO,
		lato := SINISTRA, ombra := false) -> float:
	var vero := corpo_vero(corpo)
	var font := Visiera.carattere(stile, vero)
	var w := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x
	var dove := punto(x, base) - Vector2(w * (float(lato) + 1.0) * 0.5, 0.0)
	_posa(font, dove, testo, vero, colore, ombra)
	return w / u


## Come sopra per un numero che cambia: ogni cifra in una casella larga uguale, così non balla.
func cifre(testo: String, x: float, base: float, corpo: float, stile: Dictionary, colore := Visiera.BIANCO,
		lato := SINISTRA, ombra := false) -> float:
	var vero := corpo_vero(corpo)
	var font := Visiera.carattere(stile, vero)
	var casella := 0.0
	for c in 10:
		casella = maxf(casella, font.get_string_size(str(c), HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x)
	var larghe := PackedFloat32Array()
	var tutto := 0.0
	for c in testo:
		larghe.append(casella if c.is_valid_int() else font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x)
		tutto += larghe[-1]
	var dove := punto(x, base) - Vector2(tutto * (float(lato) + 1.0) * 0.5, 0.0)
	for i in testo.length():
		var suo := font.get_string_size(testo[i], HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x
		_posa(font, dove + Vector2((larghe[i] - suo) * 0.5, 0.0), testo[i], vero, colore, ombra)
		dove.x += larghe[i]
	return tutto / u


func _posa(font: Font, dove: Vector2, testo: String, vero: int, colore: Color, ombra: bool) -> void:
	if ombra:
		# L'ombra stretta del disegno: due aloni neri, uno addosso alle lettere e uno largo e leggero.
		tela.draw_string_outline(font, dove, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero,
				int(round(8.0 * u)), _tinta(Color(0, 0, 0, 0.16)))
		tela.draw_string_outline(font, dove, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero,
				int(round(3.0 * u)), _tinta(Color(0, 0, 0, 0.55)))
	tela.draw_string(font, dove, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero, _tinta(colore))


# ------------------------------------------------------------------ forme

## **La doppia riga**, il segno di tutto: da `x0` a `x1`, la prima comincia a `y`.
func righe(x0: float, x1: float, y: float, colore := Visiera.ORO, spessa := 2.0) -> void:
	if x1 <= x0:
		return
	tela.draw_rect(riquadro(x0, y, x1 - x0, spessa), _tinta(colore))
	tela.draw_rect(riquadro(x0, y + spessa * 2.0, x1 - x0, spessa), _tinta(colore))


## Una forma piena coi bordi lisci. `fino`: se c'è, il colore sfuma dall'alto (`colore`) al basso (`fino`).
## Il motore non liscia i poligoni con questo modo di disegnare: attorno alla forma si mette un pelo largo un
## punto vero dello schermo, che sfuma nel niente.
func pieno(forma: PackedVector2Array, colore: Color, fino := Color.TRANSPARENT) -> void:
	var n := forma.size()
	var normali := _normali(forma)
	var pelo := _pelo()
	var alto := INF
	var basso := -INF
	for q in forma:
		alto = minf(alto, q.y)
		basso = maxf(basso, q.y)
	var punti := PackedVector2Array()
	var tinte := PackedColorArray()
	for giro in 2:
		for i in n:
			punti.append(forma[i] + normali[i] * pelo * (float(giro) * 2.0 - 1.0))
			var t := colore if fino.a <= 0.0 else colore.lerp(fino, (forma[i].y - alto) / maxf(basso - alto, 0.001))
			tinte.append(Color(t, t.a * alfa * (1.0 - giro)))
	var facce := Geometry2D.triangulate_polygon(forma)
	facce.append_array(_fascia(n, 0, n))
	RenderingServer.canvas_item_add_triangle_array(tela.get_canvas_item(), facce, punti, tinte)


## Il contorno di una forma chiusa, spesso quanto si dice, a cavallo del suo bordo.
func bordo(forma: PackedVector2Array, colore: Color, spesso: float) -> void:
	var n := forma.size()
	var normali := _normali(forma)
	var pelo := _pelo()
	var mezzo := maxf(spesso * u * 0.5, pelo)
	var punti := PackedVector2Array()
	var tinte := PackedColorArray()
	for giro: Array in [[-mezzo - pelo, 0.0], [-mezzo + pelo, 1.0], [mezzo - pelo, 1.0], [mezzo + pelo, 0.0]]:
		for i in n:
			punti.append(forma[i] + normali[i] * float(giro[0]))
			tinte.append(Color(colore, colore.a * alfa * float(giro[1])))
	var facce := PackedInt32Array()
	for k in 3:
		facce.append_array(_fascia(n, n * k, n * (k + 1)))
	RenderingServer.canvas_item_add_triangle_array(tela.get_canvas_item(), facce, punti, tinte)


## La stessa forma, più larga di `quanto` punti da ogni parte.
func allargata(forma: PackedVector2Array, quanto: float) -> PackedVector2Array:
	var normali := _normali(forma)
	var fuori := PackedVector2Array()
	for i in forma.size():
		fuori.append(forma[i] + normali[i] * quanto * u)
	return fuori


## Mezzo punto vero dello schermo, nelle misure della tela.
func _pelo() -> float:
	var scala := 1.0
	if tela.is_inside_tree():
		scala = tela.get_viewport().get_final_transform().get_scale().y
	return 0.55 / maxf(scala, 0.1)


## I triangoli fra due giri di `n` punti.
static func _fascia(n: int, da: int, a: int) -> PackedInt32Array:
	var facce := PackedInt32Array()
	for i in n:
		var j := (i + 1) % n
		facce.append_array([da + i, da + j, a + i, da + j, a + j, a + i])
	return facce


## Da che parte è fuori, punto per punto.
static func _normali(forma: PackedVector2Array) -> PackedVector2Array:
	var n := forma.size()
	var area := 0.0
	for i in n:
		area += forma[i].cross(forma[(i + 1) % n])
	var segno := 1.0 if area > 0.0 else -1.0
	var fuori := PackedVector2Array()
	for i in n:
		var lungo := (forma[(i + 1) % n] - forma[(i + n - 1) % n]).normalized()
		fuori.append(Vector2(lungo.y, -lungo.x) * segno)
	return fuori


func tondo(x: float, y: float, r: float, colore: Color) -> void:
	tela.draw_circle(punto(x, y), r * u, _tinta(colore), true, -1.0, true)


func anello(x: float, y: float, r: float, colore: Color, spesso: float, da := 0.0, a := TAU) -> void:
	tela.draw_arc(punto(x, y), r * u, da, a, 64, _tinta(colore), spesso * u, true)


## La visiera piccola: una tacca di energia, piena o vuota.
func tacca(x: float, y: float, w: float, h: float, piena: bool, colore := Visiera.ORO) -> void:
	var forma := Visiera.sagoma(riquadro(x, y, w, h))
	pieno(forma, colore if piena else Color(Visiera.GOMMA, 0.55))
	bordo(forma, Visiera.GOMMA if piena else Color("d8d6d0"), 1.5)
