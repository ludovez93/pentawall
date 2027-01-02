class_name VisieraPersonaggi
extends SchermataVisiera

## **I personaggi**: i caschi in fila, sei per volta. Toccandone uno lo si vede a figura intera, e lì si sceglie (`VisieraPersona`): sono aperti
## tutti da subito. Chi si è scelto ha il nome sulle righe d'oro, e sotto «Sei tu».

signal chiusa
## Si è toccato un casco: chi è (`Corpo.PERSONAGGI`), come si chiama e la sua riga.
signal aperto(chi: String, nome: String, riga: String)

## Dove poggiano, tutti alla stessa altezza.
const PIEDE := 282.0
## Chi, la sua riga, il centro del casco, quanto è larga l'immagine, di quanto sale oltre le altre (in novecentesimi) e
## quanto è grande il nome. Le corna di TORO passano accanto al titolo: più largo di così gli finiscono dietro. La prima è la divisa di chi non ha mai
## scelto, «TU» nel resto del gioco; scelto un altro, è STELLA che entra al suo posto.
const SCHIERA := [
	["tu", "Stella", "La stella.", 146.0, 380.0, 0.0, 36.0],
	["toro", "Toro", "Le corna. Non arretra mai.", 338.0, 274.0, 0.0, 26.0],
	["brace", "Brace", "Il fuoco.", 503.0, 250.0, 190.0, 18.0],
	["lampo", "Lampo", "La saetta.", 595.0, 250.0, 60.0, 18.0],
	["quarzo", "Quarzo", "I cristalli.", 687.0, 250.0, 90.0, 18.0],
	["nebbia", "Nebbia", "La nuvola.", 776.0, 250.0, 0.0, 18.0],
]
## Gli altri sei, che si incontrano solo nel castello grande. ONDA e RAME hanno il casco di QUARZO e di LAMPO coi colori della
## squadra, perché in campo li hanno così (`Corpo.PRESTATI`): **un corpo loro non c'è**, quindi si guardano e basta.
const ALTRI := [
	["corvo", "Corvo", "Le ali.", 200.0, 323.0, 190.0, 18.0],
	["gelo", "Gelo", "Il ghiaccio.", 322.0, 200.0, 190.0, 18.0],
	["duna", "Duna", "Il turbante.", 431.0, 200.0, 190.0, 18.0],
	["mosto", "Mosto", "La botte.", 562.0, 200.0, 190.0, 18.0],
	["onda", "Onda", "Blu.", 697.0, 200.0, 90.0, 18.0],
	["rame", "Rame", "Arancio.", 801.0, 200.0, 60.0, 18.0],
]
const GRUPPI := [SCHIERA, ALTRI]
const X := 62.0
const X1 := 812.0
## Dove finisce la nuvola di NEBBIA, che esce dalla fila.
const FIN_DOVE := 858.0
## Chi non si può scegliere è più spento.
const SPENTO := 0.45
const STRETTO := 24.0

var _indietro: BottoneVisiera
var _bottoni: Array[BottoneVisiera] = []
var _foglio: Control
var _gruppo := 0
var _altri: BottoneVisiera


func _init() -> void:
	super()
	_indietro = posa_l_indietro()
	_indietro.pressed.connect(func() -> void: chiusa.emit())
	for i in SCHIERA.size():
		_bottoni.append(posa(BottoneVisiera.area(SCHIERA[i][1]), 0, 0, 0, 0))
		_bottoni[i].pressed.connect(func() -> void: aperto.emit(_chi(i), GRUPPI[_gruppo][i][1], GRUPPI[_gruppo][i][2]))
	_altri = posa(BottoneVisiera.area("Gli altri sei"), 0, 0, 0, 0)
	_altri.pressed.connect(func() -> void: mostra_il_gruppo(1 - _gruppo))
	_foglio = foglio(_disegna_le_scritte)


