class_name Sordina
extends RefCounted

## **Il dito che stava giocando non preme quello che gli compare sotto** (tappa 20, passo D, 26/12/2026). RIGIOCA sta dove
## stanno i pollici: chi sparava ancora allo scadere faceva partire un'altra partita in meno di mezzo secondo, venti volte
## su venti, e il podio non lo vedeva mai.
##
## Vale per il podio, per gli arrivi della GARA e per la schermata finale. Da quando compare è sorda per `SORDA` secondi, e
## finché le dita continuano a battere: serve un attimo di quiete. Poi si sveglia, e conta solo un **dito nuovo,
## appoggiato e alzato**. Chi batte apposta sul bottone, e non si ferma, dopo `AL_MASSIMO` secondi viene ascoltato.
##
## **Quanta quiete, lo dice il passo delle dita** (27/12/2026): con quattro decimi fissi chi saltava una volta al secondo,
## col pollice esattamente su RIGIOCA, passava fra un salto e l'altro, e il critico si è ritrovato in un'altra partita. Si
## aspetta una volta e mezza la pausa più lunga fra i suoi ultimi tocchi: per questo si ascolta anche mentre si gioca
## (`tocco` e `passa` si chiamano sempre, `comincia` quando compare).

const SORDA := 1.2
const QUIETE := 0.4
const DEL_SUO_PASSO := 1.5
## Due tocchi più lontani di così non sono un passo: chi non batte non aspetta.
const PASSO_LUNGO := 1.9
const QUANTI_PASSI := 4
const AL_MASSIMO := 4.0

var sveglia := false
var _eta := 0.0
var _quiete := 0.0
var _dito := -1
## Le pause fra gli ultimi tocchi, le più nuove in fondo.
var _passi: Array[float] = []


func comincia() -> void:
	sveglia = false
	_eta = 0.0
	_dito = -1


func passa(delta: float) -> void:
	_eta += delta
	_quiete += delta
	sveglia = sveglia or (_eta >= SORDA and _quiete >= quanta_quiete()) or _eta >= AL_MASSIMO


func quanta_quiete() -> float:
	return maxf(QUIETE, DEL_SUO_PASSO * float(_passi.max())) if not _passi.is_empty() else QUIETE


## Va chiamata per ogni tocco, anche a schermata chiusa. Vero quando si alza un dito che si è appoggiato da sveglia. Il finto
## mouse, che sul telefono raddoppia ogni tocco, non conta.
func tocco(evento: InputEvent) -> bool:
	if evento.device == InputEvent.DEVICE_ID_EMULATION \
			or not (evento is InputEventScreenTouch or evento is InputEventMouseButton):
		return false
	var quale: int = evento.index if evento is InputEventScreenTouch else 100
	if evento.pressed:
		if _quiete > PASSO_LUNGO:
			_passi.clear()
		else:
			_passi.append(_quiete)
			if _passi.size() > QUANTI_PASSI:
				_passi.pop_front()
		_quiete = 0.0
		if sveglia:
			_dito = quale
		return false
	var suo := quale == _dito
	if suo:
		_dito = -1
	return suo and not evento.is_canceled()
