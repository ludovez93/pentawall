class_name FilaVisiera
extends RefCounted

## **Le parole in fila** (Scontro, Gara, Palla; Comandi, Audio...): quella scelta è grande, le altre piccole e spente.
## La doppia riga esce dal casco, passa spenta sotto quelle che vengono prima e si accende sotto di lei; cambiando,
## corre alla parola nuova, che cresce, in due decimi di secondo.

const DURA := 0.20
const S_GRANDE := Visiera.S_SCELTA
const S_PICCOLA := Visiera.S_VOCE

var nomi: Array[String] = []
var scelta := 0
var x0 := 0.0
var x1 := 0.0
var base := 0.0
var grande := 0.0
var piccolo := 0.0
var _prima := 0
var _quota := 1.0
## La disposizione per ogni scelta: `[le x, le larghezze]`. Si rifà se cambia la misura dello schermo.
var _posti := {}
var _u := 0.0


func _init(parole: Array[String], quale: int, da: float, a: float, base_: float, grande_: float, piccolo_: float) -> void:
	nomi = parole
	scelta = quale
	_prima = quale
	x0 = da
	x1 = a
	base = base_
	grande = grande_
	piccolo = piccolo_


func scegli(quale: int, di_colpo := false) -> void:
	if quale == scelta:
		return
	_prima = scelta
	scelta = quale
	_quota = 1.0 if di_colpo else 0.0


## Va avanti; dice se si sta ancora muovendo.
func avanza(delta: float) -> bool:
	if _quota >= 1.0:
		return false
	# Un fotogramma lungo (la mappa che si prepara) non deve saltare tutto il moto.
	_quota = minf(_quota + minf(delta, 0.05) / DURA, 1.0)
	return true


func _posti_con(p: Penna, quale: int) -> Array:
	if not is_equal_approx(_u, p.u):
		_posti.clear()
		_u = p.u
	if not _posti.has(quale):
		var larghe: Array[float] = []
		var tutte := 0.0
		for i in nomi.size():
			larghe.append(p.larga(nomi[i], grande if i == quale else piccolo, S_GRANDE if i == quale else S_PICCOLA))
			tutte += larghe[i]
		var fra := (x1 - x0 - tutte) / (nomi.size() - 1)
		var ics: Array[float] = []
		var x := x0
		for i in nomi.size():
			ics.append(x)
			x += larghe[i] + fra
		_posti[quale] = [ics, larghe, fra]
	return _posti[quale]


## Le aree da toccare con la scelta di adesso, alte 46: ognuna arriva a metà strada dalla vicina.
func aree(p: Penna) -> Array[Rect2]:
	var qui := _posti_con(p, scelta)
	var fuori: Array[Rect2] = []
	for i in nomi.size():
		var da: float = qui[0][i] - (qui[2] * 0.5 if i > 0 else 0.0)
		var a: float = qui[0][i] + qui[1][i] + (qui[2] * 0.5 if i < nomi.size() - 1 else 0.0)
		fuori.append(Rect2(da, base - 34.0, a - da, 46.0))
	return fuori


func _t() -> float:
	return 1.0 - pow(1.0 - _quota, 3.0)


## Le righe, che vanno dietro al casco: `da` è dove ne escono.
func righe(p: Penna, da: float) -> void:
	var qui := _posti_con(p, scelta)
	var prima := _posti_con(p, _prima)
	var t := _t()
	var inizio := lerpf(prima[0][_prima] if _prima > 0 else da, qui[0][scelta] if scelta > 0 else da, t)
	var fine := lerpf(prima[0][_prima] + prima[1][_prima], qui[0][scelta] + qui[1][scelta], t)
	p.righe(da, inizio - 6.0, base + 7.0, Visiera.RIGA_SPENTA)
	p.righe(inizio, fine, base + 7.0)


## Le parole. `tinta`: il colore di quelle spente, per indice (oro sotto il dito).
func disegna(p: Penna, tinta: Callable) -> void:
	var qui := _posti_con(p, scelta)
	if _quota >= 1.0:
		for i in nomi.size():
			if i == scelta:
				p.scritta(nomi[i], qui[0][i], base, grande, S_GRANDE)
			else:
				p.scritta(nomi[i], qui[0][i], base, piccolo, S_PICCOLA, tinta.call(i))
		return
	var prima := _posti_con(p, _prima)
	var t := _t()
	for i in nomi.size():
		var x := lerpf(prima[0][i], qui[0][i], t)
		if i != scelta and i != _prima:
			p.scritta(nomi[i], x, base, piccolo, S_PICCOLA, Visiera.SPENTA)
			continue
		# Quanto è grande adesso, da zero a uno; di qua da metà ha le lettere leggere, di là quelle pesanti.
		var cresce := t if i == scelta else 1.0 - t
		var corpo := lerpf(piccolo, grande, cresce)
		var pesante := cresce > 0.5
		p.scritta_in_moto(nomi[i], x, base, grande if pesante else piccolo, corpo / (grande if pesante else piccolo),
				S_GRANDE if pesante else S_PICCOLA, Visiera.SPENTA.lerp(Visiera.BIANCO, cresce))
