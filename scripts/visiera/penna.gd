class_name Penna
extends RefCounted

## **La penna della Visiera**: disegna su un Control, dentro la sua `_draw`, con le misure in punti di
## `misure-A.md`. Si fa una volta per disegno: `var p := Penna.new(self, unita, spostamento)`, e **alla fine si
## chiama `p.posa()`**, che mette giù tutto. `spostamento` sono i punti da aggiungere a ogni x, per tenere una
## colonna attaccata al bordo destro.
##
## Le forme si raccolgono e vanno alla scheda in un disegno solo, le scritte dopo, un disegno per carattere: una
## per una, il quadro in partita ne costava 184 a fotogramma (misurato il 26/12/2026). Quindi dentro una penna le
## scritte stanno sempre sopra le forme; se serve il contrario, `posa()` si chiama anche a metà.

const SINISTRA := -1
const CENTRO := 0
const DESTRA := 1
## La parte del riflesso che sta in una visiera piccola, da 0 a 1: la stessa proporzione, niente immagini schiacciate.
const TAGLIO := Rect2(0.08, 0.20, 0.84, 0.69)

## Per i collaudi, che devono sapere che cosa si legge e dove: con `registra` acceso ogni scritta lascia qui il suo
## testo, il corpo in punti e il riquadro sullo schermo.
static var registra := false
static var registro: Array[Dictionary] = []
## Per chi vuole sapere quali scritte servono senza disegnarle (`LettereVisiera`): se c'è un elenco, `posa()` le mette lì,
## `[font, corpo, contorno, dove, testo]`, e non disegna niente.
static var raccolta: Variant = null

var tela: CanvasItem
var u := 1.0
var dx := 0.0
## Quanto si vede tutto quello che si disegna da qui in poi: serve alle entrate e alle uscite.
var alfa := 1.0

var _punti := PackedVector2Array()
var _tinte := PackedColorArray()
var _facce := PackedInt32Array()
## Per carattere e corpo: `{"font", "corpo", "scritte": [[dove, testo, colore, ombra], ...]}`.
var _scritte := {}
var _pelo := 0.0


func _init(su: CanvasItem, unita: float, spostamento := 0.0) -> void:
	tela = su
	u = unita
	dx = spostamento
	# Mezzo punto vero dello schermo, nelle misure della tela: il bordo che sfuma. Il motore non liscia i
	# poligoni con questo modo di disegnare.
	var scala := tela.get_viewport().get_final_transform().get_scale().y if tela.is_inside_tree() else 1.0
	_pelo = 0.55 / maxf(scala, 0.1)


## Mette giù tutto quello che è stato raccolto.
func posa() -> void:
	var alone := int(round(3.4 * u))
	if raccolta != null:
		for voce: Dictionary in _scritte.values():
			for s: Array in voce["scritte"]:
				var dove: Vector2 = s[0] if s.size() <= 4 else Vector2.ZERO
				if s[3]:
					raccolta.append([voce["font"], voce["corpo"], alone, dove, s[1]])
				raccolta.append([voce["font"], voce["corpo"], 0, dove, s[1]])
		_scritte.clear()
		return
	if not _facce.is_empty():
		RenderingServer.canvas_item_add_triangle_array(tela.get_canvas_item(), _facce, _punti, _tinte)
		_punti = PackedVector2Array()
		_tinte = PackedColorArray()
		_facce = PackedInt32Array()
	for ombra in [true, false]:
		for chiave: String in _scritte:
			var voce: Dictionary = _scritte[chiave]
			for s: Array in voce["scritte"]:
				if s.size() > 4:
					tela.draw_set_transform(s[0], 0.0, Vector2.ONE * float(s[4]))
					tela.draw_string(voce["font"], Vector2.ZERO, s[1], HORIZONTAL_ALIGNMENT_LEFT, -1, voce["corpo"], s[2])
					tela.draw_set_transform(Vector2.ZERO)
				elif not ombra:
					tela.draw_string(voce["font"], s[0], s[1], HORIZONTAL_ALIGNMENT_LEFT, -1, voce["corpo"], s[2])
				elif s[3]:
					tela.draw_string_outline(voce["font"], s[0], s[1], HORIZONTAL_ALIGNMENT_LEFT, -1, voce["corpo"],
							alone, Color(0, 0, 0, 0.85 * (s[2] as Color).a))
	_scritte.clear()


