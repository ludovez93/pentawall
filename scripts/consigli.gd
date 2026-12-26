class_name Consigli
extends RefCounted

## **Tre consigli per modalità, solo la prima volta** (tappa 20, C1): uno alla volta, e ognuno sparisce quando la cosa è
## stata fatta. Quelli già fatti stanno sul telefono (`Preferenze`): se la partita finisce prima, la volta dopo si
## riprende da lì. Che cosa vuol dire «fatto» lo sa l'arena (`Arena._segui_i_consigli`).

## Per ogni modalità tre coppie: che cosa fare, e perché.
const TESTI := {
	Modalita.SCONTRO: [
		["Corri e guardati intorno", "Pollice %s per correre, %s per girarti."],
		["Tieni premuto, trascina per mirare, lascia", "È il bottone d’oro: il dardo parte quando alzi il dito."],
		["Colpisci gli altri: 25 punti a colpo", "Al terzo escono e lasciano un bottino: prendilo."]],
	Modalita.GARA: [
		["Segui la freccia fino alla bandiera 1", "Sono sette, e si toccano in ordine."],
		["Colpisci chi ti sta davanti", "Torna alla sua ultima bandiera. Vale anche per te."],
		["La settima bandiera è il traguardo", "Arrivato il primo, gli altri hanno 20 secondi."]],
	Modalita.PALLA: [
		["Prendi una palla: segui la freccia", "Basta passarci sopra."],
		["Portala verso la porta", "Adesso la freccia ti porta lì."],
		["Guarda la porta e tocca LANCIA", "Segna tutti e sei i colori: poi arriva la dorata."]],
}

var modo := Modalita.SCONTRO


static func chiave(modo_: int, quale: int) -> String:
	return "%s %d" % [Modalita.NOMI[modo_].to_lower(), quale + 1]


## Quale consiglio tocca adesso: il primo non ancora fatto, o -1 se non ce n'è più.
func quale() -> int:
	for i in (TESTI[modo] as Array).size():
		if not Preferenze.visto(chiave(modo, i)):
			return i
	return -1


func fatto(quale_: int) -> void:
	Preferenze.segna_visto(chiave(modo, quale_))


static func testo(modo_: int, quale_: int) -> Array:
	var coppia: Array = TESTI[modo_][quale_]
	var riga := String(coppia[1])
	if riga.contains("%s"):
		riga = riga % (["destro", "sinistro"] if Preferenze.mancino() else ["sinistro", "destro"])
	return [coppia[0], riga]
