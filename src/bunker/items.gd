extends Control

const ORIGINAL_COLOURS := [
	Color(0.902, 0.565, 0.306, 1.0),
	Color(0.804, 0.408, 0.239, 1.0),
	Color(0.62, 0.271, 0.224, 1.0)
]

const DESCRIPTION_HOVER := 124
const DESCRIPTION_HIDE := 180

const OUTLINE_COLOUR := Color(.18, .133, .184, 1.)
const AMAZONITE_PATH := "[img]res://common/minerals/amazonite.png[/img] "
const WHITE_OUTLINE = preload("uid://bdsus7hm4q1wt")
const CANS := [
	preload("uid://b16xwu5q1ciq6"),
	preload("uid://cpj7wxhe60htk"),
	preload("uid://bwmilfdkmg5jy"),
	preload("uid://1bi3y7vqekod"),
	preload("uid://0si2vjuc320o"),
	preload("uid://bt8tcnwl77p6s"),
	preload("uid://d1xtw3bbpqjyv"),
	preload("uid://brcmdopci2qw6"),
	preload("uid://0wfjnj813qm3")
]

const HOTSPOT_TEXTURES := {
	HotspotManager.HotspotType.RAMPAGE: preload("uid://bpibdhtv5kvc2"),
	HotspotManager.HotspotType.PRECISION: preload("uid://dsa7fwefni8uk"),
	HotspotManager.HotspotType.CHAOS: preload("uid://dgb7br3oimfhn")
}

const SHELF_COLUMNS = 7
const SHELF_ROWS = 4
const ROW_PRICES = [
	29,
	114,
	723,
	1964
]
const UNLOCK_PRICES := [
	5,
	500,
	2000,
	0
]

@export var shelf_rows: Dictionary[HotspotManager.HotspotType, UpgradeRow]

# cans
@export var replacement_colours: Array[ColorTrio]

# description
@onready var description: HBoxContainer = $Description
@onready var description_text: RichTextLabel = $Description/Description/MarginContainer2/RichTextLabel
@onready var description_panel: NinePatchRect = $Description/Description/NinePatchRect

@onready var price_text: RichTextLabel = $Description/Price/MarginContainer2/RichTextLabel
@onready var price_panel: NinePatchRect = $Description/Price/NinePatchRect

# door
@onready var door: TextureRect = $Door/Door
@onready var hotspot_panel: NinePatchRect = $Door/Door/NinePatchRect
@onready var hotspot_texture: TextureRect = $Door/Door/NinePatchRect/TextureRect
@onready var unlock_button: TextureButton = $Door/Door/HBoxContainer/TextureButton
@onready var unlock_price: RichTextLabel = $Door/Door/HBoxContainer/MarginContainer/MarginContainer2/RichTextLabel
@onready var unlock_panel: NinePatchRect = $Door/Door/HBoxContainer/MarginContainer/NinePatchRect2

# shelves
@onready var shelves: TextureRect = $Shelves
@onready var grid_container: GridContainer = $Shelves/GridContainer

# selected panel
@onready var selected_texture: TextureRect = $SelectedPanel/Selected/SelectedTempest
@onready var selected_label: Label = $SelectedPanel/Selected/Label
@onready var selected_panel: NinePatchRect = $SelectedPanel

# navigation
@onready var rampage: TextureButton = $Tabs/Rampage
@onready var precision: TextureButton = $Tabs/Precision
@onready var chaos: TextureButton = $Tabs/Chaos
@onready var tabs: HBoxContainer = $Tabs

var selected_hotspot: HotspotManager.HotspotType = HotspotManager.HotspotType.RAMPAGE
var unlock_amount := 5

func _ready() -> void:
	rampage.mouse_entered.connect(hover_control.bind(rampage))
	rampage.mouse_exited.connect(off_hover_control.bind(rampage))
	rampage.pressed.connect(swap_hotspot.bind(HotspotManager.HotspotType.RAMPAGE))
	
	precision.mouse_entered.connect(hover_control.bind(precision))
	precision.mouse_exited.connect(off_hover_control.bind(precision))
	precision.pressed.connect(swap_hotspot.bind(HotspotManager.HotspotType.PRECISION))
	
	chaos.mouse_entered.connect(hover_control.bind(chaos))
	chaos.mouse_exited.connect(off_hover_control.bind(chaos))
	chaos.pressed.connect(swap_hotspot.bind(HotspotManager.HotspotType.CHAOS))
	
	
	unlock_button.mouse_entered.connect(hover_control.bind(unlock_button))
	unlock_button.mouse_exited.connect(off_hover_control.bind(unlock_button))
	unlock_button.pressed.connect(unlock_selected)
	
	SaveManager.loaded_save.connect(load_cans)
	
	swap_hotspot(HotspotManager.HotspotType.RAMPAGE)

