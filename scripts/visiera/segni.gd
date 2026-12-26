class_name SegniVisiera
extends RefCounted

## **I segni della Visiera**: il nome del gioco, le icone, le frecce. Tutti con la penna, senza immagini: vanno alla
## scheda nello stesso disegno del resto. I punti sono quelli delle pagine da cui vengono i disegni.

const STELLA := [Vector2(12, 1.8), Vector2(15, 8.4), Vector2(22.2, 9.2), Vector2(16.8, 14), Vector2(18.3, 21.1),
		Vector2(12, 17.5), Vector2(5.7, 21.1), Vector2(7.2, 14), Vector2(1.8, 9.2), Vector2(9, 8.4)]
## Curve: il primo punto, poi terne (due maniglie e l'arrivo) e punti soli per i tratti dritti.
const CASCO := [Vector2(2.6, 13.5), [Vector2(2, 6.5), Vector2(6.8, 2), Vector2(12.7, 2)],
		[Vector2(18.3, 2), Vector2(21.7, 5.3), Vector2(22.2, 9.8)], Vector2(22.8, 17.2),
		[Vector2(23, 20), Vector2(21.5, 22), Vector2(18.6, 22)], Vector2(9.3, 22),
		[Vector2(7.6, 22), Vector2(6.6, 21.3), Vector2(5.8, 20)], Vector2(3.6, 17),
		[Vector2(3, 16), Vector2(2.7, 14.8), Vector2(2.6, 13.5)]]
const VISIERINA := [Vector2(22.6, 9.3), Vector2(12.6, 8.8), [Vector2(10, 8.7), Vector2(8.6, 10), Vector2(8.6, 12)],
		[Vector2(8.6, 14), Vector2(10, 15.4), Vector2(12.5, 15.6)], Vector2(23, 16.2)]
const BANDIERA := [Vector2(4, 4), [Vector2(9, 1.5), Vector2(12.5, 6.5), Vector2(20.5, 4)], Vector2(17.5, 9), Vector2(20.5, 14),
		[Vector2(12.5, 16.5), Vector2(9, 11.5), Vector2(4, 14)]]
const PUNTA := [Vector2(5, -4.4), Vector2(8.5, -4.4), [Vector2(12.5, -4.4), Vector2(14, -2.4), Vector2(14, 0)],
		[Vector2(14, 2.4), Vector2(12.5, 4.4), Vector2(8.5, 4.4)], Vector2(5, 4.4)]


## I punti di un disegno: `dove` è la sua origine e `scala` quanto si ingrandisce, `gira` di quanto.
static func _su(p: Penna, forma: Array, dove: Vector2, scala := 1.0, gira := 0.0) -> PackedVector2Array:
	var punti := PackedVector2Array()
	var da := Vector2.ZERO
	for tratto: Variant in forma:
		if tratto is Vector2:
			punti.append(tratto)
			da = tratto
		else:
			for k in range(1, 9):
				punti.append(da.bezier_interpolate(tratto[0], tratto[1], tratto[2], k / 8.0))
			da = tratto[2]
	for i in punti.size():
		var q := dove + (punti[i] * scala).rotated(gira)
		punti[i] = p.punto(q.x, q.y)
	return punti


static func _tratti(p: Penna, quali: Array, dove: Vector2, scala: float, colore: Color, spessi: float) -> void:
	for t: Array in quali:
		p.linea(_su(p, t, dove, scala), colore, spessi * scala)


# ------------------------------------------------------------------ il nome

## Quanto è largo il nome del gioco con quel corpo, e poi il nome: «PENTA», due sbarre che pendono, «WALL».
static func marchio(p: Penna, x: float, base: float, corpo: float, colore := Visiera.BIANCO) -> float:
	var k := corpo / 30.0
	var nome := Visiera.nome()
	var x0 := x + p.scritta(nome.substr(0, Visiera.STACCO_DEL_NOME), x, base, corpo, Visiera.S_TITOLO, colore) + 5.0 * k
	for i in 2:
		var s := x0 + 6.0 * k * i
		p.pieno(_su(p, [Vector2(2.45, 0), Vector2(5.45, 0), Vector2(0.55, 31), Vector2(-2.45, 31)],
				Vector2(s, base - 26.5 * k), k), colore)
	return x0 + 15.0 * k + p.scritta(nome.substr(Visiera.STACCO_DEL_NOME), x0 + 15.0 * k, base, corpo, Visiera.S_TITOLO, colore) - x


# ------------------------------------------------------------------ i bottoni di segno

