class_name TastiVisiera
extends RefCounted

## **I tasti della partita**: dove stanno e come si disegnano. Il posto è in punti dall'angolo del pollice (a destra
## per chi spara con la destra, a sinistra per i mancini), e cresce con la grandezza scelta: tutti insieme, così le
## distanze restano. Chi li preme e che cosa fanno lo sa `Comandi`.

## `[scarto dall'angolo, raggio]`. **Sono i posti di sempre** (quelli di `58c657e`, giocati per mesi sul suo iPhone): il
## 26/12/2026 il disegno nuovo li aveva portati 50-60 punti verso il centro, circa un centimetro, dove il pollice gira la
## visuale, e Ludovico li premeva senza volere. Non si spostano per far tornare un disegno.
const POSTI := {
	"FUOCO": [Vector2(64, 64), 41.0],
	"SALTA": [Vector2(165, 52), 28.0],
	"SCHIVATA": [Vector2(137, 119), 28.0],
	"LANCIA": [Vector2(64, 152), 34.0],
}
## Quanto si tocca più in là del cerchio che si vede.
const ATTORNO := 5.0
## La leva a riposo: scarto dall'altro angolo.
const LEVA := Vector2(87, 81)
const FONDO := Color(0.031, 0.031, 0.039, 0.46)
const FILO := Color(0.957, 0.949, 0.925, 0.72)


## Il centro di un tasto, in punti, su uno schermo largo `w`.
static func centro(nome: String, w: float) -> Vector2:
	var k := Preferenze.misura_dei_bottoni()
	var scarto: Vector2 = POSTI[nome][0] * k
	return Vector2(scarto.x if Preferenze.mancino() else w - scarto.x, Visiera.ALTO - scarto.y)


static func raggio(nome: String) -> float:
	return float(POSTI[nome][1]) * Preferenze.misura_dei_bottoni()


static func leva(w: float) -> Vector2:
	return Vector2(w - LEVA.x if Preferenze.mancino() else LEVA.x, Visiera.ALTO - LEVA.y)


## Il posto libero in basso fra la leva e il salto, da sinistra a destra: ci stanno i consigli.
static func fra_i_pollici(w: float) -> Vector2:
	var dalla_leva := LEVA.x + 52.0 + 8.0
	var dal_salto := (float(POSTI["SALTA"][0].x) + float(POSTI["SALTA"][1])) * Preferenze.misura_dei_bottoni() + 8.0
	return Vector2(dal_salto, w - dalla_leva) if Preferenze.mancino() else Vector2(dalla_leva, w - dal_salto)


## Un tasto quieto, col suo segno: `quota` è quanto manca alla ricarica, da uno a zero.
static func quieto(tasto: Control, u: float, nome: String, giu: bool, quota := 0.0) -> void:
	var p := Penna.new(tasto, u)
	var c := tasto.size.x * 0.5 / u
	var r := raggio(nome)
	var k := r / float(POSTI[nome][1])
	p.tondo(c, c, r, Color(FONDO, 0.75) if giu else FONDO)
	p.anello(c, c, r, Color(FILO, 0.28 if quota > 0.0 else 1.0 if giu else FILO.a), 2.0)
	if quota > 0.0:
		p.anello(c, c, r, Visiera.BIANCO, 2.5, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - quota))
		p.alfa = 0.45
	segno(p, nome, c, c, k)
	p.posa()


## Il disegno di un tasto e basta, col centro in `cx`, `cy`: lo mostra anche il consiglio che ne parla (`QuadroVisiera`).
static func segno(p: Penna, nome: String, cx: float, cy: float, k: float, colore := Visiera.BIANCO) -> void:
	if nome == "SALTA":
		for y in [1.0, 10.0]:
			p.linea(PackedVector2Array([p.punto(cx - 9 * k, cy + y * k), p.punto(cx, cy + (y - 9) * k),
					p.punto(cx + 9 * k, cy + y * k)]), colore, 3.4 * k)
	else:
		# Chi salta di lato: il posto di prima, tratteggiato, tre righe di vento e il corpo.
		for i in 5:
			p.anello(cx - 11 * k, cy, 5 * k, colore, 2.0 * k, TAU * i / 5.0, TAU * (i + 0.55) / 5.0)
		for riga in [[-3.0, 2.0, -4.0], [-4.0, 3.0, 0.0], [-3.0, 2.0, 4.0]]:
			p.linea(PackedVector2Array([p.punto(cx + riga[0] * k, cy + riga[2] * k), p.punto(cx + riga[1] * k, cy + riga[2] * k)]),
					colore, 2.4 * k)
		p.tondo(cx + 11 * k, cy, 6 * k, colore)


