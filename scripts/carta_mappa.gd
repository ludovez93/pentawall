class_name CartaMappa
extends Button

## **La carta di una mappa** (tappa 18, passo 6): la sua foto, il nome grande e una riga che la descrive. La
## stessa carta sta accanto a GIOCA, dove dice su quale mappa si va, e una volta per mappa nella scelta
## (`SceltaMappa`). Pende come tutte le lamelle dell'interfaccia (`Comandi.lamella`).
##
## È un pulsante che si disegna da solo: niente nodi dentro, e la foto è un parallelogramma con la sua
## texture.

const BORDO := 5.0
## Quanto è alta la sfumatura fra la foto e le scritte.
const SFUMA := 34.0

var chiave := ""
var _foto: Texture2D
var _nome := ""
var _riga := ""
## La linguetta in alto a destra («CAMBIA», «SCELTA»); vuota, non c'è.
var _linguetta := ""
var _nome_alto := 76
var _riga_alta := 24
var _scelta := false


func _init(misura := Vector2(320, 264), nome_alto := 76, riga_alta := 24) -> void:
	size = misura
	custom_minimum_size = misura
	_nome_alto = nome_alto
	_riga_alta = riga_alta
	for stato in ["normal", "hover", "focus", "pressed", "disabled"]:
		add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


## `riga` prende il posto della descrizione della mappa; `scelta` accende il bordo d'oro.
func mostra(mappa: String, linguetta := "", scelta := false, riga := "") -> void:
	chiave = mappa
	var dati := Mappe.dati(mappa)
	_foto = Fondale.leggi(Fondale.carta(mappa))
	_nome = String(dati["nome"])
	_riga = riga if riga != "" else String(dati.get("riga", ""))
	_linguetta = linguetta
	_scelta = scelta
	queue_redraw()


func nome_mostrato() -> String:
	return _nome


func riga_mostrata() -> String:
	return _riga


func linguetta_mostrata() -> String:
	return _linguetta


## Quanto è alta la riga: quanto chiesto, o meno se la carta è stretta (uno schermo da 16:9).
func alta_la_riga() -> int:
	return _quanto_ci_sta(Comandi.carattere_testo(), _riga, _riga_alta)


## E il nome, che dalla tappa 18, passo 8 può essere lungo (IL CASTELLO): si rimpicciolisce lui, non esce dalla carta.
func alto_il_nome() -> int:
	return _quanto_ci_sta(Comandi.carattere_titolo(), _nome, _nome_alto)


func _quanto_ci_sta(carattere: Font, testo: String, chiesto: int) -> int:
	var largo := carattere.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, chiesto).x
	return mini(chiesto, floori(chiesto * (size.x - 34.0) / maxf(largo, 1.0)))


## Di quanto il disegno esce ai due lati del rettangolo: l'inclinazione.
func sporge() -> float:
	return size.y * 0.5 * Comandi.OBLIQUO


func _draw() -> void:
	var tutto := Rect2(Vector2.ZERO, size)
	draw_style_box(Comandi.lamella(Comandi.NAVY, 1.0), tutto)
	var dentro := tutto.grow(-BORDO)
	# In basso la fascia navy delle scritte; sopra la foto, intera, che ci sfuma dentro.
	var fascia := float(_nome_alto) * 0.80 + float(_riga_alta) * 1.35 + 14.0
	var quadro := Rect2(dentro.position, Vector2(dentro.size.x, size.y - BORDO - fascia))
	if _foto != null:
		_parallelogramma(quadro, Color.WHITE, Color.WHITE, _foto)
	else:
		_parallelogramma(quadro, Comandi.NAVY_CHIARO, Comandi.NAVY)
	_parallelogramma(Rect2(quadro.position.x, quadro.end.y - SFUMA, quadro.size.x, SFUMA),
			Color(Comandi.NAVY, 0.0), Comandi.NAVY)
	var bordo := Comandi.lamella(Color.WHITE, 1.0)
	bordo.draw_center = false
	bordo.shadow_size = 0
	bordo.border_color = Comandi.ORO if _scelta else Color(Comandi.ARGENTO, 0.85)
	bordo.set_border_width_all(6 if _scelta else 3)
	draw_style_box(bordo, tutto)
	if is_pressed():
		_parallelogramma(dentro, Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.18))

	var titolo := Comandi.carattere_titolo()
	var testo := Comandi.carattere_testo()
	var y_riga := size.y - BORDO - float(_riga_alta) * 0.52
	var y_nome := y_riga - float(_riga_alta) * 1.12
	draw_string(titolo, Vector2(_a_sinistra(y_nome) + 18.0, y_nome), _nome, HORIZONTAL_ALIGNMENT_LEFT, -1, alto_il_nome(), Color.WHITE)
	draw_string(testo, Vector2(_a_sinistra(y_riga) + 18.0, y_riga), _riga, HORIZONTAL_ALIGNMENT_LEFT, -1, alta_la_riga(),
			Color(1, 1, 1, 0.92))
	if _linguetta != "":
		_disegna_la_linguetta(titolo)


func _disegna_la_linguetta(carattere: Font) -> void:
	var alta := 44.0
	var misura := carattere.get_string_size(_linguetta, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
	var larga := misura.x + 36.0
	var posto := Rect2(size.x + sporge() - larga - alta * 0.5 * Comandi.OBLIQUO - 2.0, -4.0, larga, alta)
	draw_style_box(Comandi.lamella(Comandi.ORO, 1.0), posto)
	draw_string(carattere, posto.position + Vector2(18.0, alta * 0.5 + 10.0), _linguetta,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Comandi.NAVY)


## Dove comincia la carta alla quota `y`: pende verso destra in alto.
func _a_sinistra(y: float) -> float:
	return (size.y * 0.5 - y) * Comandi.OBLIQUO


## Un rettangolo inclinato come la carta: due colori, sopra e sotto, o una foto tagliata a riempirlo.
func _parallelogramma(r: Rect2, sopra: Color, sotto: Color, foto: Texture2D = null) -> void:
	var su := _a_sinistra(r.position.y)
	var giu := _a_sinistra(r.end.y)
	var punti := PackedVector2Array([Vector2(r.position.x + su, r.position.y), Vector2(r.end.x + su, r.position.y),
			Vector2(r.end.x + giu, r.end.y), Vector2(r.position.x + giu, r.end.y)])
	var colori := PackedColorArray([sopra, sopra, sotto, sotto])
	if foto == null:
		draw_polygon(punti, colori)
		return
	# Il riquadro che contiene il parallelogramma si riempie della foto, tagliata dove avanza.
	var largo := r.size.x + absf(su - giu)
	var scala := maxf(largo / foto.get_width(), r.size.y / foto.get_height())
	var parte := Vector2(largo, r.size.y) / (foto.get_size() * scala)
	var angolo := (Vector2.ONE - parte) * 0.5
	var uv := PackedVector2Array()
	for p in punti:
		uv.append(angolo + Vector2((p.x - r.position.x - giu) / largo, (p.y - r.position.y) / r.size.y) * parte)
	draw_polygon(punti, colori, uv, foto)
