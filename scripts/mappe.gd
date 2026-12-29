class_name Mappe
extends RefCounted

## **Le mappe del gioco, in un posto solo** (tappa 17, blocco B, 25/12/2026).
##
## Una mappa è una riga di `elenco`: la chiave, il nome a schermo e la riga che la descrive, dove si può giocare. I suoi
## file si chiamano tutti come la chiave: `<chiave>.json` la pianta, `<chiave>_cammino.res` la
## rete di cammino (con l'impronta accanto, `<chiave>_cammino.json`), `<chiave>_vista.json` la
## tabella di cosa si vede da dove (`Vista`; può mancare).
##
## **Una mappa senza pianta o senza rete non esiste**: non si sceglie, non compare, non rompe
## niente. Si aggiungono i file e c'è. Una mappa pesante può averli in un pacchetto a parte (`Pacchetto`): si sceglie, e arrivano.
##
## La scelta sta sulla Home (`VisieraHome`, `VisieraMappa`), e resta salvata sul telefono
## come la modalità, ma **per nome, non per numero**: così una mappa che se ne va non lascia chi l'aveva scelta in una a caso.

const DI_SERIE := "palestra"

## **LA FIERA e LE TERRAZZE non ci sono più** (tappa 24, 29/12/2026): il loro posto l'ha preso il castello grande, e lo trova chi aveva scelto una di loro.
const AL_POSTO_DI := {"piana": "castellone", "alta": "castellone"}

## **Il pomeriggio del PAESE** (tappa 19): il cielo fotografato e il sole basso, a 37 gradi, con cui è cotta la mappa. Vale
## per i corpi e per le cose che si muovono; le altre mappe tengono la luce di `Giocattolo.illumina`.
const LUCE_PAESE := {"cielo": "res://assets/cielo/cielo_paese.jpg", "sole": Vector3(-37.4, -40.0, 0.0),
		"colore_sole": Color(1.0, 0.90, 0.74), "forza_sole": 0.62, "colore_ombra": Color(0.86, 0.91, 1.0), "forza_ombra": 0.74}

## **La mattina del CASTELLO** (tappa 23): il sole di striscio sulla porta del ponte, da 41 gradi. La direzione è quella di `AltoLivello.SOLE`,
## e vale per le cose che non hanno la luce del castello (palle, sfere, bersagli).
const LUCE_CASTELLO := {"cielo": "res://assets/cielo/cielo_castello.jpg", "sole": Vector3(-41.15, 37.16, 0.0),
		"colore_sole": Color(1.0, 0.92, 0.78), "forza_sole": 0.80, "colore_ombra": Color(0.80, 0.87, 1.0), "forza_ombra": 0.52}

## **IL CASTELLO** (tappa 23): 94 × 78 metri, disegnato per la PALLA. Porte e cannoni stanno nella sua pianta, che la scrive
## uno script e non si corregge a mano. `pacchetto`: i suoi file pesanti, che nella pagina stanno a parte e arrivano quando
## la si sceglie; a gruppi, così se cambiano le forme non si riscaricano le materie (`Pacchetto`, `tools/pacchetto.gd`; gli stessi sono in `exclude_filter` dell'esportazione «Web»). Gli shader no:
## pesano niente, e vanno di pari passo col codice.
const CASTELLO := {"chiave": "castello", "nome": "Il castello", "riga": "Due porte, e le mura da girare.",
		"cartella": "res://arene", "apertura": false, "modi": [Modalita.PALLA], "luce": LUCE_CASTELLO,
		"campioni": Viewport.MSAA_2X, "nitidezza": 0.8, "giro": {"addosso": 20.0, "duello": 6.0, "tregua": 6.0, "memoria": 5.0, "sfere": 6.0,
				"pesi": {}},
		# [x, quota, z, giro]: otto posti di rientro oltre ai ventiquattro della pianta (29/12/2026): senza, una volta su tre non ce n'era uno a cinque secondi da
		# tutti. Stanno qui e non nella pianta perché quella è nel pacchetto grosso, e chi l'ha già dovrebbe riscaricarlo.
		"ricomparse_in_piu": [[-44.0, 5.0, -6.0, 180], [14.0, 3.6, -32.0, 90], [34.0, 3.6, -32.0, 210], [-22.0, 5.0, 38.0, 90], [34.0, 5.0, 38.0, 75], [22.0, 0.0, -24.0, 90],
				[-34.0, 0.0, -2.0, 180], [-28.0, 5.0, -12.0, 90]],
		"pacchetto": {
			"materie": ["res://assets/castello/colori.res", "res://assets/castello/rilievi.res", "res://assets/castello/macchie.res",
					"res://assets/castello/*.png", "res://assets/cielo/cielo_castello.jpg"],
			"forme": ["res://assets/castello/forme*.res", "res://assets/castello/sole-*.res", "res://arene/castello.json", "res://arene/castello_*"]}}

