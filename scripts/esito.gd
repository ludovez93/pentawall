class_name Esito
extends RefCounted

## **Che cosa si dice a fine partita** (tappa 20, passo C1, 26/12/2026): il posto, perché è finita, la
## tabella dei sei e le tre righe su chi ha giocato. Solo parole e numeri, niente schermo: le mostra
## `Visiera` (`VisieraFine`), i conti arrivano dall'arena e i record da `Preferenze`.

## Quanti secondi restano agli altri quando il primo arriva: sta qui perché lo dicono anche le parole.
const ULTIMI := 20.0


## «TORO» com'è scritto in una frase: «Toro».
static func nome(di: String) -> String:
	return di.substr(0, 1).to_upper() + di.substr(1).to_lower()


static func titolo(posto: int) -> String:
	return "HAI VINTO!" if posto <= 1 else "%d° POSTO" % posto


## Chi sta in testa a pari punti con altri, detto con la regola vera (`Arena.classifica`): passa chi ne ha eliminati di più, e a pari
## anche di quelli chi è entrato prima in campo (tu entri sempre per primo). Vuoto, se in testa ce n'è uno solo.
static func a_pari_punti(righe: Array) -> String:
	if righe.size() < 2 or int(righe[0]["punti"]) <= 0 or int(righe[1]["punti"]) != int(righe[0]["punti"]):
		return ""
	var pari := righe.filter(func(r: Dictionary) -> bool: return int(r["punti"]) == int(righe[0]["punti"]))
	if String(righe[0]["nome"]) == "TU":
		var perche := "ne hai eliminati di più" if _decidono_gli_eliminati(righe) else "sei entrato prima in campo"
		return ("A pari punti con %s: vinci tu, %s." % [nome(String(righe[1]["nome"])), perche]) if pari.size() == 2 \
				else "A pari punti con altri %d: vinci tu, %s." % [pari.size() - 1, perche]
	return ("%s e %s a pari punti: vince chi %s." % [nome(String(righe[0]["nome"])), nome(String(righe[1]["nome"])), _chi_passa(righe)]) \
			if pari.size() == 2 else "%s e altri %d a pari punti: vince chi %s." % [
			nome(String(righe[0]["nome"])), pari.size() - 1, _chi_passa(righe)]


static func _decidono_gli_eliminati(righe: Array) -> bool:
	return int(righe[0].get("eliminazioni", 0)) != int(righe[1].get("eliminazioni", 0))


static func _chi_passa(righe: Array) -> String:
	return "ne ha eliminati di più" if _decidono_gli_eliminati(righe) else "è entrato prima in campo"


## Perché è finita. `righe` è la classifica; `dorata` chi ha segnato la palla che chiude («TU» se sei tu);
## `arrivati` quanti sono arrivati in fondo alla GARA.
static func motivo(modo: int, righe: Array, posto: int, dorata := "", arrivati := 0) -> String:
	var primo := nome(String(righe[0]["nome"])) if not righe.is_empty() else ""
	if modo == Modalita.GARA:
		if arrivati <= 0:
			return "Tempo scaduto: nessuno è arrivato, contano le bandiere prese."
		if posto <= 1:
			return "Sei arrivato per primo. Gli altri avevano %d secondi." % int(ULTIMI)
		return "Ha vinto %s. Gli altri avevano %d secondi per arrivare." % [primo, int(ULTIMI)]
	if dorata != "":
		var gol := "Gol dorato tuo: partita finita." if dorata == "TU" \
				else "Gol dorato di %s: partita finita." % nome(dorata)
		# Chi segna la dorata può non essere chi ha più punti: allora si dice anche chi ha vinto.
		if a_pari_punti(righe) != "":
			return gol.replace("partita finita.", "a pari punti vince chi %s." % _chi_passa(righe))
		if String(righe[0]["nome"]) == dorata:
			return gol
		return gol + (" Hai più punti di tutti." if posto <= 1 else " Ha più punti %s." % primo)
	if not righe.is_empty() and int(righe[0]["punti"]) <= 0:
		return "Tempo scaduto: nessuno ha fatto punti."
	if a_pari_punti(righe) != "":
		return a_pari_punti(righe)
	return "Tempo scaduto: hai più punti di tutti." if posto <= 1 \
			else "Tempo scaduto: %s ha più punti di tutti." % primo


## Chi ha vinto, sotto alla parola grande del momento finale (`Arena.MOMENTO`).
static func chi_ha_vinto(modo: int, righe: Array, dorata := "", arrivati := 0) -> String:
	if dorata != "":
		return "Chiudi tu la partita!" if dorata == "TU" else "%s chiude la partita." % nome(dorata)
	if modo == Modalita.GARA and arrivati <= 0:
		return "Contano le bandiere prese."
	var primo: Dictionary = righe[0]
	return "Hai vinto tu!" if bool(primo["tu"]) else "Vince %s." % nome(String(primo["nome"]))


