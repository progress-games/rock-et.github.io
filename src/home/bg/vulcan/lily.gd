extends TextureButton

const BASE_POS := Vector2(6, -51)
const START_POS := Vector2(6, -26)

var height: int

var pending_hide := false

@onready var rocks: Control = $"../.."

func _ready() -> void:
	position = START_POS
	
	height = texture_normal.get_height()
	rocks.show_lily.connect(reveal)
	
	GameManager.state_changed.connect(
		func (s: Enums.State):
			if s == Enums.State.HOME && pending_hide:
				sink()
	)

func reveal() -> void:
	var t = create_tween()
	t.tween_property(self, "position", BASE_POS, 1.)
	if !GameManager.new_game_plus: pending_hide = true

func sink() -> void:
	disabled = true
	var t = create_tween()
	t.tween_property(self, "position", START_POS, 1.)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_d: float) -> void:
	var p = (position.y - BASE_POS.y) / height
	material.set_shader_parameter("progress", p)
	modulate = Color(1., 1., 1., 1. - p)
	
	visible = p < 1.
