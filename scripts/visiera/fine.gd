class_name VisieraFine
extends SchermataVisiera

## **La fine della partita**: il posto (d'oro e con la stella, se si è vinto), perché è finita, la tabella dei sei con eliminazioni
## e colpi a segno, tre righe su di te, il livello che sale, RIGIOCA e Home. I dati li prepara l'arena (`Arena._racconta_la_fine`); qui si dispongono.

signal rigioca
signal casa

const X := 250.0
const RIGA := 28.0
const PRIMA_RIGA := 144.0
const CORPO_RIGA := 17.0
## In dieci (tappa 24) le righe si stringono: la decima deve finire sopra RIGIOCA.
const RIGA_IN_TANTI := 17.2
const PRIMA_IN_TANTI := 139.0
const CORPO_IN_TANTI := 14.5
## Le colonne: il loro bordo destro.
const C_COLPI := 812.0
const C_ELIMINAZIONI := 682.0
const C_MISURA := 546.0
## Coi gol, che sono una colonna in più, i punti si fanno più in là.
const C_PUNTI_COI_GOL := 490.0
const C_GOL := 560.0
## Le tre righe su di te stanno a sinistra di Home; la prima, se è lunga («18 colpi a segno: il tuo record è 22.»),
## si stringe.
const POSTO_SU_DI_TE := 232.0
const S_PRIMA := {"peso": 740, "largo": 106, "lettere": 0.0, "parole": 0.0}
const S_PRIMA_STRETTA := {"peso": 740, "largo": 100, "lettere": 0.0, "parole": 0.0}
## Le righe della tabella: la tua, e le altre.
const S_TUA := {"peso": 800, "largo": 112, "lettere": 0.0, "parole": 0.0}
const S_ALTRI := {"peso": 560, "largo": 104, "lettere": 0.0, "parole": 0.0}
## **A SQUADRE** (tappa 26, pezzo 4): due colonne, una per squadra, coi nomi, gli eliminati e le uscite di ognuno. Dove comincia ognuna, quant'è larga, e le righe.
const X_SQUADRE: Array[float] = [250.0, 544.0]
const LARGA := 268.0
const TESTA := 130.0
const PRIMA_A_SQUADRE := 161.0
const RIGA_A_SQUADRE := 24.5
const CORPO_A_SQUADRE := 16.0
const C_ELIMINATI := 206.0
const S_COLONNA := {"peso": 600, "largo": 100, "lettere": 0.0, "parole": 0.0}
## Le righe entrano una dopo l'altra, dall'ultima alla prima.
const FRA_LE_RIGHE := 0.06
const ENTRA := 0.18
## I due bottoni stanno sotto i pollici di chi giocava: finché dormono (`Sordina`) si vedono appena, e si accendono quando
## sentono.
const ADDORMENTATO := 0.3
const SI_ACCENDE := 0.15
## **Il livello** (2/01/2027), sotto alle righe su di te: la barra parte da dov'era e si riempie coi punti appena presi.
const SU_DI_TE := 324.0
## **Le sfide andate avanti** (`Sfide`) stanno fra le righe su di te e il livello, che fanno salire: tre righe in tutto, l'ultima sempre qui.
## Se non ci si sta cedono il posto quelle su di te, dall'ultima. (Con una quarta riga, in dieci, si finiva addosso alla classifica.)
const ULTIMA_RIGA := 356.0
const RIGHE_IN_TUTTO := 3
const LIVELLO := 377.0
const RIEMPIE_DA := 0.7
const RIEMPIE := 0.9
const S_LIVELLO := Visiera.S_NOME
## La stella accanto al titolo di chi vince.
const STELLA := 36.0

var _dati := {}
var _sordina := Sordina.new()
var _foglio_livello: Control


func _init() -> void:
	super()
	posa(BottoneVisiera.contorno("Home"), 490, 315, 96, 64).pressed.connect(func() -> void: casa.emit())
	posa(BottoneVisiera.oro("RIGIOCA", 29), 598, 313, 214, 68).pressed.connect(func() -> void: rigioca.emit())
	_foglio_livello = foglio(_il_livello)


func apri() -> void:
	_sordina.comincia()
	super()


func sorda() -> bool:
	return not _sordina.sveglia


## Anche da chiusa: con che passo battono le dita si impara mentre si gioca (`Sordina`).
func _input(evento: InputEvent) -> void:
	_sordina.tocco(evento)


func _process(delta: float) -> void:
	_sordina.passa(delta)
	super(delta)


func racconta(dati: Dictionary) -> void:
	_dati = dati
	muro = Visiera.della_mappa("stanza", String(dati["mappa"]))
	col_casco(String(dati["mappa"]), 187.0)
	apri()