func load_cans() -> void:
	HotspotManager.setup_stats()
	for h in SaveManager.save.unlocked_cans.keys():
		HotspotManager.unlock_hotspot(h)
		generate_cans(h)
		for p in SaveManager.save.unlocked_cans[h]:
			HotspotManager.upgrade_stat(h, grid_container.get_child(p[0] * SHELF_ROWS + p[1]))
	
	unlock_amount = UNLOCK_PRICES[HotspotManager.unlocked_hotspots.size()]
	
	if HotspotManager.unlocked_hotspots.size() == 0:
		return
	
	selected_hotspot = HotspotManager.unlocked_hotspots[0]
	swap_hotspot(HotspotManager.HotspotType.RAMPAGE)

func hover_control(c: Control) -> void:
	c.material.set_shader_parameter("width", 1)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)

func off_hover_control(c: Control) -> void:
	c.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func swap_hotspot(h: HotspotManager.HotspotType) -> void:
	selected_hotspot = h
	
	if HotspotManager.is_unlocked(selected_hotspot):
		door.hide()
		generate_cans(selected_hotspot)
		pop_shelf()
	else:
		show_door()
	
	selected_label.text = HotspotManager.HotspotType.find_key(selected_hotspot).to_lower()
	selected_texture.texture = HOTSPOT_TEXTURES[selected_hotspot]
	selected_panel.material.set_shader_parameter("replacement_colors", [
		HotspotManager.get_colours(selected_hotspot).dark
	])

func show_door() -> void:
	door.show()
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(door, "size:y", 134, .2)
	
	var c = HotspotManager.get_colours(selected_hotspot)
	hotspot_texture.texture = HOTSPOT_TEXTURES[selected_hotspot]
	hotspot_panel.material.set_shader_parameter("replacement_colors", [c.dark, c.light])
	unlock_button.disabled = !GameManager.can_afford(unlock_amount, Enums.Mineral.AMAZONITE)
	unlock_price.text = str(unlock_amount) + " [img]res://common/minerals/amazonite.png[/img]"
	unlock_panel.material.set_shader_parameter("replacement_colors", [c.dark, c.light])

func unlock_selected() -> void:
	if !GameManager.can_afford(unlock_amount, Enums.Mineral.AMAZONITE):
		return
	
	tabs.hide()
	
	var t = create_tween()
	t.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(door, "size:y", 0, 4.5)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUNKER_DOOR)
	t.finished.connect(tabs.show)
	unlock_button.disabled = true
	HotspotManager.unlock_hotspot(selected_hotspot)
	GameManager.add_mineral.emit(Enums.Mineral.AMAZONITE, -unlock_amount)
	unlock_amount = UNLOCK_PRICES[HotspotManager.unlocked_hotspots.size()]
	
	generate_cans(selected_hotspot)

