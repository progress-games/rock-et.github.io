extends Control

const LERP_SPEED = 2.
const MISSION_PROGRESS = preload("uid://dj6cbclt4vbgy")
const THUD = preload("uid://by71sepgw0y82")

@export var gradient: GradientTexture1D

@onready var lily: TextureButton = $Lily

"""
each rock lerps to a target offset and target rotation
"""

# [base_rotation, target_rotation, time_left]
var rock_data: Array[Array]

signal show_lily

func _ready() -> void:
	setup_rocks()
	lily.set_meta("hits", 6.)

func setup_rocks() -> void:
	var rocks = get_children()
	
	var s = ShaderMaterial.new()
	s.shader = MISSION_PROGRESS
	
	for rock in rocks:
		var bitmap = BitMap.new()
		bitmap.create_from_image_alpha(rock.texture_normal.get_image(), 0.5)
		rock.texture_click_mask = bitmap
		
		rock.material = s.duplicate()
		
		rock_data.append([
			0.,
			randf_range(-20., 20.),
			randf_range(.5, 2.)
		])
		rock.set_meta("base_position", rock.position)
		rock.set_meta("height", rock.texture_normal.get_image().get_used_rect().size.y)
		rock.pressed.connect(bounce_rock.bind(rock))

func bounce_rock(r: TextureButton) -> void:
	var t = r.get_meta("tween", false)
	if t: t.kill()
	
	var hits = r.get_meta("hits", false)
	if hits:
		hits -= 1
		r.set_meta("hits", hits)
		if hits == 0:
			r.disabled = true
			r.position = r.get_meta("base_position")
			var y = create_tween()
			y.tween_property(r, "position:y", 
				r.get_meta("base_position").y + r.get_meta("height") * 1.5,
				2.)
			y.finished.connect(
				func ():
					show_lily.emit()
					AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.FINISHED_SCAVENGE)
					r.mouse_filter = Control.MOUSE_FILTER_IGNORE)
			return

	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.SPLASH)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.GRASS)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.SIZZLE)
	
	r.position.y = r.get_meta("base_position").y + 4
	t = create_tween()
	t.tween_property(r, "position:y", r.get_meta("base_position").y - 2, 0.2)
	t.tween_property(r, "position:y", r.get_meta("base_position").y, 0.05)
	
	r.set_meta("tween", t)
	var pos = get_global_mouse_position()
	
	var new_splash = THUD.instantiate() as GPUParticles2D
	add_child(new_splash)
	new_splash.process_material = new_splash.process_material.duplicate()
	new_splash.process_material.color_initial_ramp = gradient
	new_splash.global_position = pos
	new_splash.emitting = true
	new_splash.finished.connect(new_splash.queue_free)

func new_target(i: int) -> void:
	rock_data[i] = [
		get_child(i).rotation_degrees,
		randf_range(15., 45.) * sign(get_child(i).rotation_degrees) * -1,
		randf_range(3., 5.)
	]

func _process(delta: float) -> void:
	for i in range(rock_data.size()):
		var rock = get_child(i)
		rock.rotation_degrees += 1 * sign(rock_data[i][1]) * delta * LERP_SPEED
		rock_data[i][2] -= delta
		if rock_data[i][2] <= 0:
			new_target(i)
		rock.material.set_shader_parameter(
			"progress", 
			1.5 * (rock.position.y - rock.get_meta("base_position").y) / rock.get_meta("height")
		)
