extends Camera2D

const PLANET_COLOURS := {
	Enums.Planet.DYRT: Color(0.137, 0.565, 0.388, 1.0),
	Enums.Planet.KRUOS: Color(0.302, 0.608, 0.902, 1.0),
	Enums.Planet.VULCAN: Color(0.682, 0.137, 0.204, 1.0)
}

# yeah yeah yeah tell it to the next guy
@onready var opening: Node2D = $"../Background/Opening"

@onready var day_count := $Calendar/DayCount

var tweened_home := false
var collect_mineral := preload("res://common/ui/collect_mineral/collect_mineral.tscn")
const SPEED := 1.5
@onready var game_complete: GameComplete = $GameComplete
@onready var endless_bg: Sprite2D = $EndlessBg

@onready var planet_name: RichTextLabel = $PlanetName

var collected: Array[int]
var shake_tween: Tween
var erupted := false

func _ready() -> void:
	GameManager.state_changed.connect(update_facing)
	GameManager.collect_mineral.connect(_collect_mineral)
	GameManager.day_changed.connect(func (_d): day_count.text = str(GameManager.day))
	GameManager.clicked.connect(clicked)
	opening.tree_exited.connect(
		func ():
			GameManager.planet_changed.connect(func (_p): 
				if !SaveManager.loading_save and GameManager.demo_mode:
					$Calendar.visible = false
					game_complete.show())
	)
	update_facing(GameManager.state)
	
	GameManager.planet_changed.connect(
		func (p):
			if is_instance_valid(opening): return
			show_planet_name(p)
	)
	
	opening.finished.connect(
		func ():
			show_planet_name(GameManager.planet)
	)
	
	GameManager.erupted.connect(rumble.bind(7., 10.))

func clicked(_s: float) -> void:
	pass

func show_planet_name(p: Enums.Planet) -> void:
	planet_name.text = "[wave freq=6 amp=40]" + Enums.Planet.find_key(p)
	planet_name.material.set_shader_parameter("colour", PLANET_COLOURS[p])
	set_planet_name(1.)
	
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	t.tween_interval(3.)
	t.tween_method(set_planet_name, 1., 0., 1.)
	t.finished.connect(func (): 
		planet_name.text = ""
		unlock_planet())

func unlock_planet() -> void:
	match GameManager.planet:
		Enums.Planet.DYRT: AchievementManager.unlock(AchievementManager.A.START)
		Enums.Planet.KRUOS: AchievementManager.unlock(AchievementManager.A.KRUOS)
		Enums.Planet.VULCAN: AchievementManager.unlock(AchievementManager.A.VULCAN)

func set_planet_name(a: float) -> void:
	planet_name.material.set_shader_parameter("opaque", a)

func update_facing(new_facing: Enums.State) -> void:
	if game_complete.visible: return
	if new_facing == Enums.State.MISSION:
		collected.clear()
	
	if new_facing == Enums.State.HOME && !tweened_home:
		tweened_home = true
		
		var t = create_tween()
		t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
		t.tween_property(self, "position:y", 90, 3)
		
		var t2 = Timer.new()
		t2.wait_time = 2
		t2.timeout.connect(func (): 
			GameManager.state_changed.connect(func (s):
				$Calendar.visible = s == Enums.State.HOME
			)
			t2.queue_free()
		)
		add_child(t2)
		t2.start()
	
	day_count.text = str(GameManager.day)

func shake(strength: float = 1.) -> void:
	var d = Vector2(randf(), randf()) * strength * [-1, 1].pick_random()
	
	if shake_tween: shake_tween.kill()
	
	shake_tween = create_tween()
	shake_tween.tween_property(self, "position", position + d, 0.05)
	shake_tween.tween_property(self, "position", position - d / 2, 0.1)
	shake_tween.tween_property(self, "position", position + d / 4, 0.15)
	shake_tween.tween_property(self, "position", position, 0.2)

func rumble(dur: float = 1., strength: float = 1.) -> void:
	if erupted: strength /= 3
	erupted = true
	
	position = Vector2(160, 90)
	
	var t = create_tween()
	t.tween_method(shake, 0., strength, dur * 0.75)
	t.tween_method(shake, strength, 0., dur * 0.25)
	t.stop()
	
	var step_size = 0.1
	var r = Timer.new()
	r.timeout.connect(
		func ():
			t.custom_step(step_size)
	)
	add_child(r)
	r.start(step_size)
	
	var x = Timer.new()
	x.timeout.connect(
		func ():
			r.queue_free()
			x.queue_free()
			var s = create_tween()
			s.tween_property(self, "position", Vector2(160, 90), 0.5)
	)
	add_child(x)
	x.start(dur)

func _process(_d: float) -> void:
	endless_bg.visible = GameManager.endless
	if !tweened_home:
		global_position = opening.global_position + Vector2(160, 90)
		
	
	"""
	if $"../Background".position.y >= -180 and !GameManager.endless:
		GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
		$GameComplete.visible = true
		$GameComplete/Days.text = $GameComplete/Days.text.replace("DAYS", str(GameManager.day))
		get_tree().paused = true
	"""

func _collect_mineral(_mineral: Mineral) -> void:
	if _mineral.get_instance_id() in collected:
		return
	
	if collected.size() > 10: collected.clear()
	
	var new_mineral = collect_mineral.instantiate()
	new_mineral.position = _mineral.global_position - position
	new_mineral.texture = _mineral.mineral_tex
	new_mineral.target = $Inventory.position
	new_mineral.rotation = _mineral.rotation
	new_mineral.value = _mineral.value
	new_mineral.mineral = _mineral.mineral
	collected.append(_mineral.get_instance_id())
	
	add_child(new_mineral)
	GameManager.show_mineral.emit(_mineral.mineral)
