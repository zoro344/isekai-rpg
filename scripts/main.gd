extends Node2D

const WORLD_SIZE := Vector2(960, 640)
const PLAYER_SPEED := 105.0
const INTERACT_DISTANCE := 48.0

var player_pos := Vector2(475, 350)
var player_hp := 10
var player_max_hp := 10
var gold := 25
var potions := 1
var slimes_defeated := 0
var quest_state := 0 # 0 not offered, 1 accepted, 2 complete
var game_minutes := 8 * 60
var attack_cooldown := 0.0
var message_timer := 0.0
var message_text := ""
var dialogue_open := false
var current_npc := ""
var current_line := ""
var current_choices: Array[String] = []
var touch_direction := Vector2.ZERO
var touch_attack := false

var npcs := [
	{"id":"guard", "name":"Rolan", "role":"Village Guard", "pos":Vector2(480, 305), "color":Color("#4f78bd")},
	{"id":"merchant", "name":"Mira", "role":"Merchant", "pos":Vector2(260, 220), "color":Color("#d78a45")},
	{"id":"farmer", "name":"Toma", "role":"Farmer", "pos":Vector2(690, 390), "color":Color("#d5b34e")},
	{"id":"mage", "name":"Eli", "role":"Apprentice Mage", "pos":Vector2(760, 175), "color":Color("#a66bd1")}
]
var slimes := [
	{"pos":Vector2(790, 505), "hp":2, "alive":true},
	{"pos":Vector2(850, 545), "hp":2, "alive":true},
	{"pos":Vector2(720, 555), "hp":2, "alive":true}
]

var ui_layer: CanvasLayer
var hud_label: Label
var clock_label: Label
var message_label: Label
var dialogue_panel: PanelContainer
var dialogue_name: Label
var dialogue_text: Label
var choices_box: VBoxContainer
var quest_label: Label

func _ready() -> void:
	_register_input_actions()
	_build_ui()
	_update_hud()
	queue_redraw()

func _process(delta: float) -> void:
	if not dialogue_open:
		var direction := Vector2.ZERO
		direction.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
		direction.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
		direction += touch_direction
		if direction.length() > 1.0:
			direction = direction.normalized()
		player_pos += direction * PLAYER_SPEED * delta
		player_pos.x = clampf(player_pos.x, 18.0, WORLD_SIZE.x - 18.0)
		player_pos.y = clampf(player_pos.y, 18.0, WORLD_SIZE.y - 18.0)
		if Input.is_action_just_pressed("interact"):
			_interact()
		if Input.is_action_just_pressed("attack") or touch_attack:
			_attack()
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""
	game_minutes += int(delta * 2.0)
	if game_minutes >= 24 * 60:
		game_minutes = 0
	_update_clock()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and dialogue_open:
		_close_dialogue()