## **IL CASTELLO GRANDE** (tappa 24): 130 × 110 metri, undici posti su tre piani, dieci in campo, per lo SCONTRO. La pianta la scrive uno script, e non si
## corregge a mano. `in_campo`: quanti si gioca, dove non sono sei. `spigoli`: contro uno spigolo non ci si appende (`Gradino.PELO`).
## Il suo pacchetto ha anche quello che prende dal castello della PALLA (le fotografie consumate dei corpi, i segni, il cielo): chi sceglie lui
## non deve scaricare anche l'altro. I quattro corpi in più li ha solo lui. `a_pezzi`: in file da quanti MB si divide, perché ognuno, mentre arriva, sta in memoria due volte.
const CASTELLONE := {"chiave": "castellone", "a_pezzi": 14, "in_campo": 10, "spigoli": true, "nome": "Il castello grande", "riga": "Stanze, vicoli e mura, in dieci.",
		"cartella": "res://arene", "apertura": false, "modi": [Modalita.SCONTRO], "luce": LUCE_CASTELLO,
		"campioni": Viewport.MSAA_2X, "nitidezza": 1.0, "giro": {"addosso": 20.0, "duello": 6.0, "tregua": 6.0, "memoria": 5.0, "sfere": 6.0,
				"pesi": {"MASTIO": -130.0, "SEGRETE": 55.0, "MURA": 60.0, "PONTE": 90.0, "ARMERIA": 48.0, "SCUDERIE": 30.0, "CHIOSTRO": 28.0, "CAPPELLA": 38.0, "LIZZA": 30.0, "BORGO": 28.0, "PALAZZO": 8.0}},
		"pacchetto": {
			"conci": ["res://assets/castello24/castellone/materie.res"],
			"materie": ["res://assets/castello24/castellone/foglie.res", "res://assets/castello24/divise/*",
					"res://assets/castello/macchie.res", "res://assets/castello/*.png", "res://assets/cielo/cielo_castello.jpg"],
			"forme": ["res://assets/castello24/castellone/forme*.res", "res://arene/castellone.json", "res://arene/castellone_*"],
			"luce": ["res://assets/castello24/castellone/luce.res", "res://assets/castello24/castellone/sole-*.res",
					"res://assets/castello24/castellone/casco_grande_*.res"]}}

