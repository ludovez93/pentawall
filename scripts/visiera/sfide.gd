class_name VisieraSfide
extends VisieraSotto

## **Le sfide**, che devono ancora arrivare: tre esempi di come saranno. Niente conti e niente da toccare: finché non
## funzionano non devono sembrare di farlo. (Il disegno aveva «0 di 1» sotto a ognuna: chi ha già vinto una gara lo
## leggerebbe come un guasto.)

const ESEMPI := [["Vinci una gara", "Tocca le sette bandiere prima degli altri."],
		["La palla dorata", "È l’ultima, e chiude la partita: segnala tu."],
		["Nessuno escluso", "Colpisci ogni avversario nello stesso Scontro."]]


func _init() -> void:
	super("SFIDE", "Prove da superare mentre giochi.")


func _disegna(p: Penna) -> void:
	super(p)
	SegniVisiera.in_arrivo(p, X1, 53)
	p.scritta("Queste tre sono esempi: le altre le stiamo preparando.", X, 376, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


func _colonna(p: Penna, i: int, x: float) -> void:
	SegniVisiera.stella_vuota(p, x - 2.0, 142, 92, i)
	p.scritta(ESEMPI[i][0], x, 262, 17, Visiera.S_TITOLETTO)
	p.a_capo(ESEMPI[i][1], x, 287.5, COLONNA, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	p.righe(x, x + COLONNA, 322, Visiera.RIGA_SPENTA)
