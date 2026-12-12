extends Control

const MISSION_PROGRESS_FLIPPED = preload("uid://b4ad3pys5nyjy")
const TREE_HITS := 3.
const REGROWING_DAYS := 3
const THUD = preload("uid://by71sepgw0y82")

const SAPLINGS := [
	preload("uid://cwo054w03e3y6"),
	preload("uid://bf3rfmfqi611i"),
	preload("uid://bcm5x5vcolxvl")
	
]

@export var c: GradientTexture1D

func _ready() -> void:
	setup_trees()
	GameManager.day_changed.connect(update_day)

func update_day(_d: int) -> void:
	var trees = get_children()
	
	trees.map(
		func (t):
			t.set_meta("regrowing_days", t.get_meta("regrowing_days") - 1)
			if t.get_meta("regrowing_days") < 0:
				t.set_meta("hits", TREE_HITS)
				t.material.set_shader_parameter("progress", 1.)
				t.get_child(0).hide()
			else:
				t.get_child(0).show()
	)

func setup_trees() -> void:
	var trees = get_children()
	
	var shader = ShaderMaterial.new()
	shader.shader = MISSION_PROGRESS_FLIPPED
	
	for tree in trees:
		var bitmap = BitMap.new()
		bitmap.create_from_image_alpha(tree.texture_normal.get_image(), 0.5)
		
		tree.texture_click_mask = bitmap
		tree.material = shader.duplicate()
		
		tree.set_meta("regrowing_days", -1)
		tree.set_meta("hits", TREE_HITS)
		
		tree.set_pivot_offset_ratio(Vector2(.5, .5))
		
		tree.material.set_shader_parameter("progress", 1.)
		
		tree.mouse_entered.connect(hover_tree.bind(tree))
		tree.mouse_exited.connect(off_hover_tree)
		tree.pressed.connect(hit_tree.bind(tree))

func hover_tree(b: TextureButton) -> void:
	if b.get_meta("regrowing_days") > 0:
		return
	GameManager.set_mouse_state.emit(Enums.MouseState.AXE)

func off_hover_tree() -> void:
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func hit_tree(b: TextureButton) -> void:
	if get_children().all(func (x): return x.get_meta("regrowing_days", 0) > 0):
		AchievementManager.unlock(AchievementManager.A.TREES)
	
	if b.get_meta("regrowing_days") > 0:
		return
	
	var hits = b.get_meta('hits')
	hits -= 1
	b.material.set_shader_parameter("progress", hits / TREE_HITS)
	b.set_meta("hits", hits)
	
	var new_splash = THUD.instantiate() as GPUParticles2D
	add_child(new_splash)
	new_splash.process_material = new_splash.process_material.duplicate()
	new_splash.process_material.color_initial_ramp = c
	new_splash.global_position = get_global_mouse_position()
	new_splash.emitting = true
	new_splash.finished.connect(new_splash.queue_free)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.WOOD_CHOP)
	
	b.scale = Vector2.ONE * 0.8
	var s = create_tween()
	s.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	s.tween_property(b, "scale", Vector2.ONE, 0.1)
	
	if hits <= 0:
		b.set_meta("regrowing_days", REGROWING_DAYS)
	
	if get_children().all(func (x): return x.get_meta("regrowing_days", 0) > 0):
		AchievementManager.unlock(AchievementManager.A.TREES)
	
