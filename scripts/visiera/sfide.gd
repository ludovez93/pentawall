class_name VisieraSfide
extends VisieraSotto

## **Le tre sfide di oggi** (`Sfide`): che cosa chiedono, a che punto sono, che premio danno. Niente da toccare: si fanno giocando.

var _giorno := ""


func _init() -> void:
	super("SFIDE", "Tre al giorno: cambiano a mezzanotte.")


func _disegna(p: Penna) -> void:
	_giorno = Sfide.oggi()
	super(p)
	p.scritta("Contano le partite finite, in ogni modalità. Il premio è esperienza: fa salire il livello.", X, 376, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


func _colonna(p: Penna, i: int, x: float) -> void:
	var s := Sfide.a_che_punto(_giorno)[i]
	var presa := bool(s["presa"])
	SegniVisiera.stella_del_premio(p, x - 2.0, 130, 84, "+%d" % int(s["premio"]), presa)
	p.scritta(s["nome"], x, 242, 17, Visiera.S_TITOLETTO)
	p.a_capo(s["testo"], x, 265, COLONNA, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	var quante := int(s["serve"]) > 1
	if quante:
		p.riempita(x, 322, COLONNA, 8, float(s["fatto"]) / float(s["serve"]))
	else:
		p.righe(x, x + COLONNA, 324, Visiera.ORO if presa else Visiera.RIGA_SPENTA)
	p.scritta("Superata" if presa else "%d di %d" % [int(s["fatto"]), int(s["serve"])] if quante else "Da fare", x, 350, 13.5,
			Visiera.S_FORTE, Visiera.ORO if presa else Visiera.TESTO)


## A mezzanotte, con la schermata aperta, arrivano quelle nuove.
func _a_ogni_fotogramma(_delta: float) -> void:
	if Engine.get_process_frames() % 60 == 0 and _giorno != Sfide.oggi():
		ridisegna()
