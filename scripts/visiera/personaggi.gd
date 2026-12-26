class_name VisieraPersonaggi
extends SchermataVisiera

## **I personaggi**: i sei caschi in fila. TU e TORO ci sono; gli altri quattro stanno in ombra finché non arrivano i loro.
## Per ora non si sceglie, e c'è scritto. Toccandone uno la sua luce si accende e si rispegne.
##
## **Quando arriva un casco vero** si cambia `schiera_<nome>.webp` e la riga di `SCHIERA`: `luce` da «ombra» a «c'è».

signal chiusa

## Chi, la sua riga, il centro del casco e quanto è larga l'immagine, dove poggia, di quanto l'immagine sale oltre le altre
## (in novecentesimi), e se è ancora in ombra. Misure di `misure-A.md`.
const SCHIERA := [
	["tu", "Tu", "La stella. Sei tu.", 146.0, 380.0, 282.0, 0.0, false],
	["toro", "Toro", "Le corna. Non arretra mai.", 338.0, 300.0, 282.0, 0.0, false],
	["brace", "Brace", "Il fuoco.", 503.0, 250.0, 268.0, 45.0, true],
	["lampo", "Lampo", "La saetta.", 595.0, 250.0, 268.0, 45.0, true],
	["quarzo", "Quarzo", "I cristalli.", 687.0, 250.0, 268.0, 0.0, true],
	["nebbia", "Nebbia", "La nuvola.", 776.0, 250.0, 268.0, 0.0, true],
]
const X := 62.0
const X1 := 812.0
## Dove finisce la nuvola di NEBBIA, che esce dalla fila.
const FIN_DOVE := 844.0
## Quanto dura il lampo di luce di chi si tocca.
const LAMPO := 0.55
const STRETTO := 24.0

var _indietro: BottoneVisiera
var _bottoni: Array[BottoneVisiera] = []
var _luci := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _foglio: Control


func _init() -> void:
	super()
	_indietro = posa(BottoneVisiera.area("Indietro"), 48, 21, 44, 44)
	_indietro.pressed.connect(func() -> void: chiusa.emit())
	for i in SCHIERA.size():
		_bottoni.append(posa(BottoneVisiera.area(SCHIERA[i][1]), 0, 0, 0, 0))
		_bottoni[i].pressed.connect(func() -> void: _luci[i] = 1.0)
	_foglio = foglio(_disegna_le_scritte)


func prepara(mappa: String) -> void:
	muro = Visiera.della_mappa("stanza", mappa)
	_ferma_il_muro()
	_luci.fill(0.0)
	_disponi()
	ridisegna()


# ------------------------------------------------------------------ su schermi di ogni larghezza

## Qui le cose vanno da un bordo all'altro: su uno schermo più stretto prima si mangiano i margini, poi si stringe la fila.
func _margine() -> float:
	return maxf(X + scarto() * 0.5, STRETTO)


func _stretta() -> float:
	return minf((Visiera.largo(size) - _margine() - 8.0) / (FIN_DOVE - X), 1.0)


## Una x del disegno al suo posto: `scarto` si toglie perché penna e bottoni lo rimettono.
func _x(x: float) -> float:
	return _margine() + (x - X) * _stretta() - scarto()


func _disponi() -> void:
	if _bottoni.size() == SCHIERA.size() and _si_dispone():
		_indietro.posto.position.x = _x(X) - 14.0
		for i in SCHIERA.size():
			var mezzo := (93.0 if not SCHIERA[i][7] else 44.0) * _stretta()
			var cima := 130.0 if SCHIERA[i][7] else 84.0
			_bottoni[i].posto = Rect2(_x(SCHIERA[i][3]) - mezzo, cima, mezzo * 2.0, 374.0 - cima)
	super()


# ------------------------------------------------------------------ il disegno

func _disegna(p: Penna) -> void:
	# Dall'ultimo al primo: le corna di TORO passano dietro a TU.
	for i in range(SCHIERA.size() - 1, -1, -1):
		var chi: Array = SCHIERA[i]
		var immagine := Visiera.immagine("schiera_" + String(chi[0]))
		if immagine == null:
			continue
		var k: float = chi[4] / 900.0 * _stretta()
		var luce := 1.0 + (1.3 if chi[7] else 0.35) * _luci[i]
		_davanti.draw_texture_rect(immagine, p.riquadro(_x(chi[3]) - 414.0 * k, chi[5] - (783.0 + chi[6]) * k,
				900.0 * k, (900.0 + chi[6]) * k), false, Color(luce, luce, luce))


func _disegna_le_scritte(p: Penna) -> void:
	SegniVisiera.testata(p, "PERSONAGGI", _x(X), 27, _indietro.tinta())
	p.righe(_x(X), _x(X1), 325, Visiera.RIGA_SPENTA)
	for i in SCHIERA.size():
		var chi: Array = SCHIERA[i]
		var x := _x(X) if i == 0 else _x(chi[3])
		var lato := Penna.SINISTRA if i == 0 else Penna.CENTRO
		var ombra: bool = chi[7]
		if i == 0:
			p.righe(x, x + p.scritta(chi[1], x, 318, 36, Visiera.S_SCELTA), 325)
		else:
			p.scritta(chi[1], x, 318, 18 if ombra else 26, Visiera.S_VOCE, Visiera.SPENTA if ombra else Visiera.BIANCO, lato)
		p.scritta(chi[2], x, 350, 13.5, Visiera.S_DESCRIZIONE, Visiera.SPENTA if ombra else Visiera.TESTO, lato)
		if ombra:
			p.scritta("In arrivo", x, 369, 13.5, Visiera.S_FORTE, Visiera.ORO, lato)
	p.scritta("Presto potrai scegliere con chi giocare.", _x(X), 378, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


func _a_ogni_fotogramma(delta: float) -> void:
	for i in _luci.size():
		if _luci[i] > 0.0:
			_luci[i] = maxf(_luci[i] - delta / LAMPO, 0.0)
			_davanti.queue_redraw()
