class_name VisieraNovita
extends VisieraSotto

## **Le novità**: che cosa è arrivato da poco e che cosa arriverà. Quella che si gioca già si tocca, e porta alla Home con
## la sua mappa scelta.

signal vai(mappa: String)

const CARTE := [["castellone", "Il castello grande", "Undici posti su tre piani: Scontro e A squadre.", "Si gioca già"],
		["", "Il bosco", "Sette bandiere fra gli alberi giganti, per la Gara.", "In arrivo"],
		["castello", "Il castello", "Due porte, e le mura da girare. Ci giochi la Palla.", "Si gioca già"]]

## Il bottone di ogni novità che si gioca già, per numero.
var _carte := {}


func _init() -> void:
	super("NOVITÀ", "Quando arriva qualcosa di nuovo, lo trovi qui.")
	for i in CARTE.size():
		if CARTE[i][0] != "":
			var b := posa(BottoneVisiera.area(CARTE[i][1]), X + i * PASSO - 2.0, 144, 176, 204)
			b.pressed.connect(func() -> void: vai.emit(CARTE[i][0]))
			_carte[i] = b


## Aprendole si sono lette: il segno nella Home si spegne.
func prepara(mappa: String) -> void:
	Preferenze.segna_visto(_chiave())
	super(mappa)


## Se c'è qualcosa che non si è ancora letto: la Home ci mette un punto d'oro.
static func da_leggere() -> bool:
	return not Preferenze.visto(_chiave())


## Cambia da sola quando cambia un titolo o lo stato di una carta: allora il segno si riaccende.
static func _chiave() -> String:
	return "novita_" + str(CARTE.map(func(c: Array) -> Array: return [c[1], c[3]])).md5_text()


func _colonna(p: Penna, i: int, x: float) -> void:
	var carta: Array = CARTE[i]
	var giocabile: bool = carta[0] != ""
	var dove := Rect2(x - 2.0, 144, 176, 92)
	if giocabile and Visiera.immagine("riflesso_" + String(carta[0])) != null:
		p.visierina(Visiera.della_mappa("riflesso", carta[0]), dove, Visiera.ORO, 3.5)
	else:
		SegniVisiera.paesaggio(p, dove, i == 2)
	p.scritta(carta[1], x, 270, p.che_ci_sta(carta[1], 20, Visiera.S_NOME, 170), Visiera.S_NOME, (_carte[i] as BottoneVisiera).tinta() if giocabile else Visiera.BIANCO)
	p.a_capo(carta[2], x, 296.5, 172, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	p.scritta(carta[3], x, 340, 14, Visiera.S_DI_FIANCO, Visiera.BIANCO if giocabile else Visiera.ORO)
