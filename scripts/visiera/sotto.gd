class_name VisieraSotto
extends SchermataVisiera

## **Un sotto-menù della Home a tre colonne** (Sfide, Classifica, Novità): il casco da parte, la freccia per tornare, il
## titolo, una riga che dice che cos'è, e la doppia riga che gli passa sotto da parte a parte.

signal chiusa

const X := 250.0
const X1 := 812.0
## Le tre colonne: ogni quanto cominciano, e quanto è larga ognuna.
const PASSO := 193.0
const COLONNA := 168.0

var titolo := ""
var riga := ""
## Quante colonne: tre, o quattro più strette (`VisieraClassifica`).
var colonne := 3
var _indietro: BottoneVisiera


func _init(titolo_: String, riga_: String) -> void:
	super()
	titolo = titolo_
	riga = riga_
	_indietro = posa_l_indietro()
	_indietro.pressed.connect(func() -> void: chiusa.emit())


## `mappa`: quella del riflesso, la stessa da cui si viene.
func prepara(mappa: String) -> void:
	della_mappa(mappa, 187.0)
	ridisegna()


func _righe(p: Penna) -> void:
	p.righe(dal_casco(170), X1, 119, Visiera.RIGA_SPENTA)


func _disegna(p: Penna) -> void:
	SegniVisiera.testata(p, titolo, X, 27)
	p.scritta(riga, X, 104, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	for i in colonne:
		_colonna(p, i, X + i * (PASSO if colonne == 3 else (X1 - X + PASSO - COLONNA - 9.0) / colonne))


## Da riscrivere: la colonna `i`, che comincia a `x`.
func _colonna(_p: Penna, _i: int, _x: float) -> void:
	pass
