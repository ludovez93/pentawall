class_name Vestizione
extends RefCounted

## Il carattere delle insegne dell'arena, e le scritte del cubo sopra la vasca (`VestitoArena.cubo`). Il carattere è
## libero (`assets/LICENZE.md`).

const CARATTERE_INSEGNE := "res://assets/font/RussoOne-Regular.ttf"

static var _carattere: Font = null


## Scrive sul tabellone: la riga grande (il tempo) e quella piccola (chi comanda).
static func aggiorna_tabellone(tabellone: Node3D, grande: String, piccola: String) -> void:
	if tabellone == null:
		return
	for lato in tabellone.get_children():
		var r0 := lato.get_node_or_null("riga_0") as Label3D
		var r1 := lato.get_node_or_null("riga_1") as Label3D
		if r0 != null and r0.text != grande:
			r0.text = grande
		if r1 != null and r1.text != piccola:
			r1.text = piccola


static func carattere_insegne() -> Font:
	if _carattere != null:
		return _carattere
	var base: Font = load(CARATTERE_INSEGNE)
	if base is FontFile:
		var copia: FontFile = (base as FontFile).duplicate()
		copia.generate_mipmaps = true
		_carattere = copia
	else:
		_carattere = Muratura.carattere()
	return _carattere
