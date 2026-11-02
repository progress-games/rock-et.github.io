extends HBoxContainer

@onready var label: RichTextLabel = $MarginContainer/MarginContainer/RichTextLabel

func update_key(b: BounceEffectManager.BounceEffect) -> void:
	if b == BounceEffectManager.BounceEffect.UNLOCK: return
	show()
	label.material.set_shader_parameter("replacement_colors", [BounceEffectManager.get_colour(b)])
	
	label.text = ""
	for s in BounceEffectManager.stats[b].keys():
		label.text += BounceEffectManager.get_stat_sprite_str(b, s) + "   "
	
	label.text = label.text.rstrip(" ") + " "
