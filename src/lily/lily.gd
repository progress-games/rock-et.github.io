extends Control

const LOCKED_DRINK = preload("uid://dgkegkxjr7r3g")
const WHITE_OUTLINE = preload("uid://dstl4edni51y1")

const PRICES := {
	DroneManager.Rarity.COMMON: 50.,
	DroneManager.Rarity.UNCOMMON: 200.,
	DroneManager.Rarity.RARE: 500.,
	DroneManager.Rarity.EPIC: 1000.,
	DroneManager.Rarity.LEGENDARY: 3000.
}

@export var adjacency_bonuses: Dictionary[DroneEnums.DroneType, AdjacencyBonus]

@onready var drones: GridContainer = $MarginContainer/MarginContainer2/GridContainer

@onready var details: VBoxContainer = $VBoxContainer
@onready var drone_panel: MarginContainer = $MarginContainer

@onready var drone_name: Label = $VBoxContainer/Name/MarginContainer2/Label
@onready var description: Label = $VBoxContainer/Description/MarginContainer2/Label
@onready var price: Label = $VBoxContainer/HBoxContainer/Price/MarginContainer3/HBoxContainer/Label
@onready var price_hbox: HBoxContainer = $VBoxContainer/HBoxContainer

@onready var unlock: TextureButton = $VBoxContainer/HBoxContainer/Unlock

@onready var speech_bubble_locked: SpeechBubble = $SpeechBubbleLocked
@onready var speech_bubble_unlocked: SpeechBubble = $SpeechBubbleUnlocked

var selected: TextureButton

func _ready() -> void:
	setup_drones()
	update_discovered()
	select(drones.get_child(0))
	
	DroneManager.drone_discovered.connect(update_discovered)
	
	unlock.mouse_entered.connect(hover.bind(unlock))
	unlock.mouse_exited.connect(off_hover.bind(unlock))
	unlock.pressed.connect(unlock_bonus)
	
	drone_panel.hide()
	details.hide()
	
	if GameManager.new_game_plus:
		speech_bubble_unlocked.show()
		speech_bubble_unlocked.tree_exited.connect(
			func ():
				drone_panel.show()
				details.show()
		)
	else:
		speech_bubble_locked.show()
		speech_bubble_locked.tree_exited.connect(
			func ():
				GameManager.state_changed.emit(Enums.State.HOME)
		)

func unlock_bonus() -> void:
	# who fucking cares man
	var d = selected.get_meta("drone")
	var p = PRICES.get(DroneManager.get_drone_rarity(d))
	
	if !GameManager.can_afford(p, Enums.Mineral.CHROMIUM):
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ERROR)
		return
	
	GameManager.add_mineral.emit(Enums.Mineral.CHROMIUM, -p)
	DroneManager.add_adjacency_bonus(d, adjacency_bonuses[d])
	select(selected)

func setup_drones() -> void:
	var s = ShaderMaterial.new()
	s.shader = WHITE_OUTLINE
	
	for i in range(drones.get_child_count()):
		var d = drones.get_child(i)
		
		d.set_meta('drone', i)
		d.material = s.duplicate()
		d.material.set_shader_parameter("width", 0)
		
		d.disabled = true
		d.texture_normal = LOCKED_DRINK
		
		d.mouse_entered.connect(hover.bind(d))
		d.mouse_exited.connect(off_hover.bind(d))
		d.pressed.connect(select.bind(d))
	
	var nodes := drones.get_children()

	nodes.sort_custom(
		func(a, b): return DroneManager.get_drone_rarity(a.get_meta("drone")) < \
		DroneManager.get_drone_rarity(b.get_meta("drone"))
	)
	
	drones.get_children().map(func (x): drones.remove_child(x))
	nodes.map(drones.add_child)

func update_discovered() -> void:
	drones.get_children().map(
		func (x):
			var d = x.get_meta('drone')
			if DroneManager.discovered_drones.has(d):
				x.texture_normal = DroneManager.get_drone_sprite(d)
				x.disabled = false
				x.tooltip_text = DroneEnums.DroneType.find_key(d).to_lower()
	)

func hover(d: TextureButton) -> void:
	d.material.set_shader_parameter("width", 1)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)

func off_hover(d: TextureButton) -> void:
	d.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func select(d: TextureButton) -> void:
	selected = d
	
	details.show()
	var drone_type = d.get_meta("drone")
	var bonus = adjacency_bonuses[drone_type]
	
	drone_name.text = d.tooltip_text
	description.text = bonus.get_description()
	if DroneManager.adjacency_bonuses.has(drone_type):
		price_hbox.hide()
		return
	
	price_hbox.show()
	price.text = str(int(PRICES.get(DroneManager.get_drone_rarity(drone_type))))
