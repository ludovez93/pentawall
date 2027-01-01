class_name Consigli
extends RefCounted

## **I consigli della prima volta** (tappa 20, C1): uno alla volta, e ognuno sparisce quando la cosa è stata fatta. Quelli
## già fatti stanno sul telefono (`Preferenze`): se la partita finisce prima, la volta dopo si riprende da lì. Che cosa vuol
## dire «fatto», e quando è il momento, lo sa l'arena (`Arena._consiglio_seguito`, `Arena._e_il_momento`).
##
## Ogni modalità ha i suoi, in fila; quelli `A_OCCASIONE` arrivano la prima volta che servono, dovunque si giochi, e mai
## mentre ce n'è un altro (passo D, 26/12/2026). **Un consiglio resta al massimo `QUANTO` secondi**: chi non lo segue lo vedeva
## anche per tre minuti. Poi se ne va, torna una volta sola, e basta.

const QUANTO := 12.0
const RIPOSO := 25.0
## Quanto si respira prima di uno `A_OCCASIONE`.
const FRA_DUE := 4.0

## Per ogni modalità che cosa fare, e perché: `[la chiave, che cosa, perché, il tasto]`. **Un tasto che ha solo il disegno si
## mostra col suo disegno** (`TastiVisiera.segno`), non si descrive: «il bottone più in alto», con la palla in mano, era LANCIA,
## e chi schivava la buttava via (critico, 27/12/2026).
const TESTI := {
	Modalita.SCONTRO: [
		["corri", "Corri e guardati intorno", "Pollice %s per correre, %s per girarti."],
		["spara", "Tieni premuto: miri e spari a raffica", "Trascina il dito per girarti. Un tocco: un dardo solo."],
		["cerchio", "Mira al cerchio bianco", "Il dardo ci mette un attimo: il cerchio è dove sarà."],
		["elimina", "Colpisci gli altri: 10 punti a colpo", "Al quinto escono: 50 punti, e un bottino da prendere."]],
	Modalita.SQUADRE: [
		["corri", "Corri e guardati intorno", "Pollice %s per correre, %s per girarti."],
		["spara", "Tieni premuto: miri e spari a raffica", "Trascina il dito per girarti. Un tocco: un dardo solo."],
		["compagni", "Segui il segno coi metri: lì si combatte", "La punta blu dice dove sono i tuoi, anche dietro ai muri."],
		["elimina", "Cinque colpi, e un arancio è fuori", "Vince chi arriva a %d, o chi ne ha di più alla fine." % Modalita.TRAGUARDO]],
	Modalita.GARA: [
		["bandiera", "Segui la freccia fino alla bandiera 1", "Sono sette, e si toccano in ordine."],
		["ferma", "Colpisci chi ti sta davanti", "Torna alla sua ultima bandiera. Vale anche per te."],
		["traguardo", "La settima bandiera è il traguardo", "Arrivato il primo, gli altri hanno 20 secondi."]],
	Modalita.PALLA: [
		["prendi", "Prendi una palla: segui la freccia", "Basta passarci sopra."],
		["porta", "Portala verso la porta", "Adesso la freccia ti porta lì."],
		["lancia", "Guarda la porta e tocca LANCIA", "Con tutti e sei i colori, la dorata chiude la partita."]],
}
## Con «Un colpo alla volta» si spara come prima, e si dice come prima (tappa 26).
const SPARA_UNO := ["spara", "Tieni premuto, trascina per mirare, lascia", "È il bottone d’oro: il dardo parte quando alzi il dito."]
const A_OCCASIONE := [
	["schiva", "Schiva i dardi", "Questo bottone: un balzo dalla parte dove corri.", "SCHIVATA"],
	["salta", "Qui si salta", "Questo bottone, correndo avanti.", "SALTA"],
	["bersaglio", "Colpisci il bersaglio", "Quelli accesi valgono 100, 200 o 400 punti."],
	["sponda", "Tira sul pannello turchese", "Il dardo rimbalza: di sponda un colpo vale il doppio."],
]

## I primi due, con cui comincia chi non ha mai giocato: finché si leggono, nella prima partita nessuno lo prende di mira (`Arena.in_quiete`).
const APERTURA: Array[String] = ["corri", "spara"]

## I primi nove si chiamavano per numero: chi li ha già visti sul suo telefono non li rivede.
const NUMERI := {"corri": 1, "spara": 2, "elimina": 3, "bandiera": 1, "ferma": 2, "traguardo": 3, "prendi": 1, "porta": 2, "lancia": 3}
## Ogni quanto si guarda se è il momento di dirne uno.
const OGNI := 0.2

