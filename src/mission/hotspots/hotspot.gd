extends Area2D
class_name Hotspot

const MOVEMENT_RANGE := 0.1
const SPEED := 30.

var hotspot_type: HotspotManager.HotspotType

var sin_constant: int
var cos_constant: int
var direction: Vector2

var dur: Timer

@onready var pulse: ColorRect = $ColorRect/Pulse

func _ready() -> void:
	material = material.duplicate()
	
	area_entered.connect(apply_hotspot)
	area_exited.connect(remove_hotspot)
	sin_constant = randi_range(1, 10) * 2
	cos_constant = randi_range(1, 10) * 2 + 1
	
	pulse.color = lerp(HotspotManager.get_colours(hotspot_type).light, Color.TRANSPARENT, 0.5)
	
	dur = Timer.new()
	dur.timeout.connect(queue_free)
	add_child(dur)
	dur.start(HotspotManager.get_stat(hotspot_type, HotspotManager.StatType.DURATION))

func set_hotspot(h: HotspotManager.HotspotType) -> void:
	var c = HotspotManager.get_colours(h)
	material.set_shader_parameter("dash_color", c.dark)
	material.set_shader_parameter("fill_color", lerp(c.light, Color.TRANSPARENT, 0.5))
	hotspot_type = h

func _process(delta: float) -> void:
	var x = Time.get_ticks_msec()
	direction.x += MOVEMENT_RANGE * (sin(sin_constant * x)+cos(cos_constant * x)) * 2
	direction.y += MOVEMENT_RANGE * (sin(cos_constant * x)+cos(sin_constant * x)) * 2
	
	var centre = global_position.angle_to_point(Vector2(160, 90))
	var distance = global_position.distance_to(Vector2(160, 90))
	var d = Vector2(
		cos(centre) * delta * (distance / 1),
		sin(centre) * delta * (distance / 1)
	) # move toward centre non-accumulatively
	
	direction += d / 20
	
	position += (direction + d) * delta * SPEED
	material.set_shader_parameter("rotation", x / 700.)
	material.set_shader_parameter("progress", (dur.time_left / HotspotManager.get_stat(hotspot_type, HotspotManager.StatType.DURATION)))

func apply_hotspot(drones: Area2D) -> void:
	drones.get_parent().apply_hotspot(hotspot_type)

func remove_hotspot(drones: Area2D) -> void:
	drones.get_parent().remove_hotspot(hotspot_type)