## Si apre sulla fila dove c'è chi si è scelto.
func prepara(mappa: String) -> void:
	muro = Visiera.della_mappa("stanza", mappa)
	_ferma_il_muro()
	mostra_il_gruppo(0 if SCHIERA.any(func(c: Array) -> bool: return String(c[0]).to_upper() == Preferenze.personaggio()) else 1)


func _chi(i: int) -> String:
	return String(GRUPPI[_gruppo][i][0]).to_upper()


func mostra_il_gruppo(quale: int) -> void:
	_gruppo = quale
	for i in _bottoni.size():
		_bottoni[i].set_meta("nome", GRUPPI[quale][i][1])
		_bottoni[i].visible = Corpo.PERSONAGGI.has(_chi(i))
	_altri.set_meta("nome", _di_la())
	_disponi()
	ridisegna()


## La parola che porta all'altro gruppo.
func _di_la() -> String:
	return "Gli altri sei" if _gruppo == 0 else "I primi sei"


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
	if _altri != null and _si_dispone():
		for i in _bottoni.size():
			var mezzo := (52.0 if _gruppo == 1 else 93.0 if i < 2 else 44.0) * _stretta()
			_bottoni[i].posto = Rect2(_x(GRUPPI[_gruppo][i][3]) - mezzo, 84.0, mezzo * 2.0, 270.0)
		_altri.posto = Rect2(_x(X1) - 140.0, 355.0, 150.0, 46.0)
	super()


# ------------------------------------------------------------------ il disegno

func _disegna(p: Penna) -> void:
	# Dall'ultimo al primo: le corna di TORO passano dietro a TU.
	for i in range(_bottoni.size() - 1, -1, -1):
		var chi: Array = GRUPPI[_gruppo][i]
		var immagine := Visiera.immagine("schiera_" + String(chi[0]))
		if immagine == null:
			continue
		var k: float = chi[4] / 900.0 * _stretta()
		var luce := (1.35 if _bottoni[i].is_pressed() else 1.0) if _bottoni[i].visible else SPENTO
		_davanti.draw_texture_rect(immagine, p.riquadro(_x(chi[3]) - 414.0 * k, PIEDE - (783.0 + chi[5]) * k,
				900.0 * k, (900.0 + chi[5]) * k), false, Color(luce, luce, luce))


func _disegna_le_scritte(p: Penna) -> void:
	SegniVisiera.testata(p, "PERSONAGGI", maxf(_x(X), INDIETRO.end.x + 8.0 - scarto()), 27)
	p.righe(_x(X), _x(X1), 325, Visiera.RIGA_SPENTA)
	for i in _bottoni.size():
		var chi: Array = GRUPPI[_gruppo][i]
		# Il primo ha il casco più grande, e il nome comincia dal margine.
		var primo: bool = chi[0] == "tu"
		var tu := _chi(i) == Preferenze.personaggio()
		var x := _x(X) if primo else _x(chi[3])
		var lato := Penna.SINISTRA if primo else Penna.CENTRO
		var larga := p.scritta(chi[1], x, 318, chi[6], Visiera.S_SCELTA if tu else Visiera.S_VOCE, Visiera.BIANCO if _bottoni[i].visible else Visiera.SPENTA, lato)
		if tu:
			p.righe(x if primo else x - larga * 0.5, x + larga * (1.0 if primo else 0.5), 325)
		p.scritta("Sei tu" if tu else chi[2], x, 350, 13.5, Visiera.S_FORTE if tu else Visiera.S_DESCRIZIONE, Visiera.ORO if tu else Visiera.TESTO, lato)
	p.scritta("Toccane uno per vederlo intero e sceglierlo." if _gruppo == 0 else "Onda e Rame giocano solo a squadre, col corpo di Quarzo e di Lampo.", _x(X), 383, 13.5,
			Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	p.scritta(_di_la(), _x(X1) - 18.0, 383, 13.5, Visiera.S_PICCOLA, _altri.tinta(), Penna.DESTRA)
	SegniVisiera.avanti(p, _x(X1) - 14.0, 383.5, _altri.tinta())

