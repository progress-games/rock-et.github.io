extends Drone

const LINE_COLOUR := Color(0.941, 0.31, 0.471, 1.0)

var line: Line2D
var double_line: Line2D

var double_shot_timer: float = .7
var second_target: Asteroid

var laser_damage: float

func _ready() -> void:
	super._ready()
	
	line = Line2D.new()
	line.width = 3
	line.default_color = LINE_COLOUR
	line.z_index = -5
	add_child(line)
	line.global_position = Vector2.ZERO
	
	double_line = Line2D.new()
	double_line.width = 3
	double_line.default_color = LINE_COLOUR
	double_line.z_index = -5
	add_child(double_line)
	double_line.global_position = Vector2.ZERO
	
	laser_damage = drone_stats.get_stat(DroneEnums.StatType.LASER_DPS)

func shoot() -> void:
	pass

func _process(delta: float) -> void:
	super._process(delta)
	
	
	line.visible = current_ammo > 0
	if current_ammo <= 0:
		return
	
	if closest_asteroid != null:
		closest_asteroid.material.set_shader_parameter("width", 0)
	
	request_closest_asteroid.emit()
	if closest_asteroid == null:
		return
	
	double_shot_timer -= delta
	if double_shot_timer <= 0:
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.LASER_SHOT)
		try_double_shot()
	
	if is_instance_valid(second_target):
		update_double_shot(delta)
	
	request_closest_asteroid.emit()
	set_angle()
	closest_asteroid.material.set_shader_parameter("width", 3)
	closest_asteroid.material.set_shader_parameter("color", LINE_COLOUR)
	
	var rng = RandomNumberGenerator.new()
	
	closest_asteroid.hit(laser_damage * delta, rng.rand_weighted([0.9, 0.1]))
	increase_dealt(laser_damage * delta)
	current_ammo -= 1
	used_ammo.emit()
	
	line.global_position = Vector2.ZERO
	line.clear_points()
	line.add_point(global_position + shot_point.position)
	line.add_point(closest_asteroid.global_position)

func try_double_shot() -> void:
	double_line.hide()
	second_target = null
	
	if randf() > double_shot_chance:
		return
	
	get_second_target()

func get_second_target() -> void:
	set_meta("double_shot", true)
	request_closest_asteroid.emit()
	second_target = closest_asteroid
	set_meta("double_shot", false)

func update_double_shot(delta: float) -> void:
	if second_target == null:
		return
	
	if !is_instance_valid(second_target):
		get_second_target()
	
	set_angle()
	second_target.material.set_shader_parameter("width", 3)
	second_target.material.set_shader_parameter("color", LINE_COLOUR)
	
	double_line.show()
	
	var rng = RandomNumberGenerator.new()
	
	closest_asteroid.hit(laser_damage * delta, rng.rand_weighted([0.9, 0.1]))
	increase_dealt(laser_damage * delta)
	
	double_line.global_position = Vector2.ZERO
	double_line.clear_points()
	double_line.add_point(global_position + shot_point.position)
	double_line.add_point(second_target.global_position)
