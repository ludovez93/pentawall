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
## Accanto al nome di una mappa a parte: quanto c'è da scaricare, o a che punto è (`Pacchetto.parola`).
var _note := {}


func _init() -> void:
	super()
	_nomi = foglio(_disegna_i_nomi)
	_indietro = posa_l_indietro()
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


## Quant'è grande un nome scelto: trenta, o quanto basta a non finire sotto la sua immagine.
func _grande(p: Penna, i: int) -> float:
	var k := _stretta()
	return p.che_ci_sta(String(Mappe.dati(_mappe[i])["nome"]), 30.0 * k, Visiera.S_SCELTA, X1 - VISIERINA.x * k - 14.0 - X)


## Dove finisce la doppia riga se è scelta la `i`: fin dove arriva, e a che altezza.
func _riga_di(p: Penna, i: int) -> Vector2:
	var k := _stretta()
	return Vector2(X + p.larga(String(Mappe.dati(_mappe[i])["nome"]), _grande(p, i), Visiera.S_SCELTA), _y(i) + 31.0 * k)


func _righe(p: Penna) -> void:
	if _mappe.is_empty():
		return
	var fine := _riga_di(p, _prima).lerp(_riga_di(p, _mappe.find(_qui)), _t())
	p.righe(dal_casco(360), fine.x, fine.y)


func _disegna(p: Penna) -> void:
	SegniVisiera.testata(p, "SCEGLI LA MAPPA", X, 25)
	p.scritta(Modalita.parole()[_modo], X1, 53, 15, Visiera.S_DI_FIANCO, Visiera.ORO, Penna.DESTRA)
	var k := _stretta()
	for i in _mappe.size():
		var sua := _mappe[i] == _qui
		var luce := float(_entrate.get(_mappe[i], 0.0)) * (1.0 if Mappe.ci_si_gioca(_mappe[i], _modo) else SPENTO)
		p.visierina(Visiera.della_mappa("riflesso", _mappe[i]) if luce > 0.0 else null,
				Rect2(X1 - VISIERINA.x * k, _y(i) + 4.0 * k, VISIERINA.x * k, VISIERINA.y * k),
				Visiera.ORO if sua else Visiera.CONTORNO, 3.5 if sua else 2.0, luce)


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
		var grande := _grande(p, i)
		if cresce > 0.0 and cresce < 1.0:
			p.scritta_in_moto(String(dati["nome"]), X, base, grande, lerpf(20.0 * k, grande, cresce) / grande, Visiera.S_SCELTA, tinta)
		else:
			p.scritta(String(dati["nome"]), X, base, grande if sua else 20.0 * k, Visiera.S_SCELTA if sua else Visiera.S_NOME, tinta)
		var nota := String(_note.get(_mappe[i], ""))
		if nota != "":
			var qui := X + p.larga(String(dati["nome"]), lerpf(20.0 * k, grande, cresce), Visiera.S_SCELTA) + 12.0
			# Accanto al nome, o sotto alla riga se il nome è lungo: più in là c'è l'immagine.
			var sotto := X + p.larga(String(dati["nome"]), grande, Visiera.S_SCELTA) + 12.0 + p.larga(nota, 12.5, Visiera.S_DESCRIZIONE) > X1 - VISIERINA.x * k - 8.0
			p.scritta(nota, X if sotto else qui, _y(i) + lerpf(61.0, 69.0, cresce) * k if sotto else base, 12.5,
					Visiera.S_DESCRIZIONE, Visiera.TESTO if vale else Visiera.SPENTA)
		# I caratteri calano meno delle righe: sotto i 12 punti non si legge.
		p.scritta(String(dati.get("riga", "")) if vale else Mappe.perche_no(_mappe[i]), X, _y(i) + lerpf(46.0, 54.0, cresce) * k,
				maxf(13.5 * k, 12.0), Visiera.S_DESCRIZIONE,
				Visiera.SPENTA if not vale else Visiera.TESTO if sua else Visiera.DESCRIZIONE)


func _a_ogni_fotogramma(delta: float) -> void:
	if _quota < 1.0:
		_quota = minf(_quota + minf(delta, 0.05) / FilaVisiera.DURA, 1.0)
		_nomi.queue_redraw()
		_dietro.queue_redraw()
	for mappa in _mappe:
		var nota := Pacchetto.parola(mappa)
		if nota != _note.get(mappa, ""):
			_note[mappa] = nota
			_nomi.queue_redraw()
	if eta < SCORRE:
		return
	for mappa in _mappe:
		var c := float(_entrate.get(mappa, 0.0))
		if c < 1.0:
			_entrate[mappa] = minf(c + minf(delta, 0.05) / 0.12, 1.0)
			_davanti.queue_redraw()
			break