# ------------------------------------------------------------------ a squadre

## `chi`: 0 i blu, come chi gioca, 1 gli arancio, meno uno nessuno.
static func titolo_a_squadre(chi: int) -> String:
	return "PAREGGIO" if chi < 0 else "AVETE VINTO!" if chi == 0 else "VINCONO GLI ARANCIO"


static func che_squadra_ha_vinto(chi: int) -> String:
	return "Pareggio: non vince nessuno." if chi < 0 else "Vincono i blu: avete vinto!" if chi == 0 else "Vincono gli arancio."


static func motivo_a_squadre(punti: Array[int], a_tempo: bool) -> String:
	if punti[0] == punti[1]:
		return "Tempo scaduto: %d a %d, non ha vinto nessuno." % [punti[0], punti[1]]
	var chi := "I blu" if punti[0] > punti[1] else "Gli arancio"
	if a_tempo:
		return "Tempo scaduto: %s sono davanti, %d a %d." % [chi.to_lower(), maxi(punti[0], punti[1]), mini(punti[0], punti[1])]
	return "%s sono arrivati per primi a %d eliminati." % [chi, maxi(punti[0], punti[1])]


## Un tempo di gara ai decimi: «1:05,2».
static func tempo(secondi: float) -> String:
	var decimi := int(round(secondi * 10.0))
	return "%d:%02d,%d" % [decimi / 600, decimi / 10 % 60, decimi % 10]


static func bandiere(quante: int) -> String:
	return "1 bandiera" if quante == 1 else "%d bandiere" % quante


static func colpi(quanti: int) -> String:
	return "1 colpo a segno" if quanti == 1 else "%d colpi a segno" % quanti


## Le tre righe su di te. `numeri`: i conti di questa partita (`punti`, `gol`, `tempo`, `colpi`);
## `prima`: quello che ha risposto `Preferenze.segna_la_partita`. La prima riga è quella in oro.
static func su_di_te(modo: int, numeri: Dictionary, prima: Dictionary) -> Array[String]:
	var fuori: Array[String] = []
	var tuoi := int(numeri["colpi"])
	var era := int(prima["colpi"]["prima"])
	if tuoi == 0:
		fuori.append("Nessun colpo a segno." if era == 0 else "0 colpi a segno: il tuo record è %d." % era)
	elif bool(prima["colpi"]["nuovo"]):
		fuori.append(colpi(tuoi) + (": il tuo primo record!" if era == 0 else ": nuovo record!"))
		if era > 0 and modo != Modalita.PALLA:
			fuori.append("Prima era %d." % era)
	elif tuoi == era:
		fuori.append(colpi(tuoi) + ": il tuo record.")
	else:
		fuori.append(colpi(tuoi) + ": il tuo record è %d." % era)
	match modo:
		Modalita.GARA:
			fuori.append_array(_sul_tempo(float(numeri["tempo"]), prima["tempo"]))
		Modalita.PALLA:
			fuori.append(_sul_conto("gol", int(numeri["gol"]), prima["gol"]))
			fuori.append(_sul_conto("punti", int(numeri["punti"]), prima["punti"]))
		Modalita.SQUADRE:
			var detto := _sul_conto("eliminati", int(numeri["eliminazioni"]), prima["eliminazioni"])
			fuori.append("1 eliminato" + detto.trim_prefix("1 eliminati") if detto.begins_with("1 eliminati") else detto)
		_:
			fuori.append(_sul_conto("punti", int(numeri["punti"]), prima["punti"]))
	var piene: Array[String] = []
	for riga in fuori:
		if riga != "" and piene.size() < 3:
			piene.append(riga)
	return piene


static func _sul_conto(cosa: String, quanti: int, prima: Dictionary) -> String:
	var era := int(prima["prima"])
	if bool(prima["nuovo"]):
		return "%d %s: il tuo primo record!" % [quanti, cosa] if era == 0 \
				else "%d %s: nuovo record, era %d." % [quanti, cosa, era]
	return "" if era == 0 else "Il record di %s resta %d." % [cosa, era]


static func _sul_tempo(adesso: float, prima: Dictionary) -> Array[String]:
	var era := float(prima["prima"])
	if bool(prima["nuovo"]):
		if era <= 0.0:
			return ["%s: il tuo primo tempo!" % tempo(adesso)]
		return ["Nuovo tempo migliore: era %s." % tempo(era)]
	if era <= 0.0:
		return ["Per un tempo servono 7 bandiere."]
	var resta: Array[String] = ["Il tuo tempo migliore resta %s." % tempo(era)]
	if adesso > 0.0:
		var in_piu := int(round(adesso - era))
		resta.append("Oggi meno di un secondo in più." if in_piu == 0
				else "Oggi 1 secondo in più." if in_piu == 1 else "Oggi %d secondi in più." % in_piu)
	return resta
