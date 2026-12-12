extends TextureButton

var cracks: Array[Array]

func _ready() -> void:
	GameManager.day_changed.connect(
		func (_d):
			cracks.clear()
			material.set_shader_parameter("cracks", cracks)
	)
	
	var bitmap = BitMap.new()
	bitmap.create_from_image_alpha(texture_normal.get_image(), 0.5)
	texture_click_mask = bitmap
	pressed.connect(make_crack)

func make_crack() -> void:
	var m = get_local_mouse_position() / 240.
	
	AchievementManager.unlock(AchievementManager.A.BREAK_ICE)
	
	var existing_crack = cracks.find_custom(
		func (x):
			return m.distance_to(Vector2(x[0], x[1])) <= x[2] / 2.
	)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ICE_BREAK)
	if existing_crack != -1:
		cracks[existing_crack][2] += 0.008
		material.set_shader_parameter('cracks', cracks)
		return
	
	cracks.append(
		[
			m.x,
			m.y,
			randf_range(0.005, 0.02)
		]
	)
	
	material.set_shader_parameter('cracks', cracks)
