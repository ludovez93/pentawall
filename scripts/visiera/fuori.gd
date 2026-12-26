class_name VisieraFuori
extends SchermataVisiera

## **FUORI!**: chi ti ha preso, come rientri e quanto manca (la doppia riga che si riempie). Dura il secondo di
## `Arena.STACCO`. Il casco grande è di chi ti ha preso (`CascoVisiera.GRANDI`) e riflette la mappa che si gioca; se non
## si sa chi è stato, lo stesso, senza.

const ENTRA := 0.15

var _dati := {}
var _col_casco := false


func _init() -> void:
	super()
	scuro = 0.80
	# I tocchi passano: il pollice sulla leva resta suo, e al rientro si corre già.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ancora senza immagini: gliele dà chi ti prende.
	col_casco("")


## `chi`: il nome di chi ti ha preso, «TORO», o vuoto; `come`: la riga su come si rientra; `tacche`: se nella
## partita si contano; `per`: quanto dura; `mappa`: quella che si gioca.
func racconta(dati: Dictionary) -> void:
	_dati = dati
	_col_casco = casco.mostra_di(String(dati["chi"]), String(dati.get("mappa", Mappe.DI_SERIE)))
	casco.visible = _col_casco
	_entra()
	apri()


## Il casco entra da sinistra.
func _entra() -> void:
	casco_a_sinistra = 551.0 * (1.0 - smoothstep(0.0, ENTRA, eta))
	_disponi()


func dice() -> String:
	return "" if _dati.is_empty() or not visible else "Ti ha preso %s" % Esito.nome(String(_dati["chi"])) \
			if String(_dati["chi"]) != "" else "Ti hanno preso"


func _righe(p: Penna) -> void:
	if _dati.is_empty():
		return
	var da := dal_casco(360.0) if _col_casco else -p.dx
	p.righe(da, 812, 205, Visiera.RIGA_SPENTA)
	p.righe(da, lerpf(da, 812.0, clampf(eta / float(_dati["per"]), 0.0, 1.0)), 205)


func _disegna(p: Penna) -> void:
	if _dati.is_empty():
		return
	p.alfa = smoothstep(0.0, ENTRA, eta)
	p.scritta("FUORI!", 452, 190, 82, Visiera.S_TITOLO)
	p.scritta(dice(), 455, 246, 30, Visiera.S_SCELTA)
	p.scritta(String(_dati["come"]), 455, 274, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	if bool(_dati["tacche"]):
		for i in Arena.COLPI_PER_USCIRE:
			p.tacca(455 + i * 62, 292, 54, 20, true)


func _a_ogni_fotogramma(_delta: float) -> void:
	if casco_a_sinistra > 0.0:
		_entra()
	ridisegna()
