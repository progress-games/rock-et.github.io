extends Node2D

var sprites := {
	"default": preload("res://common/ui/mouse/default.png"),
	"disabled": preload("res://common/ui/mouse/disabled.png"),
	"hover": preload("res://common/ui/mouse/hover.png"),
	"drag": preload("res://common/ui/mouse/drag.png"),
	"hover_drag": preload("res://common/ui/mouse/hover_drag.png"),
	"shovel": preload("res://common/ui/mouse/shovel.png"),
	"pickaxe": preload("res://common/ui/mouse/pickaxe.png"),
	"hammer": preload("res://common/ui/mouse/hammer.png"),
	"axe": preload("res://common/ui/mouse/axe.png")
}

@onready var hit_box: HitBox = $HitBox
@onready var color_rect: ColorRect = $ColorRect
@onready var sprite: Sprite2D = $Sprite

@export var offsets: Dictionary[Enums.MouseState, Vector2]

var state := Enums.MouseState.DEFAULT
var prev_state := Enums.MouseState.DEFAULT

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	GameManager.set_mouse_state.connect(set_state)
	set_state(state)

func _process(_dt: float) -> void:
	global_position = get_global_mouse_position()

func set_state(new_state: Enums.MouseState) -> void:
	if GameManager.state == Enums.State.MISSION and new_state != Enums.MouseState.MISSION && !get_tree().paused:
		return
	
	prev_state = state
	state = new_state
	sprite.visible = true
	color_rect.visible = false
	hit_box.visible = false
	
	sprite.offset = offsets.get(state, Vector2.ZERO)
	
	if prev_state == Enums.MouseState.MISSION:
		hit_box.mission_ended()
	
	match state:
		Enums.MouseState.DEFAULT:
			sprite.texture = sprites.default
		Enums.MouseState.HOVER:
			sprite.texture = sprites.hover
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
		Enums.MouseState.DISABLED:
			sprite.texture = sprites.disabled
		Enums.MouseState.MISSION:
			sprite.visible = false
			if GameManager.planet != Enums.Planet.VULCAN:
				hit_box.visible = true
				hit_box.new_mission()
		Enums.MouseState.HOVER_DRAG:
			sprite.texture = sprites.hover_drag
		Enums.MouseState.DRAG:
			sprite.texture = sprites.drag
		Enums.MouseState.SHOVEL:
			sprite.texture = sprites.shovel
		Enums.MouseState.PICKAXE:
			sprite.texture = sprites.pickaxe
		Enums.MouseState.HAMMER:
			sprite.texture = sprites.hammer
		Enums.MouseState.AXE:
			sprite.texture = sprites.axe
