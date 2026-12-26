class_name Vestizione
extends RefCounted

## Il carattere delle insegne dell'arena, e le scritte del cubo sopra la vasca (`VestitoArena.cubo`): dal 26/12/2026 è
## quello dell'interfaccia, il più pesante, largo quanto quello di prima (Russo One). Dentro ha le misure ridotte
## (mipmap), sennò da lontano le lettere si sgranano: vedi `Muratura.carattere`.

const PESO_INSEGNE := {"peso": 900, "largo": 100}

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
	var base := load(Visiera.CARATTERE) as FontFile
	if base == null:
		_carattere = Muratura.carattere()
		return _carattere
	var copia: FontFile = base.duplicate()
	copia.generate_mipmaps = true
	var pesante := FontVariation.new()
	pesante.base_font = copia
	pesante.variation_opentype = {Visiera.PESO: PESO_INSEGNE["peso"], Visiera.LARGHEZZA: PESO_INSEGNE["largo"]}
	_carattere = pesante
	return _carattere
