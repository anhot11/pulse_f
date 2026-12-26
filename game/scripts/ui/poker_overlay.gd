class_name PokerOverlay
extends Control
## Póker a prendas: tres cartas contra la croupier en overlay a pantalla completa.
## Ganar o perder afecta a la ropa del personaje (quitar/poner una prenda) o, si está
## desnuda, a la actividad del plug. Las apuestas usan monedas del juego.

signal bet_result(delta_coins: int, msg: String)
## Resultado de la mano tras plantarse: "win" / "lose" / "tie".
signal outcome(kind: String)
signal closed

const BETS := [5, 10, 25]
const RANKS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
const SUITS := ["♠", "♥", "♦", "♣"]
const INK := Color("e8e6f0")

var _coins := 0
var _bet := 10
var _player: Array[String] = []
var _dealer: Array[String] = []
var _deck: Array[String] = []
var _phase := "bet"
var _msg_lbl: Label
var _player_row: HBoxContainer
var _dealer_row: HBoxContainer
var _hit_btn: Button
var _stand_btn: Button
var _again_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("171321")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 24
	col.offset_top = 24
	col.offset_right = -24
	col.offset_bottom = -24
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var t := Label.new()
	t.text = "PÓKER A PRENDAS"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color("ff8fc8"))
	top.add_child(t)
	var out := UiKit.chip("Salir", true, func() -> void:
		closed.emit()
		visible = false, Color("d94c4c"))
	out.custom_minimum_size = Vector2(110, 56)
	top.add_child(out)
	col.add_child(top)
	col.add_child(_row_label("Croupier"))
	_dealer_row = HBoxContainer.new()
	_dealer_row.add_theme_constant_override("separation", 8)
	col.add_child(_dealer_row)
	col.add_child(_row_label("Tú"))
	_player_row = HBoxContainer.new()
	_player_row.add_theme_constant_override("separation", 8)
	col.add_child(_player_row)
	_msg_lbl = Label.new()
	_msg_lbl.add_theme_font_size_override("font_size", 20)
	_msg_lbl.add_theme_color_override("font_color", INK)
	col.add_child(_msg_lbl)
	var bets := HBoxContainer.new()
	bets.add_theme_constant_override("separation", 8)
	for b: int in BETS:
		var bc := UiKit.chip("$%d" % b, b == _bet, func() -> void:
			_bet = b
			_refresh(), Color("7a1f3d"))
		bets.add_child(bc)
	col.add_child(bets)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	_hit_btn = UiKit.chip("Pedir carta", true, hit, Color("2f7fd6"))
	_stand_btn = UiKit.chip("Plantarse", true, stand, Color("0e7c66"))
	_again_btn = UiKit.chip("Repartir", true, deal, Color("b3212f"))
	for b: Button in [_hit_btn, _stand_btn, _again_btn]:
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btns.add_child(b)
	col.add_child(btns)
	visible = false


static func _row_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", INK)
	return l


## Abre el overlay con las monedas actuales y la ficha elegida.
func open(coins: int, bet := 10) -> void:
	_coins = coins
	if bet in BETS:
		_bet = bet
	_phase = "bet"
	_player.clear()
	_dealer.clear()
	visible = true
	_refresh()


## Reparte tres cartas a cada uno y cobra la apuesta.
func deal() -> void:
	_deck.clear()
	for s: String in SUITS:
		for r: String in RANKS:
			_deck.append(r + s)
	_deck.shuffle()
	_player.clear()
	_dealer.clear()
	for i in 3:
		_player.append(_deck.pop_back())
		_dealer.append(_deck.pop_back())
	_phase = "draw"
	_coins -= _bet
	bet_result.emit(-_bet, "Apuesta $" + str(_bet))
	_refresh()


## Carta extra mientras el jugador no se plante (máximo cinco).
func hit() -> void:
	if _phase != "draw" or _player.size() >= 5:
		return
	_player.append(_deck.pop_back())
	_refresh()


## Se planta: la croupier compra hasta 17 o cinco cartas y se resuelve la mano.
func stand() -> void:
	if _phase != "draw":
		return
	while _dealer.size() < 5 and hand_score(_dealer) < 170000:
		_dealer.append(_deck.pop_back())
	_phase = "done"
	var ps := hand_score(_player)
	var ds := hand_score(_dealer)
	if ps > ds:
		_coins += _bet * 2
		bet_result.emit(_bet * 2, "¡Ganas la mano! +$" + str(_bet * 2))
		outcome.emit("win")
	elif ps < ds:
		bet_result.emit(0, "Pierdes la mano")
		outcome.emit("lose")
	else:
		_coins += _bet
		bet_result.emit(_bet, "Empate: recuperas la apuesta")
		outcome.emit("tie")
	_refresh()


## Puntuación simple: cartas + pares + trío + escalera.
static func hand_score(cards: Array[String]) -> int:
	var ranks: Array[int] = []
	for c: String in cards:
		ranks.append(RANKS.find(c.substr(0, c.length() - 1)) + 2)
	ranks.sort()
	var counts: Dictionary = {}
	for r: int in ranks:
		counts[r] = int(counts.get(r, 0)) + 1
	var score := 0
	for r: int in ranks:
		score += r
	for k: Variant in counts:
		match int(counts[k]):
			3:
				score += 90000
			2:
				score += 12000
	if ranks.size() == 5:
		var straight := true
		for i in 4:
			if ranks[i + 1] != ranks[i] + 1:
				straight = false
		if straight:
			score += 60000
	return score


static func _card(card: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = card
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color",
		Color("b3212f") if ("♥" in card or "♦" in card) else Color("1f2937"))
	p.add_child(l)
	return p


func _refresh() -> void:
	UiKit.clear(_dealer_row)
	UiKit.clear(_player_row)
	for c: String in _dealer:
		_dealer_row.add_child(_card(c))
	for c: String in _player:
		_player_row.add_child(_card(c))
	if _phase == "draw":
		_msg_lbl.text = "Ficha $" + str(_bet) + " · pide carta o plántate"
	elif _phase == "done":
		_msg_lbl.text = "Mano terminada · vuelve a repartir cuando quieras"
	else:
		_msg_lbl.text = "Elige ficha y pulsa Repartir"
	_hit_btn.disabled = _phase != "draw" or _player.size() >= 5
	_stand_btn.disabled = _phase != "draw"
	_again_btn.text = "Repartir" if _phase == "bet" else "Otra mano"
	_again_btn.disabled = _phase == "draw"