## Indietro, e le impostazioni: in un'area di 44 × 44 che comincia a `x`, `y`.
static func indietro(p: Penna, x: float, y: float, colore: Color) -> void:
	p.linea(_su(p, [Vector2(26, 12), Vector2(16, 22), Vector2(26, 32)], Vector2(x, y)), colore, 3.2)


static func regola(p: Penna, x: float, y: float, colore: Color) -> void:
	_tratti(p, [[Vector2(11, 17), Vector2(23, 17)], [Vector2(31.5, 17), Vector2(33, 17)], [Vector2(11, 27), Vector2(12.5, 27)],
			[Vector2(20.5, 27), Vector2(33, 27)]], Vector2(x, y), 1.0, colore, 2.0)
	p.anello(x + 27.3, y + 17, 4, colore, 2.0)
	p.anello(x + 16.7, y + 27, 4, colore, 2.0)


## La punta accanto a «Cambia»: `base` è la riga su cui si posa la parola.
static func avanti(p: Penna, x: float, base: float, colore: Color) -> void:
	p.linea(_su(p, [Vector2(4, 2), Vector2(10, 8), Vector2(4, 14)], Vector2(x, base - 13.0)), colore, 2.2)


## Le quattro icone dei menù, in un riquadro largo 22.
static func menu(p: Penna, quale: String, x: float, y: float, colore: Color) -> void:
	var qui := Vector2(x, y)
	var k := 22.0 / 24.0
	match quale:
		"Sfide":
			p.giro(_su(p, STELLA, qui, k), colore, 2.0 * k)
		"Personaggi":
			p.giro(_su(p, CASCO, qui, k), colore, 2.0 * k)
			p.pieno(_su(p, VISIERINA, qui, k), colore)
		"Classifica":
			_tratti(p, [[Vector2(8.5, 21), Vector2(8.5, 4.5), Vector2(15.5, 4.5), Vector2(15.5, 21)],
					[Vector2(1.8, 21), Vector2(1.8, 11.5), Vector2(8.5, 11.5)], [Vector2(15.5, 14.5), Vector2(22.2, 14.5), Vector2(22.2, 21)],
					[Vector2(1, 21), Vector2(23, 21)]], qui, k, colore, 2.0)
		"Novità":
			_tratti(p, [[Vector2(4, 22), Vector2(4, 2.5)], BANDIERA], qui, k, colore, 2.0)


# ------------------------------------------------------------------ dentro i cursori e i bottoni

## Il dardo di traverso, col centro in `x`, `y`, per un bottone di raggio `r`.
static func dardo(p: Penna, x: float, y: float, r: float, colore: Color) -> void:
	var qui := Vector2(x, y)
	var coda := [Vector2(-12, -3.2), Vector2(3, -3.2), Vector2(3, 3.2), Vector2(-12, 3.2)]
	p.pieno(_su(p, coda, qui, r / 22.0, -PI * 0.25), colore)
	p.pieno(_su(p, PUNTA, qui, r / 22.0, -PI * 0.25), colore)


static func mirino(p: Penna, x: float, y: float, colore: Color) -> void:
	for a in 4:
		var verso := Vector2.from_angle(PI * 0.5 * a)
		p.linea(_su(p, [verso * 7.0, verso * 13.0], Vector2(x, y)), colore, 2.4)
	p.tondo(x, y, 2.3, colore)


static func nota(p: Penna, x: float, y: float, colore: Color) -> void:
	p.linea(_su(p, [Vector2(-4, 6), Vector2(-4, -7), Vector2(6, -9), Vector2(6, 3.5)], Vector2(x, y)), colore, 2.2)
	p.tondo(x - 6.5, y + 6, 2.8, colore)
	p.tondo(x + 3.5, y + 3.5, 2.8, colore)


static func colpo(p: Penna, x: float, y: float, colore: Color) -> void:
	for a in 8:
		var verso := Vector2.from_angle(PI * 0.25 * a)
		p.linea(_su(p, [verso * (5.0 if a % 2 == 0 else 5.7), verso * 10.0], Vector2(x, y)), colore, 2.2)


static func voce(p: Penna, x: float, y: float, colore: Color) -> void:
	p.pieno(_su(p, [Vector2(-9, -3.5), Vector2(-5, -3.5), Vector2(3, -8), Vector2(3, 8), Vector2(-5, 3.5), Vector2(-9, 3.5)],
			Vector2(x, y)), colore)
	p.linea(_su(p, [Vector2(7, -5), [Vector2(9.5, -2), Vector2(9.5, 2), Vector2(7, 5)]], Vector2(x, y)), colore, 2.2)
