class_name VisieraClassifica
extends VisieraSotto

## **La classifica**: il livello, le partite e i record di chi gioca, modalità per modalità, letti da `Preferenze`. Dove un record non c'è ancora si
## dice che cosa fare per averlo, mai uno zero. La classifica con gli altri giocatori deve ancora arrivare, e lo dice.

## Per modalità: la voce che conta, sotto che cosa si scrive, e che cosa fare finché non c'è.
const VOCI := {
	Modalita.SCONTRO: ["punti", "punti in una partita", "Gioca uno Scontro: qui resta il tuo punteggio migliore."],
	Modalita.GARA: ["tempo", "secondi per sette bandiere", "Arriva in fondo a una Gara: qui resta il tuo tempo migliore."],
	Modalita.PALLA: ["gol", "gol in una partita", "Segna un gol nella Palla: qui resta il tuo record."],
	Modalita.SQUADRE: ["eliminazioni", "eliminati in una partita", "Elimina un arancio a squadre: qui resta il tuo record."],
}
const GRANDE := 58.0
## Quattro colonne, una per modalità: più strette di quelle di `VisieraSotto`.
const LARGA := 128.0


func _init() -> void:
	super("CLASSIFICA", "I tuoi record, salvati su questo telefono.")
	colonne = VOCI.size()


func _disegna(p: Penna) -> void:
	super(p)
	var livello := Preferenze.livello(Preferenze.profilo("esperienza"))
	p.scritta("Livello %d" % int(livello["livello"]), X1, 53, 17, Visiera.S_TITOLETTO, Visiera.BIANCO, Penna.DESTRA)
	p.riempita(X1 - 150.0, 63, 150, 8, float(livello["quota"]))
	if Preferenze.profilo("giocate") > 0:
		p.scritta(partite(Preferenze.profilo("giocate"), Preferenze.profilo("vinte")), X1, 104, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO, Penna.DESTRA)
	p.scritta("La classifica con gli altri giocatori", X, 352, 17, Visiera.S_TITOLETTO)
	p.scritta("I tuoi punti accanto a quelli di tutti.", X, 370, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	SegniVisiera.in_arrivo(p, X1, 352)


func _colonna(p: Penna, modo: int, x: float) -> void:
	p.scritta(Modalita.parole()[modo], x, 154, 17, Visiera.S_TITOLETTO)
	var voci: Array = VOCI[modo]
	var record := Preferenze.record(modo, voci[0])
	if record > 0.0:
		var detto := numero(modo, record)
		var larga := p.larga(detto, GRANDE, Visiera.S_TITOLO)
		p.scritta(detto, x - 2.0, 216, GRANDE * minf(1.0, (LARGA + 4.0) / larga), Visiera.S_TITOLO)
		p.a_capo(sotto(modo, record), x, 238, LARGA, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE, 15.0)
	else:
		p.a_capo(voci[2], x, 180, LARGA, 13.5, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	var colpi := int(Preferenze.record(modo, "colpi"))
	var fuori := int(Preferenze.record(modo, "eliminazioni"))
	p.righe(x, x + LARGA, 264, Visiera.RIGA_SPENTA)
	# Chi ha giocato e non ha colpito nessuno ha davvero zero; chi non ha giocato non ha niente.
	if record <= 0.0 and colpi + fuori == 0:
		return
	# A SQUADRE gli eliminati sono già il numero grande.
	for i in 2 if modo != Modalita.SQUADRE else 1:
		p.scritta(["Colpi a segno", "Eliminazioni"][i], x, 287 + 22 * i, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
		p.scritta(str([colpi, fuori][i]), x + LARGA, 287 + 22 * i, 17, Visiera.S_NOME, Visiera.BIANCO, Penna.DESTRA)


static func partite(giocate: int, vinte: int) -> String:
	return ("1 partita" if giocate == 1 else "%d partite" % giocate) + (", nessuna vinta" if vinte == 0 else ", 1 vinta" if vinte == 1 else ", %d vinte" % vinte)


## «525», «42,3», «1:05,2».
static func numero(modo: int, record: float) -> String:
	if modo != Modalita.GARA:
		return str(int(record))
	return ("%.1f" % record).replace(".", ",") if record < 59.95 else Esito.tempo(record)


static func sotto(modo: int, record: float) -> String:
	return "minuti per sette bandiere" if modo == Modalita.GARA and record >= 59.95 else String(VOCI[modo][1])
