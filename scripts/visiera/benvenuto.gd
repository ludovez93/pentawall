class_name VisieraBenvenuto
extends SchermataVisiera

## **Il benvenuto**, solo la prima volta (`Preferenze.visto("benvenuto")`): dove vanno i pollici, e si gioca.

signal gioca
signal menu

const X := 440.0
const PASSO := 131.0
## I tre telefoni: il gesto e con che cosa si fa.
const GESTI := [["Corri.", "Pollice sinistro"], ["Mira.", "Pollice destro"], ["Spara.", "Bottone d’oro"]]

var _al_menu: BottoneVisiera


func _init() -> void:
	super()
	_al_menu = posa(BottoneVisiera.area("Vai al menù"), 430, 239, 140, 44)
	_al_menu.pressed.connect(func() -> void: menu.emit())
	posa(BottoneVisiera.oro("GIOCA"), X, 299, 372, 82).pressed.connect(func() -> void: gioca.emit())


func _righe(p: Penna) -> void:
	p.righe(dal_casco(250), X + p.larga("BENVENUTO!", 40, Visiera.S_TITOLO), 70)


func _disegna(p: Penna) -> void:
	p.scritta("BENVENUTO!", X, 60, 40, Visiera.S_TITOLO)
	p.scritta("Qui non si muore: si fanno punti.", X, 100, 17, VisieraImpostazioni.S_SCRITTA)
	for i in GESTI.size():
		var x := X + i * PASSO
		_telefono(p, x, 118, i)
		p.scritta(GESTI[i][0], x, 198, 20, Visiera.S_NOME)
		p.scritta(GESTI[i][1], x, 215, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	p.scritta("Tieni premuto, trascina per mirare, lascia.", X, 234, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	var tinta := _al_menu.tinta()
	SegniVisiera.avanti(p, X + p.scritta("Vai al menù", X, 266, 15, Visiera.S_PICCOLA, tinta) + 4.0, 267, tinta)


## Un telefono di traverso, col dito dove va messo.
func _telefono(p: Penna, x: float, y: float, gesto: int) -> void:
	var forma := p.scatola(x + 1.5, y + 1.5, 107, 53, 12)
	p.pieno(forma, Color(0, 0, 0, 0.30))
	p.bordo(forma, Visiera.CONTORNO, 2.0)
	# Il posto dell'altro pollice, vuoto.
	if gesto == 0:
		p.anello(x + 88, y + 36, 6, Visiera.CONTORNO, 1.6)
		p.tondo(x + 27, y + 30, 12, Visiera.ORO)
		p.tondo(x + 27, y + 30, 4, Visiera.SULL_ORO)
		for a in 4:
			var verso := Vector2.from_angle(PI * 0.5 * a)
			p.linea(PackedVector2Array([p.punto(x + 27 + verso.x * 16, y + 30 + verso.y * 16), p.punto(x + 27 + verso.x * 21, y + 30 + verso.y * 21)]),
					Visiera.BIANCO, 2.6)
		return
	p.anello(x + 22, y + 33, 6, Visiera.CONTORNO, 1.6)
	if gesto == 1:
		p.tondo(x + 80, y + 28, 12, Visiera.ORO)
		p.linea(PackedVector2Array([p.punto(x + 58, y + 28), p.punto(x + 47, y + 28)]), Visiera.BIANCO, 2.6)
		p.linea(PackedVector2Array([p.punto(x + 51, y + 23), p.punto(x + 46, y + 28), p.punto(x + 51, y + 33)]), Visiera.BIANCO, 2.6)
		for a in 4:
			var verso := Vector2.from_angle(PI * 0.5 * a)
			p.linea(PackedVector2Array([p.punto(x + 80 + verso.x * 4.3, y + 28 + verso.y * 4.3), p.punto(x + 80 + verso.x * 8, y + 28 + verso.y * 8)]),
					Visiera.SULL_ORO, 2.1)
		p.tondo(x + 80, y + 28, 1.9, Visiera.SULL_ORO)
	else:
		p.tondo(x + 82, y + 33, 16, Visiera.ORO)
		SegniVisiera.dardo(p, x + 82, y + 33, 17, Visiera.SULL_ORO)
