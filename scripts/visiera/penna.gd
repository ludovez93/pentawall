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


## Una forma piena coi bordi lisci.
func pieno(forma: PackedVector2Array, colore: Color) -> void:
	tela.draw_colored_polygon(forma, _tinta(colore))
	if colore.a >= 0.99:
		bordo(forma, colore, 1.0)


## Il contorno di una forma chiusa, spesso quanto si dice.
func bordo(forma: PackedVector2Array, colore: Color, spesso: float) -> void:
	var giro := forma.duplicate()
	giro.append(forma[0])
	giro.append(forma[1])
	tela.draw_polyline(giro, _tinta(colore), spesso * u, true)


func tondo(x: float, y: float, r: float, colore: Color) -> void:
	tela.draw_circle(punto(x, y), r * u, _tinta(colore), true, -1.0, true)


func anello(x: float, y: float, r: float, colore: Color, spesso: float, da := 0.0, a := TAU) -> void:
	tela.draw_arc(punto(x, y), r * u, da, a, 64, _tinta(colore), spesso * u, true)


## La visiera piccola: una tacca di energia, piena o vuota.
func tacca(x: float, y: float, w: float, h: float, piena: bool, colore := Visiera.ORO) -> void:
	var forma := Visiera.sagoma(riquadro(x, y, w, h))
	tela.draw_colored_polygon(forma, _tinta(colore if piena else Color(Visiera.GOMMA, 0.55)))
	bordo(forma, Visiera.GOMMA if piena else Color("d8d6d0"), 1.5)