func punto(x: float, y: float) -> Vector2:
	return Vector2((x + dx) * u, y * u)


func riquadro(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(punto(x, y), Vector2(w, h) * u)


# ------------------------------------------------------------------ scritte

func corpo_vero(corpo: float) -> int:
	return maxi(int(round(corpo * u)), 1)


## Quanto è larga una scritta, in punti.
func larga(testo: String, corpo: float, stile: Dictionary) -> float:
	var vero := corpo_vero(corpo)
	return Visiera.carattere(stile, vero).get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x / u


## Il corpo di una scritta che deve stare in tanti punti: quello chiesto, o il più grande che ci sta.
func che_ci_sta(testo: String, corpo: float, stile: Dictionary, quanto: float) -> float:
	return corpo * minf(quanto / maxf(larga(testo, corpo, stile), 1.0), 1.0)


## Una scritta: `x` è il suo bordo sinistro, il suo centro o il suo bordo destro secondo `lato`, `base` la
## riga su cui si posa. `ombra` è per quelle che stanno sulla scena nuda. Rende la larghezza, in punti.
func scritta(testo: String, x: float, base: float, corpo: float, stile: Dictionary, colore := Visiera.BIANCO,
		lato := SINISTRA, ombra := false) -> float:
	var vero := corpo_vero(corpo)
	var font := Visiera.carattere(stile, vero)
	var w := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero).x
	_scrivi(font, punto(x, base) - Vector2(w * (float(lato) + 1.0) * 0.5, 0.0), testo, vero, colore, ombra)
	return w / u


## Una frase su più righe, larga al massimo `largo` punti: `base` è la prima. Rende quante righe sono.
func a_capo(testo: String, x: float, base: float, largo: float, corpo: float, stile: Dictionary, colore := Visiera.BIANCO,
		passo := 17.5) -> int:
	var righe_ := spezza(testo, largo, corpo, stile)
	for i in righe_.size():
		scritta(righe_[i], x, base + passo * i, corpo, stile, colore)
	return righe_.size()


## Le righe in cui si divide una frase.
func spezza(testo: String, largo: float, corpo: float, stile: Dictionary) -> PackedStringArray:
	var fuori := PackedStringArray()
	var riga := ""
	for parola in testo.split(" "):
		var piu := parola if riga == "" else riga + " " + parola
		if riga != "" and larga(piu, corpo, stile) > largo:
			fuori.append(riga)
			riga = parola
		else:
			riga = piu
	fuori.append(riga)
	return fuori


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
		_scrivi(font, dove + Vector2((larghe[i] - suo) * 0.5, 0.0), testo[i], vero, colore, ombra)
		dove.x += larghe[i]
	return tutto / u


## Una scritta a mezza strada fra due misure, mentre cresce o cala: si disegna col corpo `corpo`, ridotta di `scala`.
## Con un corpo diverso a ogni fotogramma il motore dovrebbe rifare le lettere ogni volta.
func scritta_in_moto(testo: String, x: float, base: float, corpo: float, scala: float, stile: Dictionary, colore: Color) -> void:
	var vero := corpo_vero(corpo)
	var font := Visiera.carattere(stile, vero)
	_scrivi(font, punto(x, base), testo, vero, colore, false)
	((_scritte["%d %d" % [font.get_instance_id(), vero]]["scritte"] as Array)[-1] as Array).append(scala)


func _scrivi(font: Font, dove: Vector2, testo: String, vero: int, colore: Color, ombra: bool) -> void:
	var chiave := "%d %d" % [font.get_instance_id(), vero]
	if not _scritte.has(chiave):
		_scritte[chiave] = {"font": font, "corpo": vero, "scritte": []}
	_scritte[chiave]["scritte"].append([dove, testo, Color(colore, colore.a * alfa), ombra])
	if registra and raccolta == null:
		var misura := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, vero)
		registro.append({"testo": testo, "corpo": vero / u, "colore": colore, "riquadro": tela.get_global_transform()
				* Rect2(dove - Vector2(0.0, vero * 0.75), Vector2(misura.x, vero * 0.95))})