var modo := Modalita.SCONTRO
## Quello che si vede, e da quanto; quanto si è già visto ognuno, quante volte, e fra quanto può tornare.
var _in_mostra := ""
var _da := 0.0
var _volte := {}
var _riposa := {}
var _pausa := 0.0
var _guarda := 0.0


## Come si chiama un consiglio sul telefono: «scontro cerchio».
static func chiave(modo_: int, quale: String) -> String:
	for uno: Array in A_OCCASIONE:
		if uno[0] == quale:
			return "sempre " + quale
	return "%s %s" % [Modalita.CHIAVI[modo_], NUMERI.get(quale, quale)]


static func visto(modo_: int, quale: String) -> bool:
	return Preferenze.visto(chiave(modo_, quale))


## Tutti quelli che possono capitare in una modalità, per nome.
static func di(modo_: int) -> Array[String]:
	var fuori: Array[String] = []
	for uno: Array in TESTI[modo_] + A_OCCASIONE:
		fuori.append(uno[0])
	return fuori


## `[che cosa, perché, il tasto da mostrare o niente]`.
static func testo(modo_: int, quale: String) -> Array:
	for uno: Array in TESTI[modo_] + A_OCCASIONE:
		if uno[0] == quale:
			if quale == "spara" and not Preferenze.a_raffica():
				uno = SPARA_UNO
			var riga := String(uno[2])
			if riga.contains("%s"):
				riga = riga % (["destro", "sinistro"] if Preferenze.mancino() else ["sinistro", "destro"])
			return [uno[1], riga, uno[3] if uno.size() > 3 else ""]
	return ["", "", ""]


## Una partita nuova: niente in mostra, ma quello che si è già visto troppo non ricomincia.
func riparti(modo_: int) -> void:
	modo = modo_
	_in_mostra = ""
	_da = 0.0
	_pausa = 0.0
	_guarda = 0.0


func in_mostra() -> String:
	return _in_mostra


## Se quelli d'apertura si stanno ancora leggendo: nessuno dei due è stato fatto, o ha già stancato.
func in_apertura() -> bool:
	return APERTURA.any(func(quale: String) -> bool: return not visto(modo, quale) and float(_riposa.get(quale, 0.0)) <= 0.0)


## Un fotogramma. `seguito` e `momento` li risponde l'arena, per nome. Rende `true` se quello in mostra è appena stato fatto.
func passa(delta: float, seguito: Callable, momento: Callable) -> bool:
	_pausa = maxf(_pausa - delta, 0.0)
	for quale: String in _riposa:
		_riposa[quale] = maxf(float(_riposa[quale]) - delta, 0.0)
	if _in_mostra != "" and visto(modo, _in_mostra):
		_in_mostra = ""
	if _in_mostra != "":
		if seguito.call(_in_mostra):
			_fatto(_in_mostra)
			return true
		_da += delta
		if _da >= QUANTO:
			_basta_cosi()
		elif not momento.call(_in_mostra, true):
			_in_mostra = ""
	_guarda -= delta
	if _in_mostra == "" and _guarda <= 0.0:
		_guarda = OGNI
		_in_mostra = _il_prossimo(seguito, momento)
	return false


func _fatto(quale: String) -> void:
	Preferenze.segna_visto(chiave(modo, quale))
	_in_mostra = ""
	_da = 0.0
	_pausa = FRA_DUE


## Dodici secondi, e nessuno l'ha seguito: la prima volta si riposa e torna, la seconda non torna più.
func _basta_cosi() -> void:
	var quale := _in_mostra
	_volte[quale] = int(_volte.get(quale, 0)) + 1
	_fatto(quale) if int(_volte[quale]) >= 2 else _riposati(quale)


func _riposati(quale: String) -> void:
	_riposa[quale] = RIPOSO
	_in_mostra = ""
	_da = 0.0
	_pausa = FRA_DUE


func _il_prossimo(seguito: Callable, momento: Callable) -> String:
	for i in (TESTI[modo] as Array).size() + A_OCCASIONE.size():
		var occasione: int = i - (TESTI[modo] as Array).size()
		var quale: String = TESTI[modo][i][0] if occasione < 0 else A_OCCASIONE[occasione][0]
		if visto(modo, quale) or float(_riposa.get(quale, 0.0)) > 0.0 or (occasione >= 0 and _pausa > 0.0):
			continue
		if seguito.call(quale):
			# Già fatto da solo, senza che nessuno glielo dicesse.
			Preferenze.segna_visto(chiave(modo, quale))
		elif momento.call(quale, false):
			return quale
	return ""
