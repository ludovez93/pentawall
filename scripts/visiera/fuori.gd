class_name VisieraFuori
extends SchermataVisiera

## **FUORI!**: chi ti ha preso, come rientri e quanto manca (la doppia riga che si riempie). Dura il secondo di
## `Arena.STACCO`. Il casco grande c'è quando c'è la sua immagine (`casco_grande_<nome>`); se no lo stesso, senza.

const ENTRA := 0.15
const CASCO := Vector2(527.5, 402)

var _dati := {}
var _grande: Texture2D = null


func _init() -> void:
	super()
	scuro = 0.80
	# I tocchi passano: il pollice sulla leva resta suo, e al rientro si corre già.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `chi`: il nome di chi ti ha preso, «TORO», o vuoto; `come`: la riga su come si rientra; `tacche`: se nella
## partita si contano; `per`: quanto dura.
func racconta(dati: Dictionary) -> void:
	_dati = dati
	_grande = Visiera.immagine("casco_grande_%s" % String(dati["chi"]).to_lower()) if String(dati["chi"]) != "" else null
	apri()


func dice() -> String:
	return "" if _dati.is_empty() or not visible else "Ti ha preso %s" % Esito.nome(String(_dati["chi"])) \
			if String(_dati["chi"]) != "" else "Ti hanno preso"


func _righe(p: Penna) -> void:
	if _dati.is_empty():
		return
	var da := dal_casco(360.0) if _grande != null else -p.dx
	p.righe(da, 812, 205, Visiera.RIGA_SPENTA)
	p.righe(da, lerpf(da, 812.0, clampf(eta / float(_dati["per"]), 0.0, 1.0)), 205)


func _disegna(p: Penna) -> void:
	if _dati.is_empty():
		return
	var entra := smoothstep(0.0, ENTRA, eta)
	if _grande != null:
		p.tela.draw_texture_rect(_grande, Rect2(Vector2(minf(p.dx, 0.0) - CASCO.x * (1.0 - entra), 0) * p.u,
				CASCO * p.u), false)
	p.alfa = entra
	p.scritta("FUORI!", 452, 190, 82, Visiera.S_TITOLO)
	p.scritta(dice(), 455, 246, 30, Visiera.S_SCELTA)
	p.scritta(String(_dati["come"]), 455, 274, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	if bool(_dati["tacche"]):
		for i in Arena.COLPI_PER_USCIRE:
			p.tacca(455 + i * 62, 292, 54, 20, true)


func _a_ogni_fotogramma(_delta: float) -> void:
	ridisegna()