## Quello che c'è scritto: lo leggono i collaudi e il pilota.
func dati() -> Dictionary:
	return _dati if visible else {}


static func corpo_della_riga(quante: int) -> float:
	return CORPO_IN_TANTI * stretta(quante) if quante > 6 else CORPO_RIGA


## Oltre le dieci righe si stringono ancora: l'ultima finisce sempre dov'era la decima, sopra ai due bottoni.
static func stretta(quante: int) -> float:
	return 9.0 / maxf(9.0, quante - 1.0)


func _righe(p: Penna) -> void:
	if not _dati.is_empty():
		p.righe(dal_casco(100), X + p.larga(String(_dati["titolo"]), 43, Visiera.S_TITOLO) + (STELLA + 12.0 if _vinta() else 0.0), 71)


func _vinta() -> bool:
	return bool(_dati.get("vinta", false))


func _disegna(p: Penna) -> void:
	if _dati.is_empty():
		return
	var larga := p.scritta(String(_dati["titolo"]), X, 62, 43, Visiera.S_TITOLO, Visiera.ORO if _vinta() else Visiera.BIANCO)
	if _vinta():
		SegniVisiera.stella(p, X + larga + 12.0, 27, STELLA, Visiera.ORO)
	p.scritta(String(_dati["motivo"]), X, 95, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	if _dati.has("squadre"):
		_le_squadre(p)
		_su_di_te(p)
		return
	var coi_gol := bool(_dati["coi_gol"])
	var colonne := [[String(_dati["misura"]), "valore", C_PUNTI_COI_GOL if coi_gol else C_MISURA],
			["Eliminazioni", "eliminazioni", C_ELIMINAZIONI], ["Colpi a segno", "colpi", C_COLPI]]
	if coi_gol:
		colonne.insert(1, ["Gol", "gol", C_GOL])
	for c: Array in colonne:
		p.scritta(c[0], c[2], 120, 13, {"peso": 600, "largo": 100, "lettere": 0.0, "parole": 0.0},
				Visiera.SPENTA, Penna.DESTRA)
	var righe: Array = _dati["righe"]
	var tanti := righe.size() > 6
	var corpo := corpo_della_riga(righe.size())
	for i in righe.size():
		var r: Dictionary = righe[i]
		var tu := bool(r["tu"])
		var b := PRIMA_IN_TANTI + i * RIGA_IN_TANTI * stretta(righe.size()) if tanti else PRIMA_RIGA + i * RIGA
		p.alfa = smoothstep(0.0, ENTRA, eta - FRA_LE_RIGHE * (righe.size() - 1 - i))
		var stile := S_TUA if tu else S_ALTRI
		var tinta := Visiera.BIANCO if tu else Color("d3d1cc")
		if tu:
			p.righe(X, C_COLPI, b + (2.3 if tanti else 6.5), Visiera.ORO, 1.0 if tanti else 1.5)
		p.scritta("%d" % int(r["posizione"]), X, b, corpo, stile, Visiera.ORO if tu else Visiera.SPENTA)
		p.scritta(String(r["nome"]), X + 26, b, corpo, stile, tinta)
		for c: Array in colonne:
			# I colpi a segno con quelli sparati: in GARA e nella PALLA ogni colpo elimina, e da soli erano la
			# stessa colonna due volte.
			var detto := "%d su %d" % [int(r["colpi"]), int(r.get("tiri", r["colpi"]))] if c[1] == "colpi" else str(r[c[1]])
			p.scritta(detto, c[2], b, corpo, stile, tinta, Penna.DESTRA)
	p.alfa = 1.0
	_su_di_te(p)


## Le due squadre, una accanto all'altra: chi ha vinto ha la targa col bordo d'oro, e tu sei la riga d'oro.
func _le_squadre(p: Penna) -> void:
	for quale in 2:
		var squadra: Dictionary = _dati["squadre"][quale]
		var x := X_SQUADRE[quale]
		var targa := Visiera.sagoma(p.riquadro(x, TESTA - 22.0, 58, 29))
		p.pieno(targa, Corpo.SQUADRE[quale])
		if int(_dati["vince"]) == quale:
			p.bordo(targa, Visiera.ORO, 3.0)
		p.scritta("%d" % int(squadra["punti"]), x + 29.0, TESTA + 1.5, 25, Visiera.S_TITOLO, Visiera.BIANCO, Penna.CENTRO)
		p.scritta(String(squadra["nome"]), x + 66.0, TESTA, 14.5, Visiera.S_TITOLETTO)
		p.scritta("Eliminati", x + C_ELIMINATI, TESTA, 13, S_COLONNA, Visiera.SPENTA, Penna.DESTRA)
		p.scritta("Uscite", x + LARGA, TESTA, 13, S_COLONNA, Visiera.SPENTA, Penna.DESTRA)
		p.righe(x, x + LARGA, TESTA + 9.0, Visiera.RIGA_SPENTA)
		var righe: Array = squadra["righe"]
		for i in righe.size():
			var r: Dictionary = righe[i]
			var tu := bool(r["tu"])
			var b := PRIMA_A_SQUADRE + i * RIGA_A_SQUADRE
			var stile := S_TUA if tu else S_ALTRI
			var tinta := Visiera.BIANCO if tu else Color("d3d1cc")
			p.alfa = smoothstep(0.0, ENTRA, eta - FRA_LE_RIGHE * (righe.size() - 1 - i))
			if tu:
				p.righe(x, x + LARGA, b + 5.5, Visiera.ORO, 1.5)
			p.scritta(String(r["nome"]), x, b, CORPO_A_SQUADRE, stile, Visiera.ORO if tu else tinta)
			p.scritta(str(r["eliminati"]), x + C_ELIMINATI, b, CORPO_A_SQUADRE, stile, tinta, Penna.DESTRA)
			p.scritta(str(r["uscite"]), x + LARGA, b, CORPO_A_SQUADRE, stile, tinta, Penna.DESTRA)
		p.alfa = 1.0


func _su_di_te(p: Penna) -> void:
	var sfide: Array = _dati.get("sfide", [])
	var tue: Array = _dati["su_di_te"]
	var da := SU_DI_TE
	if not sfide.is_empty():
		tue = tue.slice(0, RIGHE_IN_TUTTO - sfide.size())
		da = ULTIMA_RIGA - 16.0 * (tue.size() + sfide.size() - 1)
	for i in sfide.size():
		var s: Dictionary = sfide[i]
		var presa := bool(s["presa"])
		var b := ULTIMA_RIGA - 16.0 * (sfide.size() - 1 - i)
		var stile := S_LIVELLO if presa else Visiera.S_DESCRIZIONE
		var tinta := Visiera.ORO if presa else Visiera.DESCRIZIONE
		p.scritta(("Superata: %s" if presa else "Sfida: %s") % s["nome"], X, b, 13, stile, tinta)
		p.scritta("+%d" % int(s["premio"]) if presa else "%d di %d" % [int(s["fatto"]), int(s["serve"])], X + POSTO_SU_DI_TE, b, 13, stile, tinta, Penna.DESTRA)
	for i in tue.size():
		if i == 0:
			var stile := S_PRIMA if p.larga(tue[0], 14, S_PRIMA) <= POSTO_SU_DI_TE else S_PRIMA_STRETTA
			p.scritta(tue[0], X, da, 14 if stile == S_PRIMA else 13, stile, Visiera.ORO)
		else:
			p.scritta(tue[i], X, da + 16 * i, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


## Il livello e la sua quota in questo momento, mentre la barra sale. Vuoto, se la partita non conta.
func livello() -> Dictionary:
	if not _dati.has("profilo"):
		return {}
	var da := int(_dati["profilo"]["prima"])
	return Preferenze.livello(da + roundi((int(_dati["profilo"]["dopo"]) - da) * smoothstep(RIEMPIE_DA, RIEMPIE_DA + RIEMPIE, eta)))


func _il_livello(p: Penna) -> void:
	var qui := livello()
	if qui.is_empty():
		return
	var presi := int(_dati["profilo"]["dopo"]) - int(_dati["profilo"]["prima"])
	var salito: bool = int(qui["livello"]) > int(Preferenze.livello(int(_dati["profilo"]["prima"]))["livello"])
	p.scritta("Livello %d" % int(qui["livello"]), X, LIVELLO, 13.5, S_LIVELLO, Visiera.ORO if salito else Visiera.BIANCO)
	p.riempita(X + 76.0, LIVELLO - 8.5, 112, 8, float(qui["quota"]))
	p.scritta("+%d" % presi, X + POSTO_SU_DI_TE, LIVELLO, 13.5, S_LIVELLO, Visiera.ORO, Penna.DESTRA)


func _a_ogni_fotogramma(delta: float) -> void:
	if eta < RIEMPIE_DA + RIEMPIE + 0.1:
		_foglio_livello.queue_redraw()
	for figlio in get_children():
		if figlio is BottoneVisiera:
			var quanto := ADDORMENTATO if sorda() else 1.0
			figlio.modulate.a = quanto if eta <= delta else move_toward(figlio.modulate.a, quanto, delta / SI_ACCENDE)
	# Finché le righe entrano; poi la schermata è ferma e non si ridisegna.
	if eta < FRA_LE_RIGHE * maxf(6.0, (_dati["righe"] as Array).size() if _dati.has("righe") else 0) + ENTRA + 0.1:
		_davanti.queue_redraw()