## `apertura`: la pianta è quella della palestra chiusa del 1999 e passa da `Apertura.apri`; le
## mappe nuove hanno già le altezze giuste. `modi`: le modalità in cui si gioca; nelle altre si
## apre quella di serie (percorso della gara, porte e cannoni sono misurati su di lei). `case_vuote`: dentro ai muri grossi non
## c'è niente e da dentro non si vedono, quindi la camera ci può entrare (`Arena.case_vuote`). `campioni`: quanti per ogni punto, se non quelli del progetto (quattro): dove i triangoli
## sono piccoli erano più di metà del costo per la scheda, e alla nitidezza del telefono due non si distinguono da quattro. `nitidezza`: da dove parte, se non da uno (`Resa`). `giro`: come la girano gli avversari dove si va a turni
## (`Avversario.posti_di_ronda`).
static var elenco: Array[Dictionary] = [
	{"chiave": "palestra", "nome": "L’arena", "riga": "Gli spalti e la vasca in mezzo.", "cartella": "res://arene",
			"apertura": true, "modi": [Modalita.SCONTRO, Modalita.GARA, Modalita.PALLA]},
	{"chiave": "paese", "nome": "Il paese", "riga": "Sette posti, dalla cantina ai tetti.", "cartella": "res://arene",
			"apertura": false, "modi": [Modalita.SCONTRO], "luce": LUCE_PAESE, "case_vuote": true, "campioni": Viewport.MSAA_2X,
			"giro": {"addosso": 20.0, "duello": 6.0, "tregua": 6.0, "memoria": 5.0, "sfere": 6.0,
					"pesi": {"TETTI": 110.0, "CANTINA": 85.0, "TORRE": 20.0, "PIAZZA": -60.0, "FIUME": -20.0}}},
	CASTELLONE,
	CASTELLO,
]

## **La mappa finta dei collaudi**: due posti, un'apertura, una rampa, e una forma per tipo. Sta
## fuori dall'elenco, quindi nel gioco non si può scegliere; la aprono solo gli attrezzi, per
## nome (`mappa=finta`).
const FINTA := {"chiave": "finta", "nome": "FINTA", "cartella": "res://tools/finta",
		"apertura": false, "modi": [0]}

## **IL PAESE GRANDE, in prova** (tappa 19, S1 bis): 102 × 88 metri attorno alla stessa piazza, sette posti. Fuori
## dall'elenco come la finta: si apre solo per nome (`mappa=paesone`), finché non è vestito e approvato. La pianta la scrive
## uno script, e non si corregge a mano.
const PAESONE := {"chiave": "paesone", "nome": "Il paese grande", "riga": "Sette posti, dalla cantina ai tetti.",
		"cartella": "res://arene", "apertura": false, "modi": [Modalita.SCONTRO], "luce": LUCE_PAESE, "case_vuote": true,
		"campioni": Viewport.MSAA_2X, "giro": {"addosso": 20.0, "duello": 6.0, "tregua": 6.0, "memoria": 5.0, "sfere": 6.0,
				"pesi": {"TETTI": 110.0, "CANTINA": 85.0, "TORRE": 20.0, "PIAZZA": -60.0, "FIUME": -20.0}}}

## Il file della scelta. I collaudi ne usano uno loro: girano insieme, e quello del telefono non si
## tocca.
static var file := "user://mappa.cfg"
static var _scelta := ""
## L'ultima scelta in ogni modalità: chi prende il castello per la PALLA ritrova il paese quando torna allo SCONTRO.
static var _per_modo := {}


# ------------------------------------------------------------------ i file

static func dati(chiave: String) -> Dictionary:
	for m in elenco:
		if m["chiave"] == chiave:
			return m
	for m in [FINTA, PAESONE]:
		if m["chiave"] == chiave:
			return m
	return {}


static func pianta(chiave: String) -> String:
	return "%s/%s.json" % [dati(chiave)["cartella"], chiave]


static func rete(chiave: String) -> String:
	return "%s/%s_cammino.res" % [dati(chiave)["cartella"], chiave]


static func impronta(chiave: String) -> String:
	return "%s/%s_cammino.json" % [dati(chiave)["cartella"], chiave]


static func vista(chiave: String) -> String:
	return "%s/%s_vista.json" % [dati(chiave)["cartella"], chiave]


## Da dove si vede un corpo (`VistaCorpi`); può mancare.
static func corpi(chiave: String) -> String:
	return "%s/%s_corpi.json" % [dati(chiave)["cartella"], chiave]


static func pronta(chiave: String) -> bool:
	return FileAccess.file_exists(pianta(chiave)) and ResourceLoader.exists(rete(chiave))


