class_name VisieraCaricamento
extends SchermataVisiera

## **Il caricamento**: quanto manca alla partita. La doppia riga e il riflesso nella visiera avanzano insieme, con la
## stessa percentuale, che è quella vera (`avanti`, la chiama `Ingresso`).

const X := 440.0
const X1 := 812.0
const LO_SAI: Array[String] = ["Un colpo di sponda vale il doppio.", "Chi esce lascia un bottino: prendilo.",
		"La palla dorata chiude la partita.", "I bersagli accesi valgono 100, 200 o 400 punti.",
		"Sui pannelli turchesi il dardo rimbalza.", "Col salto si passa sopra alle cose basse.",
		"La schivata è un balzo dalla parte dove corri."]

var _quota := 0.0
var _consiglio := ""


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


func percento() -> int:
	return int(round(_quota * 100.0))


func _righe(p: Penna) -> void:
	var da := dal_casco(360)
	p.righe(da, X1, 214, Visiera.RIGA_SPENTA)
	p.righe(da, lerpf(da, X1, _quota), 214)


func _disegna(p: Penna) -> void:
	SegniVisiera.marchio(p, X, 150, 49.5)
	p.scritta("Caricamento", X, 190, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	p.cifre("%d%%" % percento(), X1, 201, 30, Visiera.S_TITOLO, Visiera.BIANCO, Penna.DESTRA)
	p.scritta("Lo sai?", X, 268, 17, Visiera.S_TITOLETTO)
	p.scritta(_consiglio, X, 289, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