func _draw() -> void:
	# Grass base and pixel-like grass texture.
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#42bd59"))
	for y in range(12, 640, 32):
		for x in range(12, 960, 32):
			var seed_value := (x * 17 + y * 31) % 11
			if seed_value < 4:
				draw_rect(Rect2(x + seed_value, y + 5, 3, 3), Color("#239b4b"))
			elif seed_value == 7:
				draw_rect(Rect2(x + 8, y + 17, 3, 3), Color("#79d85d"))
	# Main village roads.
	draw_rect(Rect2(0, 285, 960, 66), Color("#efbd7b"))
	draw_rect(Rect2(425, 0, 70, 640), Color("#efbd7b"))
	draw_rect(Rect2(120, 190, 180, 55), Color("#efbd7b"))
	draw_rect(Rect2(650, 120, 210, 48), Color("#efbd7b"))
	# Path edging pixels.
	for x in range(0, 960, 24):
		draw_rect(Rect2(x, 282, 4, 3), Color("#d69c62"))
		draw_rect(Rect2(x, 351, 4, 3), Color("#d69c62"))
	# Decorative flowers, stones and trees.
	for p in [Vector2(90,90), Vector2(160,400), Vector2(350,120), Vector2(610,90), Vector2(900,260), Vector2(350,540), Vector2(610,470)]:
		draw_rect(Rect2(p, Vector2(5,5)), Color("#fff2a6"))
		draw_rect(Rect2(p + Vector2(4,2), Vector2(4,4)), Color("#ed6b62"))
	for p in [Vector2(70,180), Vector2(340,460), Vector2(620,220), Vector2(900,450)]:
		_draw_tree(p)
	_draw_house(Vector2(105, 35), "PUB", Color("#397ec0"))
	_draw_house(Vector2(610, 18), "INN", Color("#4c9aab"))
	_draw_house(Vector2(145, 405), "SHOP", Color("#c84d55"))
	# Fence and lamp posts.
	for x in range(690, 900, 24):
		draw_rect(Rect2(x, 105, 6, 34), Color("#9b5a2e"))
		draw_rect(Rect2(x-3, 103, 12, 6), Color("#c17b3d"))
	draw_rect(Rect2(690, 104, 210, 5), Color("#a96735"))
	for p in [Vector2(390,250), Vector2(555,250), Vector2(390,390), Vector2(555,390)]:
		draw_rect(Rect2(p, Vector2(8,35)), Color("#8b542e"))
		draw_rect(Rect2(p - Vector2(5,5), Vector2(18,12)), Color("#788ca0"))
		draw_rect(Rect2(p - Vector2(2,8), Vector2(12,5)), Color("#f8c65d"))
	# Central fountain.
	draw_rect(Rect2(450, 292, 60, 55), Color("#8795a9"))
	draw_rect(Rect2(456, 285, 48, 13), Color("#b7c4d5"))
	draw_rect(Rect2(470, 270, 18, 22), Color("#647c9c"))
	draw_rect(Rect2(474, 264, 10, 9), Color("#d3e6ed"))
	# Slimes.
	for slime in slimes:
		if slime["alive"]:
			_draw_slime(slime["pos"])
	# NPCs and player.
	for npc in npcs:
		_draw_character(npc["pos"], npc["color"], npc["name"])
	_draw_character(player_pos, Color("#f05bb4"), "YOU")
	draw_rect(Rect2(player_pos + Vector2(-5, 12), Vector2(10, 2)), Color("#1c4a2a"))

func _draw_tree(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(11, 20), Vector2(12, 25)), Color("#87532f"))
	draw_rect(Rect2(p + Vector2(0, 0), Vector2(34, 29)), Color("#167c42"))
	draw_rect(Rect2(p + Vector2(5, -7), Vector2(28, 28)), Color("#29a94e"))
	draw_rect(Rect2(p + Vector2(11, -11), Vector2(15, 14)), Color("#45cf58"))
	draw_rect(Rect2(p + Vector2(4, 7), Vector2(7, 6)), Color("#68df62"))

