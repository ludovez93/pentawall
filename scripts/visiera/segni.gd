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

const STELLA_GRANDE := [Vector2(12, 1.2), Vector2(15.2, 8), Vector2(22.7, 8.9), Vector2(17.2, 14), Vector2(18.7, 21.4),
		Vector2(12, 17.7), Vector2(5.3, 21.4), Vector2(6.8, 14), Vector2(1.3, 8.9), Vector2(8.8, 8)]
## Le mappe che non ci sono ancora (`paesaggio`), in un riquadro di 372 × 82: gli alberi, dove stanno e quanto sono
## larghi; il castello coi merli.
const ALBERI := [[20, 26], [70, 15], [118, 30], [176, 18], [232, 34], [290, 16], [338, 28]]
const CASTELLO := [Vector2(-4, 84), Vector2(-4, 58), Vector2(36, 58), Vector2(36, 30), Vector2(42, 30), Vector2(42, 23), Vector2(50, 23),
		Vector2(50, 30), Vector2(58, 30), Vector2(58, 23), Vector2(66, 23), Vector2(66, 30), Vector2(74, 30), Vector2(74, 23),
		Vector2(82, 23), Vector2(82, 30), Vector2(88, 30), Vector2(88, 56), Vector2(132, 56), Vector2(132, 44), Vector2(140,
		44), Vector2(140, 50), Vector2(150, 50), Vector2(150, 44), Vector2(160, 44), Vector2(160, 50), Vector2(170, 50),
		Vector2(170, 44), Vector2(180, 44), Vector2(180, 50), Vector2(190, 50), Vector2(190, 44), Vector2(198, 44),
		Vector2(198, 56), Vector2(238, 56), Vector2(238, 22), Vector2(244, 22), Vector2(244, 14), Vector2(252, 14),
		Vector2(252, 22), Vector2(261, 22), Vector2(261, 14), Vector2(270, 14), Vector2(270, 22), Vector2(279, 22),
		Vector2(279, 14), Vector2(287, 14), Vector2(287, 22), Vector2(293, 22), Vector2(293, 58), Vector2(357, 58),
		Vector2(357, 84)]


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


## In cima a un sotto-menù: il titolo. `x` è dove comincia la colonna. La freccia per tornare è un bottone a parte, sempre nello
## stesso punto (`SchermataVisiera.posa_l_indietro`).
static func testata(p: Penna, titolo: String, x: float, corpo: float) -> void:
	p.scritta(titolo, x, 53, corpo, Visiera.S_TITOLO)


## «In arrivo», con la sua doppia riga davanti: finisce a `x1`.
static func in_arrivo(p: Penna, x1: float, base: float) -> void:
	var larga := p.scritta("In arrivo", x1, base, 15, Visiera.S_DI_FIANCO, Visiera.ORO, Penna.DESTRA)
	p.righe(x1 - larga - 34.0, x1 - larga - 8.0, base - 8.5)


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


## Una stella piena, larga `largo`.
static func stella(p: Penna, x: float, y: float, largo: float, colore: Color) -> void:
	p.pieno(_su(p, STELLA, Vector2(x, y), largo / 24.0), colore)


## Una sfida: la stella vuota larga `largo`, e dentro la bandiera (0), la palla (1) o il mirino (2).
static func stella_vuota(p: Penna, x: float, y: float, largo: float, cosa: int) -> void:
	var k := largo / 24.0
	var forma := _su(p, STELLA_GRANDE, Vector2(x, y), k)
	p.pieno(forma, Color(0, 0, 0, 0.28))
	p.giro(forma, Visiera.CONTORNO, 0.7 * k)
	var qui := Vector2(x + 12.0 * k, y + 12.3 * k)
	var dentro := k * (0.28 if cosa == 0 else 0.30)
	match cosa:
		0:
			_tratti(p, [[Vector2(4, 22), Vector2(4, 2.5)], BANDIERA], qui - Vector2(12, 12) * dentro, dentro, Visiera.BIANCO, 2.4)
		1:
			p.anello(qui.x, qui.y, 10.5 * dentro, Visiera.BIANCO, 2.4 * dentro)
			_tratti(p, [[Vector2(-10, -3), [Vector2(-4, 1), Vector2(4, 1), Vector2(10, -3)]],
					[Vector2(-10, 4), [Vector2(-4, 0), Vector2(4, 0), Vector2(10, 4)]]], qui, dentro, Visiera.BIANCO, 2.4)
		_:
			p.anello(qui.x, qui.y, 8.0 * dentro, Visiera.BIANCO, 2.4 * dentro)
			for a in 4:
				var verso := Vector2.from_angle(PI * 0.5 * a)
				_tratti(p, [[verso * 6.0, verso * 13.0]], qui, dentro, Visiera.BIANCO, 2.4)


