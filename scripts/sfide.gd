class_name Sfide
extends RefCounted

## **Le sfide del giorno** (2/01/2027, tappa 29, lavoro 7): tre al giorno, una facile, una media e una difficile. Le decide la data del
## telefono: sono le stesse per tutta la giornata, per tutti, e cambiano a mezzanotte. Il premio è esperienza (`Preferenze.segna_la_partita`).
##
## Ognuna si può fare **in ogni modalità e in ogni mappa**, in una o due partite, così nessuna obbliga a cambiare quello che si è scelto sulla Home;
## nessuna si fa aprendo il gioco e basta. Contano solo le partite finite, e una partita vale per il giorno in cui è cominciata: chi passa la
## mezzanotte in campo finisce le sfide che aveva letto.
##
## Da fermo (le funzioni `static`) sono l'elenco e quello che è salvato; un oggetto `Sfide` è il conto di una partita, e lo tiene l'arena.

const FACILI := [
	{"voce": "colpi", "serve": 12, "nome": "Scalda la mano", "testo": "Metti a segno dodici colpi, anche in più partite."},
	{"voce": "partite", "serve": 2, "nome": "Ancora una", "testo": "Finisci due partite."},
	{"voce": "potenziamenti", "serve": 3, "nome": "Fai scorta", "testo": "Raccogli tre potenziamenti, anche in più partite."},
	{"voce": "subito", "serve": 1, "nome": "Subito dentro", "testo": "Colpisci un avversario nei primi trenta secondi."},
	{"voce": "vicini", "serve": 1, "nome": "Uno, due", "testo": "Metti a segno due colpi in cinque secondi."},
]
const MEDIE := [
	{"voce": "eliminazioni", "serve": 4, "nome": "Quattro fuori", "testo": "Elimina quattro avversari, anche in più partite."},
	{"voce": "rivincita", "serve": 1, "nome": "La rivincita", "testo": "Elimina chi ti ha eliminato, nella stessa partita."},
	{"voce": "lontano", "serve": 1, "nome": "Da lontano", "testo": "Colpisci un avversario a più di venti metri."},
	{"voce": "pulito", "serve": 1, "nome": "Senza un graffio", "testo": "Metti a segno tre colpi di fila senza prenderne."},
]
const DIFFICILI := [
	{"voce": "vinta", "serve": 1, "nome": "In cima", "testo": "Vinci una partita."},
	{"voce": "diversi", "serve": 1, "nome": "Cinque facce", "testo": "Colpisci cinque avversari diversi nella stessa partita."},
	{"voce": "preciso", "serve": 1, "nome": "Occhio fino", "testo": "Finisci una partita con un tiro su cinque a segno, e almeno venti tiri."},
	{"voce": "di_fila", "serve": 1, "nome": "Tutto d’un fiato", "testo": "Elimina due avversari senza farti eliminare in mezzo."},
	{"voce": "podio", "serve": 1, "nome": "Sul podio", "testo": "Arriva fra i primi tre. A squadre, vinci."},
	{"voce": "doppietta", "serve": 1, "nome": "Doppietta", "testo": "Elimina due avversari in venti secondi."},
	{"voce": "duro", "serve": 1, "nome": "Osso duro", "testo": "Elimina qualcuno, e fatti eliminare tre volte al massimo."},
]
## Cinque, quattro e sette: la stessa sfida non torna mai il giorno dopo, e gli stessi tre insieme tornano dopo 140 giorni. Chi ne aggiunge una
## tenga i tre numeri senza divisori in comune.
const ELENCHI := [FACILI, MEDIE, DIFFICILI]
const PREMI := [50, 100, 150]

const SUBITO := 30.0
const VICINI := 5.0
const DOPPIETTA := 20.0
const LONTANO := 20.0
const PULITI := 3
const DIVERSI := 5
const TIRI := 20
const UNO_SU := 5
const USCITE := 3

## Nel profilo (`Preferenze.PROFILO`): a che punto sono quelle di un giorno, `{"giorno", "fatto": [n, n, n]}`, e i premi già presi, giorno per giorno
## (`{"2027-01-02": 5}`: un bit per sfida). **I premi non si dimenticano mai**: chi rimette indietro la data ritrova le sfide di quel giorno già premiate.
const A_CHE_PUNTO := "sfide"
const PRESI := "sfide_prese"

## I collaudi ci mettono la data che vogliono; vuota è quella del telefono.
static var data_finta := ""


static func oggi() -> String:
	return data_finta if data_finta != "" else Time.get_date_string_from_system()


## Le tre di un giorno (`2027-01-02`), dalla facile alla difficile.
static func del_giorno(giorno: String) -> Array[Dictionary]:
	var quale := floori(Time.get_unix_time_from_datetime_string(giorno + "T00:00:00") / 86400.0)
	var fuori: Array[Dictionary] = []
	for elenco: Array in ELENCHI:
		fuori.append(elenco[posmod(quale, elenco.size())])
	return fuori


