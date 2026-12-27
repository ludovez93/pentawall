class_name VisieraCaricamento
extends SchermataVisiera

## **Il caricamento**: quanto manca alla partita. La doppia riga e il riflesso nella visiera avanzano insieme, con la
## stessa percentuale, che è quella vera (`avanti`, la chiama `Ingresso`).
##
## Se la mappa sta in un file a parte (`Pacchetto`) qui si vede arrivare: quanti MB su quanti, la freccia per tornare alla Home
## mentre va avanti da solo, e se la rete cade che cos'è successo e «Riprova», come nella pagina.

signal riprova
signal indietro

const X := 440.0
const X1 := 812.0
const LO_SAI: Array[String] = ["Un colpo di sponda vale il doppio.", "Chi esce lascia un bottino: prendilo.",
		"La palla dorata chiude la partita.", "I bersagli accesi valgono 100, 200 o 400 punti.",
		"Sui pannelli turchesi il dardo rimbalza.", "Col salto si passa sopra alle cose basse.",
		"La schivata è un balzo dalla parte dove corri."]

## Perché lo scaricamento si è fermato: il titolo, e che cosa fare.
const PERCHE := {
	"rete": ["La connessione si è fermata.", "Quello che è arrivato resta: si riprende da qui."],
	"server": ["Adesso non si riesce a scaricare.", "Riprova fra poco, o torna indietro e scegli un’altra mappa."],
	"rovinato": ["Il file è arrivato rovinato.", "Si riscarica da capo."],
}

var _quota := 0.0
var _consiglio := ""
## A che punto è lo scaricamento (`Pacchetto.stato`), vuoto se non si scarica niente, e il nome di quello che arriva.
var _stato := []
var _nome := ""
var _riprova: BottoneVisiera
var _indietro: BottoneVisiera


func _init() -> void:
	super()
	_riprova = posa(BottoneVisiera.contorno("Riprova"), X, 329, 176, 52)
	_riprova.pressed.connect(func() -> void: riprova.emit())
	_indietro = posa_l_indietro()
	_indietro.pressed.connect(func() -> void: indietro.emit())
	_riprova.visible = false
	_indietro.visible = false


func racconta(mappa: String, quota: float) -> void:
	della_mappa(mappa)
	_consiglio = LO_SAI[randi() % LO_SAI.size()]
	avanti(quota)


## Da 0 a 1.
func avanti(quota: float) -> void:
	_quota = clampf(quota, 0.0, 1.0)
	if casco != null:
		casco.materiale().set_shader_parameter("scoperto", _quota)
	ridisegna()


## `stato`: quello di `Pacchetto`, o vuoto quando non c'è (più) niente da scaricare.
func scarica(stato: Array, nome: String) -> void:
	if stato == _stato and nome == _nome:
		return
	_stato = stato
	_nome = nome
	_riprova.visible = fermo()
	_indietro.visible = fermo() or _come() == Pacchetto.ARRIVA
	ridisegna()


func fermo() -> bool:
	return _come() == Pacchetto.FERMO


func _come() -> String:
	return "" if _stato.is_empty() else String(_stato[0])


func percento() -> int:
	return int(round(_quota * 100.0))


func _righe(p: Penna) -> void:
	var da := dal_casco(360)
	p.righe(da, X1, 214, Visiera.RIGA_SPENTA)
	p.righe(da, lerpf(da, X1, _quota), 214)


func _disegna(p: Penna) -> void:
	SegniVisiera.marchio(p, X, 150, 49.5)
	var cosa := "Caricamento"
	if fermo() or _come() == Pacchetto.ARRIVA:
		cosa = "%s: %d MB su %d" % ["Fermo" if fermo() else "Scarico " + _nome, floori(_stato[1]), ceili(_stato[2])]
	p.scritta(cosa, X, 190, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	p.cifre("%d%%" % percento(), X1, 201, 30, Visiera.S_TITOLO, Visiera.BIANCO, Penna.DESTRA)
	if fermo():
		var detto: Array = PERCHE.get(_stato[3], PERCHE["rete"])
		p.scritta(detto[0], X, 268, 17, Visiera.S_TITOLETTO)
		p.a_capo(detto[1], X, 290, X1 - X, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
		return
	p.scritta("Lo sai?", X, 268, 17, Visiera.S_TITOLETTO)
	p.scritta(_consiglio, X, 289, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