## Un posto che non c'è ancora, di notte, dentro una visiera piccola: il castello o il bosco.
static func paesaggio(p: Penna, dove: Rect2, castello: bool) -> void:
	var tela := p.riquadro(dove.position.x, dove.position.y, dove.size.x, dove.size.y)
	var visiera := Visiera.sagoma(tela)
	p.pieno(visiera, Color("15171f"), Color("3a3a46"))
	var pezzi := []
	if castello:
		pezzi.append([CASTELLO, Visiera.FONDO])
		var porta := [Vector2(176, 84)]
		for i in 9:
			porta.append(Vector2(190, 70) + Vector2.from_angle(PI + PI * i / 8.0) * 14.0)
		pezzi.append([porta + [Vector2(204, 84)], Color("3a3a46")])
	else:
		for i in ALBERI.size():
			var x: float = ALBERI[i][0]
			var w: float = ALBERI[i][1]
			pezzi.append([[Vector2(x - 0.5 * w, -2), Vector2(x + 0.5 * w, -2), Vector2(x + 0.62 * w, 58), Vector2(x + 1.17 * w, 84),
					Vector2(x - 0.93 * w, 84), Vector2(x - 0.51 * w, 58)], Color("1d1f27") if i % 2 == 1 else Visiera.FONDO])
		pezzi.append([[Vector2(201.2, 26), Vector2(204.8, 26), Vector2(204.8, 82), Vector2(201.2, 82)], Visiera.CONTORNO])
		pezzi.append([[Vector2(205, 27), Vector2(216, 25), Vector2(230, 28.5), Vector2(247, 27), Vector2(247, 47), Vector2(230, 48.5),
				Vector2(216, 45), Vector2(205, 47)], Visiera.CONTORNO])
	pezzi.append([[Vector2(300, -4), Vector2(340, -4), Vector2(290, 86), Vector2(250, 86)], Color(1, 1, 1, 0.07)])
	for pezzo: Array in pezzi:
		var forma := PackedVector2Array()
		for q: Vector2 in pezzo[0]:
			forma.append(tela.position + q / Visiera.RIQUADRO * tela.size)
		for dentro in Geometry2D.intersect_polygons(visiera, forma):
			p.pieno(dentro, pezzo[1])
	p.bordo(visiera, Visiera.CONTORNO, 2.0)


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


## Lì si combatte: due dardi incrociati, in un tondo di raggio `r`.
static func scontro(p: Penna, x: float, y: float, r: float, colore: Color) -> void:
	for verso: float in [-PI * 0.25, -PI * 0.75]:
		for forma: Array in [[Vector2(-12, -2.6), Vector2(3, -2.6), Vector2(3, 2.6), Vector2(-12, 2.6)], PUNTA]:
			p.pieno(_su(p, forma, Vector2(x, y), r / 13.0, verso), colore)


## La vita: un cuore, largo due volte `r`, col bordo nero. Sta accanto alla sua barra.
static func cuore(p: Penna, x: float, y: float, r: float, colore: Color) -> void:
	var forma := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		forma.append(p.punto(x + r * pow(sin(a), 3.0), y - r * (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 2.0) / 16.0))
	p.bordo(forma, Visiera.GOMMA, 3.4)
	p.pieno(forma, colore)


static func voce(p: Penna, x: float, y: float, colore: Color) -> void:
	p.pieno(_su(p, [Vector2(-9, -3.5), Vector2(-5, -3.5), Vector2(3, -8), Vector2(3, 8), Vector2(-5, 3.5), Vector2(-9, 3.5)],
			Vector2(x, y)), colore)
	p.linea(_su(p, [Vector2(7, -5), [Vector2(9.5, -2), Vector2(9.5, 2), Vector2(7, 5)]], Vector2(x, y)), colore, 2.2)
