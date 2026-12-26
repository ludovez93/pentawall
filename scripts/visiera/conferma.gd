class_name VisieraConferma
extends SchermataVisiera

## **Ricominciare da capo: sicuro?** La stessa forma di «USCIRE?» nella pausa: il bottone d'oro è quello che non butta
## via niente.

signal si
signal no


func _init() -> void:
	super()
	posa(BottoneVisiera.contorno("Cancella tutto"), 440, 200, 212, 56).pressed.connect(func() -> void: si.emit())
	posa(BottoneVisiera.oro("TIENI TUTTO", 34), 440, 299, 372, 82).pressed.connect(func() -> void: no.emit())


func _righe(p: Penna) -> void:
	p.righe(dal_casco(360), 440.0 + p.larga("CANCELLARE?", 43, Visiera.S_TITOLO), 107)


func _disegna(p: Penna) -> void:
	p.scritta("CANCELLARE?", 440, 98, 43, Visiera.S_TITOLO)
	p.scritta("Il gioco torna come la prima volta.", 440, 138, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	p.scritta("Record e impostazioni non si possono riavere.", 440, 158, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