## Il fuoco: vuoto con l'anello d'oro; tenendo premuto si riempie dal basso (`carica`): a raffica è pieno quando si è in mira, con un
## colpo alla volta il dardo parte quando si lascia, e poi l'anello si richiude da capo (`quota`, da uno a zero).
static func fuoco(tasto: Control, u: float, carica: float, quota: float) -> void:
	var p := Penna.new(tasto, u)
	var c := tasto.size.x * 0.5 / u
	var r := raggio("FUOCO")
	p.tondo(c, c, r, Color(Visiera.GOMMA, 0.55))
	if carica > 0.0:
		p.pieno(_spicchio(p, c, r - 3.0, carica), Visiera.ORO)
	if quota > 0.0:
		p.anello(c, c, r, Color(Visiera.ORO, 0.3), 3.0)
		p.anello(c, c, r, Visiera.ORO, 3.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - quota))
	else:
		p.anello(c, c, r, Visiera.ORO, 3.0)
	_dardo(p, c, 40.0 / 22.0 * r / 41.0)
	p.posa()


## La parte di cerchio piena fino a `quanto` della sua altezza, dal basso.
static func _spicchio(p: Penna, c: float, r: float, quanto: float) -> PackedVector2Array:
	var mezzo := acos(clampf(1.0 - 2.0 * quanto, -1.0, 1.0))
	var forma := PackedVector2Array()
	for i in 33:
		var a := PI * 0.5 - mezzo + 2.0 * mezzo * float(i) / 32.0
		forma.append(p.punto(c + cos(a) * r, c + sin(a) * r))
	return forma


## Il dardo in diagonale: corpo e punta di gomma, neri col filo chiaro.
static func _dardo(p: Penna, c: float, k: float) -> void:
	var gira := Transform2D(-PI * 0.25, Vector2(c, c) * p.u).scaled_local(Vector2(k, k) * p.u)
	var corpo := PackedVector2Array([Vector2(-12, -3.2), Vector2(3, -3.2), Vector2(3, 3.2), Vector2(-12, 3.2)])
	var naso := PackedVector2Array([Vector2(5, -4.4), Vector2(8.5, -4.4)])
	for i in 9:
		var a := -PI * 0.5 + PI * float(i) / 8.0
		naso.append(Vector2(8.5 + cos(a) * 5.5, sin(a) * 4.4))
	naso.append(Vector2(5, 4.4))
	for forma: PackedVector2Array in [corpo, naso]:
		var girata: PackedVector2Array = gira * forma
		p.bordo(girata, Visiera.BIANCO, 2.6 * k)
		p.pieno(girata, Visiera.GOMMA)


## Il tasto della palla: l'anello dice quale palla parte.
static func lancia(tasto: Control, u: float, giu: bool, colore: Color) -> void:
	var p := Penna.new(tasto, u)
	var c := tasto.size.x * 0.5 / u
	var r := raggio("LANCIA")
	p.tondo(c, c, r, Color(Visiera.GOMMA, 0.8 if giu else 0.6))
	p.anello(c, c, r - 2.0, colore, 4.5)
	p.scritta("LANCIA", c, c + 4.8, 13, Visiera.S_FORTE, Visiera.BIANCO, Penna.CENTRO)
	p.posa()


## La leva: l'anello dov'è appoggiato il dito e il pomello che lo segue; a riposo, più tenue.
static func disegna_la_leva(p: Penna, centro_: Vector2, punta: Vector2, viva: bool) -> void:
	p.tondo(centro_.x, centro_.y, 52, Color(Visiera.GOMMA, 0.26))
	p.anello(centro_.x, centro_.y, 52, Color(Visiera.BIANCO, 0.55 if viva else 0.4), 2.0)
	p.tondo(punta.x, punta.y, 23, Color(Visiera.BIANCO, 0.86 if viva else 0.45))
	p.anello(punta.x, punta.y, 23, Color(Visiera.GOMMA, 1.0 if viva else 0.4), 1.5)


## Il mirino: bianco col bordo nero, si legge su qualunque muro.
## **Sotto c'è un compagno** (`di`, il suo nome; A SQUADRE): al posto delle quattro tacche un cerchio blu con la sua punta in mezzo, e chi è. Cambia la forma, non solo
## il colore. I dardi gli passano attraverso. Mentre si spara il nome non c'è (`di` vuoto).
static func mirino_su_un_compagno(p: Penna, x: float, y: float, di: String) -> void:
	p.anello(x, y, 14.0, Visiera.GOMMA, 6.0)
	p.anello(x, y, 14.0, Corpo.SEGNI[0], 3.0)
	CompagniVisiera.punta(p, x, y + 5.5)
	if di == "":
		return
	p.scritta("%s è dei tuoi" % di, x, y + 38.0, 13.5, Visiera.S_FORTE, Visiera.BIANCO, Penna.CENTRO, true)


static func mirino(p: Penna, x: float, y: float) -> void:
	for passata in [[5.5, Visiera.GOMMA], [2.6, Color.WHITE]]:
		for verso: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a := Vector2(x, y) + verso * 8.0
			var b := Vector2(x, y) + verso * 16.0
			p.linea(PackedVector2Array([p.punto(a.x, a.y), p.punto(b.x, b.y)]), passata[1], passata[0])
	p.tondo(x, y, 3.8, Visiera.GOMMA)
	p.tondo(x, y, 2.4, Color.WHITE)
