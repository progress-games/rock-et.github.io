extends GPUParticles2D

@onready var label: Label = $SubViewport/Label

var damage: float

func _ready() -> void:
	label.text = str(snappedf(damage, 0.1)).trim_suffix(".0")
