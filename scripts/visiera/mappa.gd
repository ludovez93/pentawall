class_name VisieraMappa
extends SchermataVisiera

## **La scelta della mappa**: tutte quelle che ci sono, una per riga. Toccandone una cambiano subito il riflesso e il
## muro; indietro conferma. Quelle dove la modalità scelta non si gioca sono spente, e dicono perché.

signal scelta(chiave: String)
signal chiusa

const X := 440.0
const X1 := 812.0
const CIMA := 76.0
const PASSO := 76.0
## Fino a quattro mappe le righe hanno il posto del disegno; da cinque in su si stringono in quello che c'è.
const FONDO := 380.0
## Il riquadro della visiera piccola, com'è con quattro righe.
const VISIERINA := Vector2(116, 58)
## La parte del riflesso che ci sta dentro, da 0 a 1: la stessa proporzione, niente immagini schiacciate.
const TAGLIO := Rect2(0.08, 0.20, 0.84, 0.69)
const SPENTO := 0.28

var _righe_mappa: Array[BottoneVisiera] = []
var _indietro: BottoneVisiera
var _nomi: Control
var _mappe: Array[String] = []
var _modo := 0
var _qui := ""
## Da dove a dove corre la doppia riga quando si cambia, e quanto ha fatto.
var _prima := 0
var _quota := 1.0
## Le immagini entrano una alla volta, a schermata aperta: tutte insieme fermerebbero il passaggio.
var _entrate := {}


func _init() -> void:
	super()
	_nomi = foglio(_disegna_i_nomi)
	_indietro = posa(BottoneVisiera.area("Indietro"), 426, 21, 44, 44)
	_indietro.pressed.connect(func() -> void: chiusa.emit())


## `qui`: la mappa scelta; `modo`: la modalità, che dice in quali si può giocare.
func prepara(qui: String, modo: int) -> void:
	_mappe = Mappe.pronte()
	_modo = modo
	_qui = qui
	_quota = 1.0
	_prima = _mappe.find(qui)
	_entrate = {qui: 1.0}
	while _righe_mappa.size() < _mappe.size():
		var i := _righe_mappa.size()
		_righe_mappa.append(posa(BottoneVisiera.area(""), X, 0, X1 - X, 0))
		_righe_mappa[i].pressed.connect(func() -> void: _tocca(i))
	for i in _righe_mappa.size():
		_righe_mappa[i].visible = i < _mappe.size()
		if i < _mappe.size():
			_righe_mappa[i].set_meta("nome", String(Mappe.dati(_mappe[i])["nome"]))
			_righe_mappa[i].posto = Rect2(X, _y(i), X1 - X, _passo() - 10.0 * _stretta())
	della_mappa(qui)


func mappa_scelta() -> String:
	return _qui


func _passo() -> float:
	return minf(PASSO, (FONDO - CIMA) / maxf(_mappe.size(), 1.0))


func _stretta() -> float:
	return _passo() / PASSO


func _y(i: int) -> float:
	return CIMA + i * _passo()


func _tocca(i: int) -> void:
	if _mappe[i] == _qui or not Mappe.ci_si_gioca(_mappe[i], _modo):
		return
	_prima = _mappe.find(_qui)
	_quota = 0.0
	_qui = _mappe[i]
	_entrate[_qui] = 1.0
	cambia_mappa(_qui)
	scelta.emit(_qui)
	ridisegna()


# ------------------------------------------------------------------ il disegno

func _t() -> float:
	return 1.0 - pow(1.0 - _quota, 3.0)


## Dove finisce la doppia riga se è scelta la `i`: fin dove arriva, e a che altezza.
func _riga_di(p: Penna, i: int) -> Vector2:
	var k := _stretta()
	return Vector2(X + p.larga(String(Mappe.dati(_mappe[i])["nome"]), 30.0 * k, Visiera.S_SCELTA), _y(i) + 31.0 * k)


func _righe(p: Penna) -> void:
	if _mappe.is_empty():
		return
	var fine := _riga_di(p, _prima).lerp(_riga_di(p, _mappe.find(_qui)), _t())
	p.righe(dal_casco(360), fine.x, fine.y)