# ------------------------------------------------------------------ forme

## **La doppia riga**, il segno di tutto: da `x0` a `x1`, la prima comincia a `y`.
func righe(x0: float, x1: float, y: float, colore := Visiera.ORO, spessa := 2.0) -> void:
	if x1 <= x0:
		return
	rettangolo(x0, y, x1 - x0, spessa, colore)
	rettangolo(x0, y + spessa * 2.0, x1 - x0, spessa, colore)


## Un rettangolo; `giu`, se c'è, è il colore in basso.
func rettangolo(x: float, y: float, w: float, h: float, colore: Color, giu := Color.TRANSPARENT) -> void:
	var r := riquadro(x, y, w, h)
	var sotto := giu if giu != Color.TRANSPARENT else colore
	_raccogli(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			[colore, colore, sotto, sotto], PackedInt32Array([0, 1, 2, 0, 2, 3]))


## Una forma piena coi bordi lisci, già in punti dello schermo. `giu`: se c'è, il colore sfuma dall'alto al basso.
func pieno(forma: PackedVector2Array, colore: Color, giu := Color.TRANSPARENT) -> void:
	if raccolta != null:
		return
	var n := forma.size()
	var normali := _normali(forma)
	var alto := INF
	var basso := -INF
	for q in forma:
		alto = minf(alto, q.y)
		basso = maxf(basso, q.y)
	var punti := PackedVector2Array()
	var tinte := []
	for giro in 2:
		for i in n:
			punti.append(forma[i] + normali[i] * _pelo * (float(giro) * 2.0 - 1.0))
			var t := colore if giu.a <= 0.0 else colore.lerp(giu, (forma[i].y - alto) / maxf(basso - alto, 0.001))
			tinte.append(Color(t, t.a * (1.0 - giro)))
	var facce := Geometry2D.triangulate_polygon(forma)
	facce.append_array(_fascia(n, 0, n))
	_raccogli(punti, tinte, facce)


## Il contorno di una forma chiusa, spesso quanto si dice, a cavallo del suo bordo.
func bordo(forma: PackedVector2Array, colore: Color, spesso: float) -> void:
	_striscia(forma, _normali(forma), colore, spesso, true)


## Una linea spezzata, coi capi e gli angoli tondi.
func linea(punti: PackedVector2Array, colore: Color, spessa: float) -> void:
	var n := punti.size()
	var normali := PackedVector2Array()
	for i in n:
		var prima := (punti[i] - punti[i - 1]).normalized() if i > 0 else (punti[1] - punti[0]).normalized()
		var dopo := (punti[i + 1] - punti[i]).normalized() if i < n - 1 else prima
		if prima.dot(dopo) < 0.2:
			# Un angolo vero: la striscia finisce qui e ne comincia un'altra, col tondo del capo in mezzo.
			linea(punti.slice(0, i + 1), colore, spessa)
			linea(punti.slice(i), colore, spessa)
			return
		var mezzo := (prima + dopo).normalized()
		# Dove piega, la striscia si stringerebbe: si allarga di quanto serve.
		normali.append(Vector2(mezzo.y, -mezzo.x) / mezzo.dot(prima))
	_striscia(punti, normali, colore, spessa, false)
	for capo in [punti[0], punti[n - 1]]:
		_disco(capo, spessa * u * 0.5, colore)