func _draw_house(p: Vector2, sign_text: String, roof: Color) -> void:
	draw_rect(Rect2(p + Vector2(0, 22), Vector2(105, 62)), Color("#d8b080"))
	draw_rect(Rect2(p - Vector2(7, 0), Vector2(119, 31)), roof)
	for x in range(int(p.x), int(p.x + 105), 15):
		draw_rect(Rect2(x, p.y + 4, 8, 5), roof.lightened(0.18))
	draw_rect(Rect2(p + Vector2(43, 48), Vector2(20, 36)), Color("#74452c"))
	draw_rect(Rect2(p + Vector2(10, 42), Vector2(18, 17)), Color("#8bc8df"))
	draw_rect(Rect2(p + Vector2(77, 42), Vector2(18, 17)), Color("#8bc8df"))
	draw_rect(Rect2(p + Vector2(28, -4), Vector2(48, 20)), Color("#f1d3a2"))
	draw_string(ThemeDB.fallback_font, p + Vector2(32, 10), sign_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#4c3526"))

func _draw_character(p: Vector2, tint: Color, _tag: String) -> void:
	draw_rect(Rect2(p + Vector2(-7, -2), Vector2(14, 15)), tint.darkened(0.15))
	draw_rect(Rect2(p + Vector2(-6, -12), Vector2(12, 11)), Color("#f2c69f"))
	draw_rect(Rect2(p + Vector2(-7, -14), Vector2(14, 5)), tint.darkened(0.25))
	draw_rect(Rect2(p + Vector2(-4, -8), Vector2(2, 2)), Color("#29232b"))
	draw_rect(Rect2(p + Vector2(3, -8), Vector2(2, 2)), Color("#29232b"))
	draw_rect(Rect2(p + Vector2(-6, 12), Vector2(4, 5)), Color("#44364a"))
	draw_rect(Rect2(p + Vector2(2, 12), Vector2(4, 5)), Color("#44364a"))

func _draw_slime(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-9, -5), Vector2(18, 13)), Color("#62d9a0"))
	draw_rect(Rect2(p + Vector2(-6, -9), Vector2(12, 5)), Color("#8bf0b8"))
	draw_rect(Rect2(p + Vector2(-5, 0), Vector2(3, 3)), Color("#164c46"))
	draw_rect(Rect2(p + Vector2(3, 0), Vector2(3, 3)), Color("#164c46"))

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(root)

	var top := PanelContainer.new()
	top.position = Vector2(8, 8)
	top.custom_minimum_size = Vector2(210, 54)
	root.add_child(top)
	var top_box := VBoxContainer.new()
	top.add_child(top_box)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 12)
	top_box.add_child(hud_label)
	clock_label = Label.new()
	clock_label.add_theme_font_size_override("font_size", 10)
	top_box.add_child(clock_label)

	quest_label = Label.new()
	quest_label.position = Vector2(8, 68)
	quest_label.add_theme_color_override("font_color", Color("#fff4d8"))
	quest_label.add_theme_color_override("font_shadow_color", Color("#263c24"))
	quest_label.add_theme_constant_override("shadow_offset_x", 1)
	quest_label.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(quest_label)

	message_label = Label.new()
	message_label.position = Vector2(130, 12)
	message_label.size = Vector2(220, 28)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_color_override("font_color", Color("#fff2b8"))
	root.add_child(message_label)

	# Touch controls for Android.
	var controls := HBoxContainer.new()
	controls.position = Vector2(8, 190)
	controls.add_theme_constant_override("separation", 5)
	root.add_child(controls)
	var left_col := VBoxContainer.new()
	controls.add_child(left_col)
	_add_hold_button(left_col, "▲", Vector2.UP)
	var mid := HBoxContainer.new()
	left_col.add_child(mid)
	_add_hold_button(mid, "◀", Vector2.LEFT)
	_add_hold_button(mid, "▼", Vector2.DOWN)
	_add_hold_button(mid, "▶", Vector2.RIGHT)

	var actions := VBoxContainer.new()
	actions.position = Vector2(390, 190)
	root.add_child(actions)
	var talk_button := Button.new()
	talk_button.text = "TALK"
	talk_button.custom_minimum_size = Vector2(78, 30)
	talk_button.pressed.connect(_interact)
	actions.add_child(talk_button)
	var attack_button := Button.new()
	attack_button.text = "ATTACK"
	attack_button.custom_minimum_size = Vector2(78, 30)
	attack_button.pressed.connect(_attack)
	actions.add_child(attack_button)
	var potion_button := Button.new()
	potion_button.text = "POTION"
	potion_button.custom_minimum_size = Vector2(78, 30)
	potion_button.pressed.connect(_use_potion)
	actions.add_child(potion_button)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.position = Vector2(92, 145)
	dialogue_panel.size = Vector2(296, 116)
	dialogue_panel.visible = false
	root.add_child(dialogue_panel)
	var dialogue_box := VBoxContainer.new()
	dialogue_panel.add_child(dialogue_box)
	dialogue_name = Label.new()
	dialogue_name.add_theme_font_size_override("font_size", 13)
	dialogue_box.add_child(dialogue_name)
	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.custom_minimum_size = Vector2(270, 32)
	dialogue_text.add_theme_font_size_override("font_size", 10)
	dialogue_box.add_child(dialogue_text)
	choices_box = VBoxContainer.new()
	dialogue_box.add_child(choices_box)