func _disegna(p: Penna) -> void:
	SegniVisiera.indietro(p, 426, 21, _indietro.tinta())
	p.scritta("SCEGLI LA MAPPA", 468, 53, 25, Visiera.S_TITOLO)
	p.scritta(Modalita.parole()[_modo], X1, 53, 15, S_DI_FIANCO, Visiera.ORO, Penna.DESTRA)
	var k := _stretta()
	for i in _mappe.size():
		_visierina(p, _mappe[i], Rect2(X1 - VISIERINA.x * k, _y(i) + 4.0 * k, VISIERINA.x * k, VISIERINA.y * k), _mappe[i] == _qui,
				Mappe.ci_si_gioca(_mappe[i], _modo))


## I nomi e le loro righe. La parola scelta cresce mentre quella di prima cala.
func _disegna_i_nomi(p: Penna) -> void:
	var k := _stretta()
	var t := _t()
	for i in _mappe.size():
		var dati := Mappe.dati(_mappe[i])
		var sua := _mappe[i] == _qui
		var vale := Mappe.ci_si_gioca(_mappe[i], _modo)
		var tinta := _righe_mappa[i].tinta() if vale and not sua else Visiera.BIANCO if vale else Visiera.SPENTA
		var cresce := t if sua else 1.0 - t if i == _prima else 0.0
		var base := _y(i) + lerpf(27.0, 24.0, cresce) * k
		if cresce > 0.0 and cresce < 1.0:
			p.scritta_in_moto(String(dati["nome"]), X, base, 30.0 * k, lerpf(20.0, 30.0, cresce) / 30.0, Visiera.S_SCELTA, tinta)
		else:
			p.scritta(String(dati["nome"]), X, base, (30.0 if sua else 20.0) * k, Visiera.S_SCELTA if sua else Visiera.S_NOME, tinta)
		# I caratteri calano meno delle righe: sotto i 12 punti non si legge.
		p.scritta(String(dati.get("riga", "")) if vale else Mappe.perche_no(_mappe[i]), X, _y(i) + lerpf(46.0, 54.0, cresce) * k,
				maxf(13.5 * k, 12.0), Visiera.S_DESCRIZIONE,
				Visiera.SPENTA if not vale else Visiera.TESTO if sua else Visiera.DESCRIZIONE)


## Il posto dentro una visiera piccola, con lo stesso lampo di luce di quella grande.
func _visierina(p: Penna, mappa: String, dove: Rect2, sua: bool, vale: bool) -> void:
	var forma := Visiera.sagoma(p.riquadro(dove.position.x, dove.position.y, dove.size.x, dove.size.y))
	var luce := float(_entrate.get(mappa, 0.0)) * (1.0 if vale else SPENTO)
	_davanti.draw_colored_polygon(forma, Color("050507"))
	if luce > 0.0:
		var uv := PackedVector2Array()
		for q in Visiera.sagoma(TAGLIO):
			uv.append(q)
		_davanti.draw_polygon(forma, PackedColorArray([Color(1, 1, 1, luce)]), uv, Visiera.della_mappa("riflesso", mappa))
		var lampo := PackedVector2Array()
		for q: Vector2 in [Vector2(300, -4), Vector2(340, -4), Vector2(290, 86), Vector2(250, 86)]:
			lampo.append(p.punto(dove.position.x, dove.position.y) + q / Visiera.RIQUADRO * dove.size * p.u)
		for pezzo in Geometry2D.intersect_polygons(forma, lampo):
			p.pieno(pezzo, Color(1, 1, 1, 0.10))
	p.bordo(forma, Visiera.ORO if sua else Visiera.CONTORNO, 3.5 if sua else 2.0)


func _a_ogni_fotogramma(delta: float) -> void:
	if _quota < 1.0:
		_quota = minf(_quota + minf(delta, 0.05) / FilaVisiera.DURA, 1.0)
		_nomi.queue_redraw()
		_dietro.queue_redraw()
	if eta < SCORRE:
		return
	for mappa in _mappe:
		var c := float(_entrate.get(mappa, 0.0))
		if c < 1.0:
			_entrate[mappa] = minf(c + minf(delta, 0.05) / 0.12, 1.0)
			_davanti.queue_redraw()
			break


## La parola in oro in alto a destra.
const S_DI_FIANCO := {"peso": 740, "largo": 108, "lettere": 0.0, "parole": 0.0}
