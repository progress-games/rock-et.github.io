extends TextureButton

const FLOATIE_ARMS_FOUND = preload("uid://bmji8s38dyqx7")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.arms_found.connect(func (): texture_normal = FLOATIE_ARMS_FOUND)