## Un rettangolo coi quattro angoli tondi, da riempire con `pieno` o da contornare con `bordo`.
func scatola(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var forma := PackedVector2Array()
	for a in 4:
		var centro := Vector2(x + (w - r if a in [0, 3] else r), y + (h - r if a < 2 else r))
		for k in 7:
			var q := centro + Vector2.from_angle(PI * 0.5 * (a + k / 6.0)) * r
			forma.append(punto(q.x, q.y))
	return forma


## Una linea che si chiude su sé stessa, con gli angoli pieni: si comincia a metà di un lato, dove non si vede.
func giro(punti: PackedVector2Array, colore: Color, spessa: float) -> void:
	if punti[0].is_equal_approx(punti[-1]):
		punti = punti.slice(0, -1)
	var tutti := PackedVector2Array([(punti[0] + punti[-1]) * 0.5])
	tutti.append_array(punti)
	tutti.append(tutti[0])
	linea(tutti, colore, spessa)


func tondo(x: float, y: float, r: float, colore: Color) -> void:
	_disco(punto(x, y), r * u, colore)


func _disco(centro: Vector2, r: float, colore: Color) -> void:
	var n := clampi(int(r * 1.6), 12, 56)
	var forma := PackedVector2Array()
	for i in n:
		forma.append(centro + Vector2.from_angle(TAU * i / n) * r)
	var punti := PackedVector2Array([centro])
	var tinte := [colore]
	for giro in 2:
		for i in n:
			punti.append(centro + (forma[i] - centro) * (1.0 + _pelo * (float(giro) * 2.0 - 1.0) / maxf(r, 0.01)))
			tinte.append(Color(colore, colore.a * (1.0 - giro)))
	var facce := PackedInt32Array()
	for i in n:
		facce.append_array([0, 1 + i, 1 + (i + 1) % n])
	facce.append_array(_fascia(n, 1, 1 + n))
	_raccogli(punti, tinte, facce)


func anello(x: float, y: float, r: float, colore: Color, spesso: float, da := 0.0, a := TAU) -> void:
	var intero := a - da >= TAU - 0.001
	var n := maxi(int(clampf(r * u * 1.6, 16.0, 72.0) * (a - da) / TAU), 3)
	var forma := PackedVector2Array()
	var normali := PackedVector2Array()
	for i in n if intero else n + 1:
		normali.append(Vector2.from_angle(da + (a - da) * i / n))
		forma.append(punto(x, y) + normali[-1] * r * u)
	_striscia(forma, normali, colore, spesso, intero)


## La visiera piccola: una tacca di energia, piena o vuota.
func tacca(x: float, y: float, w: float, h: float, piena: bool, colore := Visiera.ORO) -> void:
	var forma := Visiera.sagoma(riquadro(x, y, w, h))
	pieno(forma, colore if piena else Color(Visiera.GOMMA, 0.55))
	bordo(forma, Visiera.GOMMA if piena else Color("d8d6d0"), 1.5)


## Fra una tacca della vita e l'altra, e il fondo che le gira attorno.
const FRA_LE_TACCHE := 3.0
const CORNICE := 3.0


## **La barra della vita**: la stessa visiera, lunga, su fondo navy, tagliata in cinque tacche, un colpo l'una, piene fin dove dice `quota` (da 0 a 1); `era`, fin
## dove arrivava un attimo fa: quel pezzo è del colore `perso`. `filo` è il bordo.
func barra(x: float, y: float, w: float, h: float, quota: float, colore := Visiera.BIANCO, filo := Visiera.GOMMA, era := 0.0, perso := Visiera.BIANCO) -> void:
	var fuori := Visiera.sagoma(riquadro(x - CORNICE, y - CORNICE, w + CORNICE * 2.0, h + CORNICE * 2.0))
	bordo(fuori, filo, 3.0)
	pieno(fuori, Color(Visiera.NAVY, 0.92))
	var forma := Visiera.sagoma(riquadro(x, y, w, h))
	var quante := Arena.COLPI_PER_USCIRE
	for i in quante:
		var da := x + w * i / quante + (FRA_LE_TACCHE * 0.5 if i > 0 else -1.0)
		var a := x + w * (i + 1) / quante - (FRA_LE_TACCHE * 0.5 if i < quante - 1 else -1.0)
		var qui := minf(x + w * quota + (1.0 if quota >= 1.0 else 0.0), a)
		if qui - da > 0.6:
			_fetta(forma, da, qui, y, h, colore)
		var fino := minf(x + w * era, a)
		if fino - maxf(qui, da) > 0.6:
			_fetta(forma, maxf(qui, da), fino, y, h, perso)


## Quanto manca a qualcosa (il livello): una striscia d'oro che si riempie, `quota` da 0 a 1.
func riempita(x: float, y: float, w: float, h: float, quota: float) -> void:
	var forma := Visiera.sagoma(riquadro(x, y, w, h))
	pieno(forma, Color(Visiera.NAVY, 0.92))
	if quota > 0.0:
		_fetta(forma, x - 1.0, x + maxf(w * quota, 3.0), y, h, Visiera.ORO)
	bordo(forma, Visiera.CONTORNO, 1.2)


func _fetta(forma: PackedVector2Array, da: float, a: float, y: float, h: float, colore: Color) -> void:
	var taglio := riquadro(da, y - 1.0, a - da, h + 2.0)
	for pezzo in Geometry2D.intersect_polygons(forma, PackedVector2Array([taglio.position, Vector2(taglio.end.x, taglio.position.y),
			taglio.end, Vector2(taglio.position.x, taglio.end.y)])):
		pieno(pezzo, colore)


## **Il posto dentro una visiera piccola**: il riflesso di una mappa, con lo stesso lampo di luce di quella grande. `luce`
## da 0 a 1; l'immagine va giù subito, sotto alle forme.
func visierina(immagine: Texture2D, dove: Rect2, colore: Color, spesso: float, luce := 1.0) -> void:
	var forma := Visiera.sagoma(riquadro(dove.position.x, dove.position.y, dove.size.x, dove.size.y))
	tela.draw_colored_polygon(forma, Color("050507"))
	if luce > 0.0 and immagine != null:
		var uv := PackedVector2Array()
		for q in Visiera.sagoma(TAGLIO):
			uv.append(q)
		tela.draw_polygon(forma, PackedColorArray([Color(1, 1, 1, luce)]), uv, immagine)
		var lampo := PackedVector2Array()
		for q: Vector2 in [Vector2(300, -4), Vector2(340, -4), Vector2(290, 86), Vector2(250, 86)]:
			lampo.append(punto(dove.position.x, dove.position.y) + q / Visiera.RIQUADRO * dove.size * u)
		for pezzo in Geometry2D.intersect_polygons(forma, lampo):
			pieno(pezzo, Color(1, 1, 1, 0.10))
	bordo(forma, colore, spesso)


## La stessa forma, più larga di `quanto` punti da ogni parte.
func allargata(forma: PackedVector2Array, quanto: float) -> PackedVector2Array:
	var normali := _normali(forma)
	var fuori := PackedVector2Array()
	for i in forma.size():
		fuori.append(forma[i] + normali[i] * quanto * u)
	return fuori


func _striscia(forma: PackedVector2Array, normali: PackedVector2Array, colore: Color, spesso: float, chiusa: bool) -> void:
	if raccolta != null:
		return
	var n := forma.size()
	var mezzo := maxf(spesso * u * 0.5, _pelo)
	var punti := PackedVector2Array()
	var tinte := []
	for giro: Array in [[-mezzo - _pelo, 0.0], [-mezzo + _pelo, 1.0], [mezzo - _pelo, 1.0], [mezzo + _pelo, 0.0]]:
		for i in n:
			punti.append(forma[i] + normali[i] * float(giro[0]))
			tinte.append(Color(colore, colore.a * float(giro[1])))
	var facce := PackedInt32Array()
	for k in 3:
		facce.append_array(_fascia(n, n * k, n * (k + 1), chiusa))
	_raccogli(punti, tinte, facce)


func _raccogli(punti: PackedVector2Array, tinte: Array, facce: PackedInt32Array) -> void:
	var da := _punti.size()
	_punti.append_array(punti)
	for t: Color in tinte:
		_tinte.append(Color(t, t.a * alfa))
	for f in facce:
		_facce.append(da + f)


## I triangoli fra due giri di `n` punti.
static func _fascia(n: int, da: int, a: int, chiusa := true) -> PackedInt32Array:
	var facce := PackedInt32Array()
	for i in n if chiusa else n - 1:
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