## Le chiavi delle mappe che si possono scegliere, nell'ordine dell'elenco: quelle che hanno i loro file, e quelle che la
## pagina sa andare a prendere.
static func pronte() -> Array[String]:
	var fuori: Array[String] = []
	for m in elenco:
		if pronta(m["chiave"]) or Pacchetto.c_e(m["chiave"]):
			fuori.append(m["chiave"])
	return fuori


# ------------------------------------------------------------------ la scelta

## La mappa scelta, letta una volta dal telefono. Niente file, file rovinato, un nome che non
## c'è (più) o una mappa rimasta senza i suoi file: quella di serie.
static func scelta() -> String:
	if _scelta == "":
		var cfg := ConfigFile.new()
		_scelta = DI_SERIE
		_per_modo = {}
		if cfg.load(file) == OK:
			_scelta = _di_adesso(str(cfg.get_value("mappa", "scelta", DI_SERIE)))
			for modo in Modalita.NOMI.size():
				_per_modo[modo] = _di_adesso(str(cfg.get_value("mappa", "per_%d" % modo, DI_SERIE)))
	return _scelta if pronte().has(_scelta) else DI_SERIE


## Il nome di oggi di una mappa salvata: quello che ha preso il suo posto, se lei non c'è più.
static func _di_adesso(chiave: String) -> String:
	return AL_POSTO_DI.get(chiave, chiave)


static func scegli(chiave: String) -> void:
	scelta()  # prima si legge quello che c'è: le altre modalità tengono la loro
	_scelta = chiave
	for modo: int in dati(chiave).get("modi", []):
		_per_modo[modo] = chiave
	var cfg := ConfigFile.new()
	cfg.set_value("mappa", "scelta", chiave)
	for modo: int in _per_modo:
		cfg.set_value("mappa", "per_%d" % modo, _per_modo[modo])
	cfg.save(file)


## La mappa che si apre giocando in `modo`: quella scelta, se ci si può giocare; se no l'ultima scelta in quella modalità.
static func per(modo: int) -> String:
	for quale: String in [scelta(), String(_per_modo.get(modo, DI_SERIE))]:
		if pronte().has(quale) and ci_si_gioca(quale, modo):
			return quale
	return DI_SERIE


## C'è da scegliere: in `modo` si gioca su più di una mappa.
static func da_scegliere(modo: int) -> bool:
	return pronte().filter(func(chiave: String) -> bool: return ci_si_gioca(chiave, modo)).size() > 1


static func ci_si_gioca(chiave: String, modo: int) -> bool:
	return (dati(chiave)["modi"] as Array).has(modo)


## Perché una mappa è spenta: «Per ora qui si gioca solo lo Scontro.»
static func perche_no(chiave: String) -> String:
	var quali := PackedStringArray()
	for modo: int in dati(chiave)["modi"]:
		quali.append(["lo Scontro", "la Gara", "la Palla"][modo])
	return "Per ora qui si gioca solo %s." % " e ".join(quali)


# ------------------------------------------------------------------ gli attrezzi

## La mappa chiesta sulla riga di comando di un attrezzo (`-- mappa=paese`): quella di serie se
## non la chiede nessuno, vuota — e l'attrezzo si ferma — se il nome non esiste o le manca la
## pianta. Con un nome sbagliato non si ripiega: si cuocerebbe sopra la rete di un'altra.
static func da_riga() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mappa="):
			var chiave := a.trim_prefix("mappa=")
			if dati(chiave).is_empty() or not FileAccess.file_exists(pianta(chiave)):
				printerr("la mappa «%s» non c'è, o le manca la pianta" % chiave)
				return ""
			return chiave
	return DI_SERIE


## Gli altri argomenti dell'attrezzo, senza la mappa.
static func argomenti() -> PackedStringArray:
	var fuori := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("mappa="):
			fuori.append(a)
	return fuori