func generate_cans(hotspot: HotspotManager.HotspotType) -> void:
	grid_container.get_children().map(func (x): x.queue_free())
	var unlocked_cans = SaveManager.save.unlocked_cans.get(hotspot, [])
	
	var outline = ShaderMaterial.new()
	outline.shader = WHITE_OUTLINE
	
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(HotspotManager.HotspotType.find_key(hotspot)) 
	
	for i in range(SHELF_COLUMNS * SHELF_ROWS):
		var new_can = TextureButton.new()
		new_can.texture_normal = CANS[rng.randi_range(0, CANS.size() - 1)]
		grid_container.add_child(new_can)
		
		new_can.material = outline.duplicate()
		new_can.material.set_shader_parameter("outline_color", OUTLINE_COLOUR)
		new_can.material.set_shader_parameter("original_colors", ORIGINAL_COLOURS)
		
		new_can.material.set_shader_parameter("replacement_colors", 
			replacement_colours[rng.randi_range(0, replacement_colours.size() - 1)].get_array())
		new_can.mouse_entered.connect(func (): hover_can(new_can))
		new_can.mouse_exited.connect(func (): off_hover_can(new_can))
		
		# we don't have any rows for this hotspot
		if !shelf_rows.has(hotspot):
			continue
		
		@warning_ignore("integer_division")
		var row = i / SHELF_COLUMNS
		var column = i % SHELF_COLUMNS
		var randomised_row = shuffled_row(selected_hotspot, row)
		
		if unlocked_cans.has([row, column]):
			set_bought(new_can)
		
		new_can.set_meta("row", row)
		new_can.set_meta("column", column)
		new_can.set_meta("hotspot", hotspot)
		new_can.set_meta("upgrade", shelf_rows[selected_hotspot].upgrades[randomised_row[column]])
		
		new_can.pressed.connect(buy_can.bind(row, column))

func check_last_row() -> void:
	var last = grid_container.get_children().filter(func (x): return x.get_meta("bought", false))
	AchievementManager.update(AchievementManager.A.HOTSPOT_CANS, last.size())

func shuffled_row(h: HotspotManager.HotspotType, row: int) -> Array[int]:
	var r = RandomNumberGenerator.new()
	r.seed = hash(HotspotManager.HotspotType.find_key(h) + str(row * 119028731))
	
	var res: Array[int] = []
	var l: Array[int] = [0, 1, 2, 3, 4, 5, 6]
	for i in range(SHELF_COLUMNS):
		res.append(l.pop_at(r.randi_range(0, l.size() - 1)))
	
	return res

func buy_can(row: int, column: int) -> void:
	var can = grid_container.get_child(row * SHELF_COLUMNS + column) as TextureButton
	
	if !can.has_meta("upgrade") || can.has_meta("bought"):
		return
	
	var upgrade = can.get_meta("upgrade") as HotspotUpgrade
	var price = int(ceil(upgrade.cost_scale * ROW_PRICES[row]))
	
	if !GameManager.can_afford(price, Enums.Mineral.AMAZONITE):
		return
	
	check_last_row()
	
	GameManager.add_mineral.emit(Enums.Mineral.AMAZONITE, -price)
	HotspotManager.upgrade_stat(selected_hotspot, can)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUY)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.CAN_EAT)
	
	set_bought(can)
	hover_can(can)

func set_bought(c: TextureButton) -> void:
	c.modulate = Color(0, 0, 0, 0.3)
	c.set_meta("bought", true)

func hover_can(can: TextureButton) -> void:
	can.material.set_shader_parameter("outline_color", Color.WHITE)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.CAN_HOVER)
	
	if !can.has_meta("upgrade"): return
	
	var u = can.get_meta("upgrade") as HotspotUpgrade
	var hotspot = can.get_meta("hotspot")
	var colours = HotspotManager.get_colours(hotspot)
	
	description_text.text = HotspotManager.get_stat_description(u.stat, u.amount, can.get_meta("row"))
	price_text.text = AMAZONITE_PATH + str(
		int(ceil(u.cost_scale * ROW_PRICES[can.get_meta("row")])))
	
	description_text.add_theme_color_override("default_color", colours.dark)
	price_text.add_theme_color_override("default_color", colours.dark)
	description_panel.material.set_shader_parameter("replacement_colors", [colours.light])
	price_panel.material.set_shader_parameter("replacement_colors", [colours.light])
	price_panel.visible = !can.has_meta("bought")
	price_text.visible = !can.has_meta("bought")
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(description, "position:y", DESCRIPTION_HOVER, 0.3)

func off_hover_can(can: TextureButton) -> void:
	can.material.set_shader_parameter("outline_color", OUTLINE_COLOUR)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_property(description, "position:y", DESCRIPTION_HIDE, 0.3)

func pop_shelf() -> void:
	var t = create_tween()
	t.tween_property(shelves, "scale", Vector2.ONE * 1.1, 0.1)
	t.tween_property(shelves, "scale", Vector2.ONE * 0.9, 0.08)
	t.tween_property(shelves, "scale", Vector2.ONE, 0.025)