func _register_input_actions() -> void:
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
	var interact_key := InputEventKey.new()
	interact_key.keycode = KEY_E
	InputMap.action_add_event("interact", interact_key)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
	var attack_key := InputEventKey.new()
	attack_key.keycode = KEY_SPACE
	InputMap.action_add_event("attack", attack_key)

func _set_touch_direction(direction: Vector2) -> void:
	touch_direction = direction

func _clear_touch_direction(direction: Vector2) -> void:
	if touch_direction == direction:
		touch_direction = Vector2.ZERO

func _add_hold_button(parent: Node, caption: String, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(35, 29)
	parent.add_child(button)
	button.button_down.connect(_set_touch_direction.bind(direction))
	button.button_up.connect(_clear_touch_direction.bind(direction))

func _update_hud() -> void:
	hud_label.text = "HP %d/%d   Gold %d   Potions %d" % [player_hp, player_max_hp, gold, potions]
	if quest_state == 0:
		quest_label.text = "Quest: Talk to the village guard"
	elif quest_state == 1:
		quest_label.text = "Quest: Defeat 3 forest slimes (%d/3)" % slimes_defeated
	else:
		quest_label.text = "Quest complete: A Friend of the Village"
	_update_clock()

func _update_clock() -> void:
	var hours := int(game_minutes / 60) % 24
	var minutes := game_minutes % 60
	clock_label.text = "Village time  %02d:%02d" % [hours, minutes]

func _show_message(text: String) -> void:
	message_text = text
	message_label.text = text
	message_timer = 2.8

func _interact() -> void:
	var nearest: Dictionary = {}
	var best := INTERACT_DISTANCE
	for npc in npcs:
		var distance: float = player_pos.distance_to(npc["pos"])
		if distance < best:
			best = distance
			nearest = npc
	if nearest.is_empty():
		_show_message("Move closer to a villager to talk.")
		return
	_open_npc_dialogue(nearest["id"])

func _open_npc_dialogue(npc_id: String) -> void:
	current_npc = npc_id
	dialogue_open = true
	dialogue_panel.visible = true
	for child in choices_box.get_children():
		child.queue_free()
	match npc_id:
		"guard":
			dialogue_name.text = "Rolan — Village Guard"
			if quest_state == 0:
				current_line = "The forest slimes are getting too close to the road. Could you help us?"
				_set_choices(["I'll take care of them.", "Tell me about this village.", "Not right now."])
			elif quest_state == 1:
				current_line = "Have you dealt with the slimes? We need the road to be safe."
				_set_choices(["I'm still working on it.", "Where can I find them?"])
			else:
				current_line = "You helped protect our village. You have my thanks, traveller."
				_set_choices(["Glad I could help.", "Goodbye."])
		"merchant":
			dialogue_name.text = "Mira — Merchant"
			current_line = "Welcome! A small healing potion costs 10 gold."
			_set_choices(["Buy a healing potion (10 gold).", "What is this place?", "Goodbye."])
		"farmer":
			dialogue_name.text = "Toma — Farmer"
			current_line = "The eastern forest is full of little green slimes. Usually harmless, until there are too many."
			_set_choices(["Any advice for the forest?", "How is your farm?", "Goodbye."])
		"mage":
			dialogue_name.text = "Eli — Apprentice Mage"
			current_line = "I'm studying beginner magic. Slimes are weak to a firm hit, though I wouldn't recommend getting surrounded."
			_set_choices(["Tell me about magic.", "Goodbye."])
	dialogue_text.text = current_line

func _set_choices(options: Array) -> void:
	current_choices.clear()
	for option in options:
		current_choices.append(str(option))
		var button := Button.new()
		button.text = str(option)
		button.custom_minimum_size = Vector2(270, 22)
		button.add_theme_font_size_override("font_size", 9)
		button.pressed.connect(_choose_dialogue.bind(str(option)))
		choices_box.add_child(button)

func _choose_dialogue(choice: String) -> void:
	match current_npc:
		"guard":
			if choice == "I'll take care of them.":
				quest_state = 1
				_show_message("Quest accepted: Clear the forest road!")
			elif choice == "Tell me about this village.":
				dialogue_text.text = "Willowbrook is a quiet trading village. The road north leads to the old forest."
				_set_choices(["Thanks for the information.", "Goodbye."])
				return
			elif choice == "I'm still working on it.":
				dialogue_text.text = "Be careful out there. Come back when the road is safe."
				_set_choices(["Goodbye."])
				return
			elif choice == "Where can I find them?":
				dialogue_text.text = "Head east, beyond the fence and the berry bushes."
				_set_choices(["I'll look for them.", "Goodbye."])
				return
			else:
				_close_dialogue()
				return
		"merchant":
			if choice == "Buy a healing potion (10 gold).":
				if gold >= 10:
					gold -= 10
					potions += 1
					_show_message("Bought a healing potion.")
				else:
					_show_message("You don't have enough gold.")
			elif choice == "What is this place?":
				dialogue_text.text = "Willowbrook. Travellers stop here before exploring the eastern forest."
				_set_choices(["Thanks!", "Goodbye."])
				return
			else:
				_close_dialogue()
				return
		"farmer":
			if choice == "Any advice for the forest?":
				dialogue_text.text = "Keep your distance and strike when a slime comes close. The eastern path is safest."
				_set_choices(["Thank you.", "Goodbye."])
				return
			elif choice == "How is your farm?":
				dialogue_text.text = "Good soil, kind weather. I hope the monsters leave my crops alone."
				_set_choices(["Good luck with the harvest.", "Goodbye."])
				return
			else:
				_close_dialogue()
				return
		"mage":
			if choice == "Tell me about magic.":
				dialogue_text.text = "Magic uses mana. You'll learn more when you meet a proper academy mage."
				_set_choices(["Interesting.", "Goodbye."])
				return
			else:
				_close_dialogue()
				return
	_close_dialogue()
	_update_hud()

func _close_dialogue() -> void:
	dialogue_open = false
	dialogue_panel.visible = false
	_update_hud()

func _attack() -> void:
	if dialogue_open or attack_cooldown > 0.0:
		return
	attack_cooldown = 0.42
	var hit_any := false
	for slime in slimes:
		if slime["alive"] and player_pos.distance_to(slime["pos"]) < 39.0:
			slime["hp"] -= 1
			hit_any = true
			if slime["hp"] <= 0:
				slime["alive"] = false
				slimes_defeated += 1
				gold += 3
				_show_message("Slime defeated! +3 gold")
				if quest_state == 1 and slimes_defeated >= 3:
					quest_state = 2
					gold += 20
					_show_message("Quest complete! Guard reward: +20 gold")
			else:
				_show_message("You hit the slime!")
			break
	if not hit_any:
		_show_message("No slime in range.")
	_update_hud()

func _use_potion() -> void:
	if potions <= 0:
		_show_message("You have no potions.")
		return
	if player_hp >= player_max_hp:
		_show_message("Your health is already full.")
		return
	potions -= 1
	player_hp = mini(player_max_hp, player_hp + 5)
	_show_message("Used a potion. Restored health.")
	_update_hud()