## A che punto sono le tre di un giorno: quanto si è fatto, e se il premio è già stato preso.
static func a_che_punto(giorno: String) -> Array[Dictionary]:
	var tre := del_giorno(giorno)
	var salvate: Variant = Preferenze._dati().get_value(Preferenze.PROFILO, A_CHE_PUNTO, {})
	var fatto: Variant = salvate.get("fatto") if salvate is Dictionary and str(salvate.get("giorno", "")) == giorno else []
	var prese := _prese(giorno)
	var fuori: Array[Dictionary] = []
	for i in tre.size():
		var serve := int(tre[i]["serve"])
		var n: Variant = fatto[i] if fatto is Array and i < fatto.size() else 0
		var presa := bool(prese & (1 << i))
		fuori.append({"nome": tre[i]["nome"], "testo": tre[i]["testo"], "serve": serve, "premio": PREMI[i], "presa": presa,
				"fatto": serve if presa else clampi(int(n), 0, serve - 1) if n is int or n is float and is_finite(n) else 0})
	return fuori


static func _prese(giorno: String) -> int:
	var tutte: Variant = Preferenze._dati().get_value(Preferenze.PROFILO, PRESI, {})
	var mie: Variant = tutte.get(giorno, 0) if tutte is Dictionary else 0
	return int(mie) if mie is int else 0


## Una partita finita, coi suoi `numeri`: le sfide vanno avanti e i premi si prendono, una volta sola. Rende quelle che si sono mosse,
## `{"nome", "fatto", "serve", "premio", "presa"}`. Non salva: lo fa `Preferenze.segna_la_partita`, tutto insieme.
static func segna(giorno: String, numeri: Dictionary) -> Array[Dictionary]:
	var tre := del_giorno(giorno)
	var prima := a_che_punto(giorno)
	var mosse: Array[Dictionary] = []
	var fatto := []
	var prese := _prese(giorno)
	for i in tre.size():
		var s := prima[i]
		var piu := 0 if s["presa"] else maxi(int(numeri.get(tre[i]["voce"], 0)), 0)
		s["fatto"] = mini(int(s["fatto"]) + piu, int(s["serve"]))
		fatto.append(s["fatto"])
		if piu > 0:
			s["presa"] = s["fatto"] == s["serve"]
			prese |= int(s["presa"]) << i
			mosse.append(s)
	var dati := Preferenze._dati()
	dati.set_value(Preferenze.PROFILO, A_CHE_PUNTO, {"giorno": giorno, "fatto": fatto})
	if prese != _prese(giorno):
		var salvate: Variant = dati.get_value(Preferenze.PROFILO, PRESI, {})
		var tutte: Dictionary = salvate if salvate is Dictionary else {}
		tutte[giorno] = prese
		dati.set_value(Preferenze.PROFILO, PRESI, tutte)
	return mosse


# ------------------------------------------------------------------ il conto di una partita

## Il giorno in cui è cominciata.
var giorno := oggi()
var potenziamenti := 0

var _subito := 0
var _vicini := 0
var _lontano := 0
var _pulito := 0
var _rivincita := 0
var _doppietta := 0
var _di_fila := 0
var _colpiti := {}
var _mi_hanno_eliminato := {}
var _senza_prenderne := 0
var _eliminati_di_fila := 0
var _uscite := 0
var _ultimo_colpo := -INF
var _ultima_eliminazione := -INF


## Un colpo tuo a segno: `chi` è la riga di chi l'ha preso, `lontano` i metri, `quando` i secondi dal via.
func a_segno(chi: int, lontano: float, quando: float) -> void:
	_colpiti[chi] = true
	_subito = maxi(_subito, int(quando <= SUBITO))
	_lontano = maxi(_lontano, int(lontano > LONTANO))
	_vicini = maxi(_vicini, int(quando - _ultimo_colpo <= VICINI))
	_ultimo_colpo = quando
	_senza_prenderne += 1
	_pulito = maxi(_pulito, int(_senza_prenderne >= PULITI))


func preso() -> void:
	_senza_prenderne = 0


func eliminato(chi: int, quando: float) -> void:
	_rivincita = maxi(_rivincita, int(_mi_hanno_eliminato.has(chi)))
	_doppietta = maxi(_doppietta, int(quando - _ultima_eliminazione <= DOPPIETTA))
	_ultima_eliminazione = quando
	_eliminati_di_fila += 1
	_di_fila = maxi(_di_fila, int(_eliminati_di_fila >= 2))


func uscito(per_colpa_di: int) -> void:
	_uscite += 1
	_eliminati_di_fila = 0
	_mi_hanno_eliminato[per_colpa_di] = true


## Tutti i numeri della partita finita, una voce per sfida.
func numeri(colpi: int, tiri: int, eliminazioni: int, vinta: bool, sul_podio: bool) -> Dictionary:
	return {"partite": 1, "colpi": colpi, "eliminazioni": eliminazioni, "potenziamenti": potenziamenti, "subito": _subito, "vicini": _vicini,
			"lontano": _lontano, "pulito": _pulito, "rivincita": _rivincita, "doppietta": _doppietta, "di_fila": _di_fila,
			"diversi": int(_colpiti.size() >= DIVERSI), "preciso": int(tiri >= TIRI and colpi * UNO_SU >= tiri),
			"duro": int(eliminazioni >= 1 and _uscite <= USCITE), "vinta": int(vinta), "podio": int(sul_podio)}
