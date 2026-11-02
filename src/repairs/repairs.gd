extends Control

const TOTAL_SHIPS := 10
const SHIP_DIM := 64

const LEVEL_DESCRIPTIONS := [
	"repair right leg and readjust orientation",
	"straighten tip for re-entry",
	"re-seal wire-box, preventing short circuits",
	"extinguish left-side fire",
	"remove asteroid debris",
	"repair left leg for aligned flight path",
	"extinguish right-side fire",
	"replace smashed viewing window",
	"iron out scratches for smooth flight",
	"ship is ready to re-enter orbit!"
]

@onready var current_ship: TextureRect = $HBoxContainer/TextureRect/TextureRect
@onready var next_ship: TextureRect = $HBoxContainer/TextureRect3/TextureRect2

@onready var price: RichTextLabel = $HBoxContainer2/MarginContainer/MarginContainer2/RichTextLabel
@onready var description: Label = $HBoxContainer2/MarginContainer2/MarginContainer/Label

@onready var repair_button: TextureButton = $Repair
@onready var repair_overlay: Control = $RepairOverlay

@onready var hammer: TextureRect = $HBoxContainer/TextureRect2
@onready var blueprint: TextureRect = $HBoxContainer/TextureRect3

func _ready() -> void:
	set_ship_sprite()
	
	visibility_changed.connect(
		func ():
			repair_button.disabled = !StatManager.can_upgrade_stat("ship_health"))
	
	repair_button.mouse_entered.connect(on_hover.bind(repair_button))
	repair_button.mouse_exited.connect(off_hover.bind(repair_button))
	repair_button.pressed.connect(repair_ship)
	
	StatManager.get_stat("ship_health").upgraded.connect(set_ship_sprite)
	SaveManager.loaded_save.connect(set_ship_sprite)

func on_hover(b: Control) -> void:
	b.material.set_shader_parameter("width", 1)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)

func off_hover(b: Control) -> void:
	b.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func repair_ship() -> void:
	if !StatManager.can_upgrade_stat("ship_health"):
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ERROR)
		return
	
	repair_overlay.start()
	GameManager.add_mineral.emit(Enums.Mineral.BERYL, -StatManager.get_stat("ship_health").cost)
	StatManager.upgrade_stat("ship_health")
	set_ship_sprite()

func set_ship_sprite() -> void:
	var ship_level := StatManager.get_stat("ship_health").level
	
	current_ship.texture.region = Rect2(
		(TOTAL_SHIPS - ship_level) * SHIP_DIM, 0,
		SHIP_DIM, SHIP_DIM
	)
	next_ship.texture.region = Rect2(
		(TOTAL_SHIPS - ship_level - 1) * SHIP_DIM, 0,
		SHIP_DIM, SHIP_DIM
	)
	
	hammer.visible = !StatManager.get_stat("ship_health").is_max()
	blueprint.visible = !StatManager.get_stat("ship_health").is_max()
	
	repair_button.disabled = !StatManager.can_upgrade_stat("ship_health")
	description.text = LEVEL_DESCRIPTIONS[ship_level - 1]
	price.text = " " + StatManager.get_stat("ship_health").display_cost + " [img]res://common/minerals/beryl.png[/img]"
