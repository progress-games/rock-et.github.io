extends TextureButton

@onready var bottom_fire: AnimatedSprite2D = $BottomFire
@onready var top_fire: AnimatedSprite2D = $TopFire

func _ready() -> void:
	StatManager.get_stat("ship_health").upgraded.connect(update_sprite)
	SaveManager.loaded_save.connect(update_sprite)

func update_sprite() -> void:
	texture_normal = load("res://repairs/ships/" + \
		str(StatManager.get_stat("ship_health").level - 1) + ".png")
	bottom_fire.visible = StatManager.get_stat("ship_health").level < 5
	top_fire.visible = StatManager.get_stat("ship_health").level < 8
