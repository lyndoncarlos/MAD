class_name StoreScreen
extends CanvasLayer
## The Sari-sari Store (KAN-86): spend Anito Essence on Spirit Awakening upgrades.
## Rules live in Awakenings and saving in SaveService; this only shows them.

signal closed

const ORDER: Array[StringName] = [&"spirit_vitality", &"spirit_agility", &"spirit_awareness", &"lucky_talisman"]
const STAT_LABELS := {
	&"max_hp_mult": "Max HP",
	&"move_speed_mult": "Move speed",
	&"pickup_radius_mult": "Pickup range",
	&"rerolls": "Rerolls per run",
}

var _service: Node
var _upgrades: Array = []
var _balance: Label
var _cards: Array[Label] = []
var _buy_buttons: Array[Button] = []
var _footer: HBoxContainer
var _refund: Button
var _back: Button
var _confirm: VBoxContainer
var _confirm_text: Label
var _cancel: Button


## `service` is SaveService (or a fresh instance of it in tests); `upgrades` is every AwakeningData.
func setup(service: Node, upgrades: Array) -> void:
	_service = service
	_upgrades = upgrades.duplicate()
	_upgrades.sort_custom(func(a: AwakeningData, b: AwakeningData) -> bool: return ORDER.find(a.id) < ORDER.find(b.id))
	layer = 21
	_build()
	_refresh()


## "+16% -> +24%", "0 -> 1", or just the current value once maxed.
static func bonus_text(data: AwakeningData, level: int) -> String:
	var now: String = _value_text(data, level)
	return now if level >= data.max_level() else "%s -> %s" % [now, _value_text(data, level + 1)]


static func _value_text(data: AwakeningData, level: int) -> String:
	if data.stat == &"rerolls":
		return str(roundi(data.value_per_level * level))
	return "+%d%%" % roundi(data.value_per_level * level * 100.0)


static func buy_text(save: SaveData, data: AwakeningData) -> String:
	var price: int = Awakenings.next_price(save, data)
	if price < 0:
		return "Maxed"
	if save.essence < price:
		return "Need %d more" % (price - save.essence)
	return "Buy - %d" % price


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.85)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 24)
	center.add_child(column)

	column.add_child(Baybayin.label(&"sari_sari", 26))
	var title: Label = _label("Sari-sari Store", 32)
	title.theme_type_variation = UiTheme.TITLE
	column.add_child(title)
	_balance = _label("", 24)
	column.add_child(_balance)

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	column.add_child(row)
	for i in _upgrades.size():
		var card := VBoxContainer.new()
		card.add_theme_constant_override(&"separation", 10)
		row.add_child(card)
		var text: Label = _label("", 18)
		text.custom_minimum_size = Vector2(240, 120)
		card.add_child(text)
		_cards.append(text)
		var button: Button = _button("", _buy.bind(i))
		button.custom_minimum_size = Vector2(240, 48)
		card.add_child(button)
		_buy_buttons.append(button)

	_footer = HBoxContainer.new()
	_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer.add_theme_constant_override(&"separation", 16)
	column.add_child(_footer)
	_refund = _button("Refund all", _ask_refund)
	_footer.add_child(_refund)
	_back = _button("[Esc] Back", _close)
	_footer.add_child(_back)

	_confirm = VBoxContainer.new()
	_confirm.add_theme_constant_override(&"separation", 12)
	_confirm.visible = false
	column.add_child(_confirm)
	_confirm_text = _label("", 20)
	_confirm.add_child(_confirm_text)
	var answers := HBoxContainer.new()
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 16)
	_confirm.add_child(answers)
	answers.add_child(_button("Refund", _do_refund))
	_cancel = _button("Cancel", _end_confirm)
	answers.add_child(_cancel)


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(180, 44)
	button.pressed.connect(action)
	return button


func _ready() -> void:
	_focus(_back)


func _focus(button: Button) -> void:
	if is_inside_tree():
		button.call_deferred("grab_focus")


func _refresh() -> void:
	var save: SaveData = _service.data
	_balance.text = "%d Essence" % save.essence
	for i in _upgrades.size():
		var data: AwakeningData = _upgrades[i]
		var level: int = Awakenings.level_of(save, data)
		_cards[i].text = "[%d] %s\nLevel %d/%d\n%s\n%s" % [
			i + 1, data.display_name, level, data.max_level(), STAT_LABELS.get(data.stat, ""), bonus_text(data, level)]
		var price: int = Awakenings.next_price(save, data)
		_buy_buttons[i].text = buy_text(save, data)
		_buy_buttons[i].disabled = price < 0 or save.essence < price or _confirm.visible
	_refund.disabled = Awakenings.spent(save, _upgrades) == 0


func _buy(index: int) -> void:
	if _confirm.visible or index < 0 or index >= _upgrades.size():
		return
	if _service.buy_awakening(_upgrades[index]):
		Sfx.play(&"ui_buy")
	_refresh()
	if _buy_buttons[index].disabled and _buy_buttons[index].has_focus():
		_focus(_back)


func _ask_refund() -> void:
	var total: int = Awakenings.spent(_service.data, _upgrades)
	if total == 0:
		return
	_confirm_text.text = "Get back %d Essence and reset all upgrades to level 0?" % total
	_footer.visible = false
	_confirm.visible = true
	_refresh()
	_focus(_cancel)


func _do_refund() -> void:
	if not _confirm.visible:
		return
	_service.refund_awakenings(_upgrades)
	_end_confirm()


func _end_confirm() -> void:
	_confirm.visible = false
	_footer.visible = true
	_refresh()
	_focus(_back)


func _close() -> void:
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _confirm.visible:
			_end_confirm()
		else:
			_close()
		return
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var index: int = [KEY_1, KEY_2, KEY_3, KEY_4].find(key_event.keycode)
	if index >= 0:
		get_viewport().set_input_as_handled()
		_buy(index)
