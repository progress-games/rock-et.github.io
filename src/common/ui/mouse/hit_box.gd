extends Area2D
class_name HitBox

@onready var collision_shape: CollisionShape2D = $CollisionShape
@onready var hit_bar: ReferenceRect = $HitBar
@onready var combo_amount: Label = $Combo/HBoxContainer/ComboAmount
@onready var combo_rect: ReferenceRect = $Combo
@onready var combo_bar: TextureRect = $Combo/HBoxContainer/ComboBarContainer/ComboBar
@onready var hit_area: ColorRect = $HitArea
@onready var powerups: ReferenceRect = $Powerups
@onready var kruos_hitbar: ReferenceRect = $KruosHitbar

# corners
@onready var corners: Node2D = $Corners
@onready var top_left: Sprite2D = $Corners/TopLeft
@onready var bottom_left: Sprite2D = $Corners/BottomLeft
@onready var bottom_right: Sprite2D = $Corners/BottomRight
@onready var top_right: Sprite2D = $Corners/TopRight

@onready var hit_data := HitData.new()
@onready var autoclick: TextureRect = $HitArea/Autoclick

@onready var time_left: ColorRect = $KruosHitbar/HBoxContainer/ColorRect/TimeLeft

const MISSION_PROGRESS_FLIPPED := preload("uid://b4ad3pys5nyjy")
const DASHES := preload("uid://c8a6gqo5c6piu")
const BLACKHOLE_BORDER := Color(0.18, 0.133, 0.184, 1.0)
const BLACKHOLE_INT := Color("2e222f84")
const BLACKHOLE_INTERVAL := 3.0

const EXPLOSION_BORDER := Color(0.682, 0.137, 0.204, 1.0)
const EXPLOSION_INT := Color(0.984, 0.42, 0.114, 0.51)
const EXPLOSION_DUR := 1
const EXPLOSION_FLASH := 0.3
const EXPLOSION_FLASH_FREQ := 3

const LIGHTENED_COLOUR := Color("#7f708a")

const TIMER_HEIGHT = 19

const CLICK_TIMER_COLOURS := [
	Color(0.137, 0.565, 0.388, 1.0),
	Color(0.976, 0.761, 0.169, 1.0),
	Color(0.682, 0.137, 0.204, 1.0)
]


# treats each rect as bigger by X on all sides
const RECT_PADDING := 5
const COMBO_GAP := 1.2

# base
var base: Vector2

# hitbox multipliers
var mission_scale: Vector2

# multipliers x base size
var box_size: Vector2
var scale_tween: Tween
var using_hitbar: bool
var using_combo: bool
var combo := {
	"timer": Timer.new(),
	"amount": 0,
	"max": 0
}
var can_click: bool

## was calling new_mission multiple times for some reason
var in_mission: bool = false

## autoclicking will use this
var autoclick_timer: Timer

## player's holding interval
var holding_interval: float = 1.

## autoclick speed
var autoclick_speed: float = -1.

## all non-player effects use this
var duration_timer: Timer

## rotation effect used in blackhole and explosion
var shader_rotation: float

## if the hitbox is being used, eg corners and that.
var using_box: bool = true

## if using autoclick stat
var using_autoclick: bool = false

## only updates size when this flag is true
var update_size: bool = false

## used because explosion was pissing me the fuck off
var has_triggered: int = 10

## mineral collection update freq (every N frames)
const COLLECT_FREQ := 1
var collect_curr := 0

## if we should lghten the borders of the clickbox/blackhole
var lighten_borders := false

## each mission we have 999 clicks left. for kruos, when we run out
## we give ourselves one more for some reason idk
var clicks_left := 0

## on kruos, there's a click timer between each click
var click_timer := 0.
var using_click_timer: bool = false

## overrides the size and damage (only used for explosions)
var damage_override: float = -1
var size_override: float = -1

@export var ui: Dictionary[ReferenceRect, MouseUI]
@export var click_effect: ClickEffectManager.ClickType
@export var player_controlled: bool = false
@export var can_pop_powerups: bool
@export var can_spawn_lightning: bool

signal exploded(damage: float)

func _ready() -> void:
	monitoring = true
	monitorable = true
	
	GameManager.mission_ended.connect(
		func ():
			using_autoclick = false
			clicks_left = -1
			autoclick.hide())
	
	new_mission()
	mission_ended()

func get_stat(stat_type: ClickEffectManager.StatType) -> float:
	return ClickEffectManager.stats[click_effect][stat_type]

func _set_size(s) -> void:
	if !using_box: push_error("not using a box")
	mission_scale = Vector2(s, s)
	base = mission_scale
	box_size = collision_shape.shape.extents * mission_scale

func _new_autoclick_mission() -> void:
	autoclick_timer = Timer.new()
	autoclick_timer.wait_time = 1. / get_stat(ClickEffectManager.StatType.FREQUENCY)
	autoclick_timer.timeout.connect(_clicked)
	add_child(autoclick_timer)
	autoclick_timer.start()
	
	hit_data.lightning_chance_multiplier = 0.
	
	var m = ShaderMaterial.new()
	m.shader = MISSION_PROGRESS_FLIPPED
	hit_area.material = m
	
	duration_timer = Timer.new()
	duration_timer.wait_time = get_stat(ClickEffectManager.StatType.DURATION)
	duration_timer.timeout.connect(queue_free)
	add_child(duration_timer)
	duration_timer.start()
	
	corners.material = corners.material.duplicate()
	corners.material.set_shader_parameter("width", 1)
	
	_set_size(get_stat(ClickEffectManager.StatType.SIZE))

func _new_blackhole_mission() -> void:
	using_box = false
	
	var m = ShaderMaterial.new()
	m.shader = DASHES
	m.set_shader_parameter("border_width", 0.1)
	m.set_shader_parameter("dash_count", 5)
	m.set_shader_parameter("gap_ratio", 0.48)
	m.set_shader_parameter("dash_color", BLACKHOLE_BORDER if !lighten_borders else LIGHTENED_COLOUR)
	m.set_shader_parameter("fill_color", BLACKHOLE_INT)
	hit_area.material = m
	hit_area.color = Color(0.384, 0.333, 0.396, 1.0)
	
	hit_data.lightning_chance_multiplier = 0.
	corners.visible = false
	
	duration_timer = Timer.new()
	duration_timer.wait_time = get_stat(ClickEffectManager.StatType.DURATION)
	duration_timer.timeout.connect(queue_free)
	add_child(duration_timer)
	duration_timer.start()
	
	collision_shape.shape = CircleShape2D.new()
	mission_scale = Vector2(
		StatManager.get_stat("hit_size").value * get_stat(ClickEffectManager.StatType.SIZE),
		StatManager.get_stat("hit_size").value * get_stat(ClickEffectManager.StatType.SIZE)
	)
	base = mission_scale
	collision_shape.scale = mission_scale

func update_blackhole_scale(f: float = 1.) -> void:
	collision_shape.shape = CircleShape2D.new()
	mission_scale = Vector2(
		StatManager.get_stat("hit_size").value * get_stat(ClickEffectManager.StatType.SIZE) * f,
		StatManager.get_stat("hit_size").value * get_stat(ClickEffectManager.StatType.SIZE) * f
	)
	base = mission_scale
	collision_shape.scale = mission_scale

func _new_explosion_mission() -> void:
	AchievementManager.increment(AchievementManager.A.EXPLOSIONS)
	rotation_degrees = [randi_range(-70, -20), randi_range(20, 70)].pick_random()
	
	duration_timer = Timer.new()
	duration_timer.wait_time = EXPLOSION_DUR
	duration_timer.timeout.connect(queue_free)
	add_child(duration_timer)
	duration_timer.start()
	
	corners.material = corners.material.duplicate()
	corners.material.set_shader_parameter("replacement_colors", [EXPLOSION_BORDER])
	corners.material.set_shader_parameter("width", 1 if lighten_borders else 0)
	
	hit_area.color = EXPLOSION_INT
	hit_data.damage_mult = get_stat(ClickEffectManager.StatType.DAMAGE) if damage_override == -1 else damage_override
	
	_set_size(get_stat(ClickEffectManager.StatType.SIZE) if size_override == -1 else size_override)
	_update_size()

func _new_player_mission() -> void:
	var s = StatManager.get_stat("hit_size").value
	s *= DrinksManager.get_stat(DrinkModifier.ModifyingStat.HIT_SIZE)
	s *= (GameManager.get_pizza_stat("patate") + 1)
	_set_size(s)
	
	powerups.visible = GameManager.planet == Enums.Planet.KRUOS
	
	using_hitbar = GameManager.using_hitbar
	hit_bar.visible = using_hitbar
	
	using_combo = GameManager.player.equipped_items.has("combo")
	GameManager.player.combo_amount = 0
	combo_rect.visible = using_combo
	
	var settings_autoclicker = Settings.get_setting(Settings.SettingType.USE_AUTOCLICKER)
	using_autoclick = settings_autoclicker && GameManager.planet == Enums.Planet.DYRT
	autoclick.visible = using_autoclick
	autoclick_speed = GameManager.get_pizza_stat("margherita") + (
		Settings.get_setting(Settings.SettingType.AUTOCLICKER_SPEED) if settings_autoclicker else 0)
	
	using_click_timer = false#GameManager.planet == Enums.Planet.KRUOS
	kruos_hitbar.visible = using_click_timer
	if using_click_timer: click_timer = 0.
	
	var i = DrinksManager.get_stat(DrinkModifier.ModifyingStat.INITIAL_AUTOCLICK)
	if i > 0:
		autoclick_speed = 4.
		autoclick.visible = true
		using_autoclick = true
		
		var t = Timer.new()
		t.one_shot = true
		t.wait_time = i
		t.timeout.connect(func (): 
			using_autoclick = false
			autoclick_speed = INF
			autoclick.visible = false)
		add_child(t)
		t.start()
	
	for rect in ui.keys():
		update_position(rect, ui[rect])
	
	# all combo logic is contained :thumbsup:
	if !using_combo:
		return
	
	combo.max = GameManager.player.equipped_items["combo"].get_value("max_combo")
	combo.timer = Timer.new()
	combo.timer.one_shot = true
	add_child(combo.timer)
	
	combo.timer.timeout.connect(
		func ():
			combo.amount = 0
			GameManager.player.combo_amount = 0
	)
	
	if !GameManager.asteroid_broke.is_connected(tick_combo):
		GameManager.asteroid_broke.connect(tick_combo)

func tick_combo() -> void:
	combo.timer.start(min(COMBO_GAP, combo.timer.time_left + COMBO_GAP))
	combo.amount = min(combo.max, combo.amount + 1)
	GameManager.player.combo_amount = combo.amount
	combo_amount.text = "MAX" if combo.amount == combo.max else str(combo.amount) + "x"
	AchievementManager.update(AchievementManager.A.COMBO_SIZE, combo.amount)

func mission_ended() -> void:
	in_mission = false

func new_mission() -> void:
	if in_mission: return
	
	autoclick.hide()
	clicks_left = ClickEffectManager.clicks + DrinksManager.get_stat(DrinkModifier.ModifyingStat.CLICKS) \
		if GameManager.planet == Enums.Planet.KRUOS	else 9999999
	in_mission = true
	visible = true
	can_click = true
	ui.keys().map(func (x): x.visible = false)
	
	if player_controlled:
		_new_player_mission()
		_update_size()
		return
	
	match click_effect:
		ClickEffectManager.ClickType.AUTOCLICK:
			_new_autoclick_mission()
		ClickEffectManager.ClickType.BLACKHOLE:
			_new_blackhole_mission()
		ClickEffectManager.ClickType.EXPLOSION:
			_new_explosion_mission()
	
	_update_size()

func update_position(rect: ReferenceRect, pos_details: MouseUI) -> void:
	match [pos_details.position, pos_details.align]:
		# above, left
		[MouseUI.Pos.ABOVE, MouseUI.Align.LEFT]:
			rect.set_size(Vector2(
				box_size.x * 2 + RECT_PADDING * 2,
				pos_details.size.y
			))
			rect.set_position(position - Vector2(
				box_size.x,
				box_size.y + rect.size.y + RECT_PADDING 
			))
		# above, centre
		[MouseUI.Pos.ABOVE, MouseUI.Align.CENTRE]:
			rect.set_size(Vector2(
				box_size.x * 2 + RECT_PADDING * 2,
				pos_details.size.y
			))
			rect.set_position(position - Vector2(
				rect.size.x / 2,
				box_size.y + rect.size.y + RECT_PADDING 
			))
		# right, centre
		[MouseUI.Pos.RIGHT, MouseUI.Align.CENTRE]:
			rect.set_size(Vector2(
				pos_details.size.x,
				box_size.y * 2 + RECT_PADDING * 2
			))
			rect.set_position(position + Vector2(
				box_size.x + RECT_PADDING,
				- (rect.size.y / 2)
			))
		[MouseUI.Pos.LEFT, MouseUI.Align.CENTRE]:
			rect.set_size(Vector2(
				pos_details.size.x,
				box_size.y * 2
			))
			rect.set_position(position + Vector2(
				- rect.size.x * 2 - RECT_PADDING * 2 - box_size.x * 2.,
				- (rect.size.y / 2)
			))
		# centre, centre
		[MouseUI.Pos.CENTRE, MouseUI.Align.CENTRE]:
			rect.set_size(Vector2(
				pos_details.size.x,
				box_size.y * 2 + RECT_PADDING * 2
			))
			rect.set_position(position + Vector2(
				rect.size.x + box_size.x,
				- (rect.size.y / 2)
			))
		_:
			pass

func _update_size(s: float = 1.) -> void:
	if using_box:
		var current_scale := mission_scale * s
		if player_controlled:
			if GameManager.powerup_modifiers[Powerup.PowerupType.SIZE_UP] > 0:
				current_scale *= 3
			if using_hitbar:
				current_scale *= StatManager.get_portion_power(
					StatManager.get_colour(hit_bar.progress * 100),
					"size"
				)
		
		box_size = collision_shape.shape.extents * current_scale
		collision_shape.scale = current_scale
		
		top_left.position = -box_size + Vector2(-1, -1)
		top_right.position = Vector2(box_size.x, -box_size.y) + Vector2(1, -1)
		bottom_left.position = -Vector2(box_size.x, -box_size.y) + Vector2(-1, 1)
		bottom_right.position = box_size + Vector2(1, 1)
		
		hit_area.position = -box_size
		hit_area.size = box_size * 2
		
		if player_controlled:
			AchievementManager.update(AchievementManager.A.CURSOR_SIZE, hit_area.size.x)
	else:
		var r = s * collision_shape.shape.radius * collision_shape.scale * 1.1
		
		hit_area.position = -r
		hit_area.size = r * 2

func _process(dt: float) -> void:
	if update_size or GameManager.powerup_modifiers[Powerup.PowerupType.SIZE_UP] > 0:
		_update_size()
	
	if player_controlled:
		_update_size()
		_process_player(dt)
		return
	
	match click_effect:
		ClickEffectManager.ClickType.EXPLOSION:
			if has_triggered == 0:
				AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.EXPLOSION)
				_clicked()
				has_triggered -= 1
				GameManager.clicked.emit(7.)
			else: 
				has_triggered -= 1
			if duration_timer.time_left < EXPLOSION_FLASH:
				if int(duration_timer.time_left * 100) % EXPLOSION_FLASH_FREQ == 0:
					visible = not visible
		ClickEffectManager.ClickType.AUTOCLICK:
			hit_area.material.set_shader_parameter("progress", duration_timer.time_left / duration_timer.wait_time)
		ClickEffectManager.ClickType.BLACKHOLE:
			update_blackhole()

func update_blackhole() -> void:
	hit_area.material.set_shader_parameter("progress", duration_timer.time_left / duration_timer.wait_time)
	shader_rotation += 0.03
	hit_area.material.set_shader_parameter("rotation", shader_rotation)
	
	var pull = get_stat(ClickEffectManager.StatType.PULL)
	var time = Time.get_ticks_msec() / 1000.
	var wave = ((sin(time * BLACKHOLE_INTERVAL) + 1.0) / 2.0) + pull / 15.
	
	var bodies = get_overlapping_areas().filter(func (x): return x.has_meta("asteroid") && !x.get_meta("pulled", false))
	
	for asteroid in bodies:
		var to_center = global_position - asteroid.global_position
		var distance = to_center.length()
		asteroid.set_meta("pulled", true)
		
		if distance == 0: continue
		
		var dir = to_center.normalized()
		
		var force = dir * pull * wave * 0.05
		
		asteroid.being_sucked = true
		
		if asteroid.frozen:
			asteroid.global_position = asteroid.global_position.lerp(global_position, pull * .005)
		else:
			asteroid.velocity += force

func _process_player(dt) -> void:
	lighten_borders = GameManager.lighten_hits
	
	if lighten_borders: corners.material.set_shader_parameter("width", 1)
	else: corners.material.set_shader_parameter("width", 0)
	
	for rect in ui.keys():
		var ui_box = ui[rect]
		if ui_box.update_rate > 0:
			ui_box.current_frame += 1
			if ui_box.current_frame >= ui_box.update_rate:
				ui_box.current_frame = 0
				update_position(rect, ui[rect])
	
	if in_mission && Input.is_action_just_pressed("hitbar") && GameManager.trackpad_mode && can_click:
		player_clicked()
	
	if using_combo:
		combo_rect.visible = using_combo and combo.timer.time_left > 0
		combo_bar.material.set_shader_parameter("progress", combo.timer.time_left / COMBO_GAP)
	
	if using_click_timer && !get_tree().paused:
		click_timer += dt
		if click_timer > GameManager.KRUOS_CLICK_TIMER:
			click_timer = 0.
		time_left.size.y = int((1 - click_timer / GameManager.KRUOS_CLICK_TIMER) * TIMER_HEIGHT)
		time_left.position.y = (TIMER_HEIGHT + 1) - time_left.size.y
		time_left.color = CLICK_TIMER_COLOURS[floor((click_timer / GameManager.KRUOS_CLICK_TIMER) * 3)]
	
	if GameManager.autoclick_potion > 0:
		holding_interval -= GameManager.autoclick_potion * dt
		
		if holding_interval <= 0:
			_clicked(true)
			holding_interval = 1.
	
	if in_mission and using_autoclick:
		autoclick.material.set_shader_parameter("progress", (1. - autoclick_speed))
		autoclick_speed -= dt * Settings.get_setting(Settings.SettingType.AUTOCLICKER_SPEED)
		if autoclick_speed <= 0:
			_clicked(true)
			autoclick_speed = 1.
	
	if in_mission:
		if collect_curr == 0:
			collect_curr = COLLECT_FREQ
			var areas = get_overlapping_areas()
			for area in areas:
				if area.has_meta("mineral"):
					GameManager.collect_mineral.emit(area)
					AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.MINERAL_PICKUP)
					area.queue_free()
		else:
			collect_curr -= 1
		

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if player_controlled and !GameManager.zen_mode and event is InputEventMouseButton \
	and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
		player_clicked()

func player_clicked() -> void:
	if get_tree().paused && !GameManager.pause_locked: return
	
	if GameManager.planet == Enums.Planet.KRUOS && get_tree().paused: return
	
	if clicks_left <= 0 || GameManager.planet == Enums.Planet.VULCAN: 
		return
	
	if GameManager.planet == Enums.Planet.KRUOS:
		click_timer = 0.
		GameManager.powerup_modifiers[Powerup.PowerupType.SIZE_UP] = max(
			0,
			GameManager.powerup_modifiers[Powerup.PowerupType.SIZE_UP] - 1
		)
	
	_clicked()
	
	clicks_left -= 1
	

func _clicked(autoclick: bool = false) -> void:
	scale_tween = create_tween()
	collision_shape.scale = mission_scale
	update_size = true
	
	scale_tween.tween_property(self, "mission_scale", base * 0.7, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "mission_scale", base, 0.15).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	scale_tween.finished.connect(func (): update_size = false)
	
	if GameManager.planet == Enums.Planet.DYRT:
		var settings_autoclick = Settings.get_setting(Settings.SettingType.USE_AUTOCLICKER)
		# if we're not using the autoclick setting but the speed is greater than 0
		# it must be a potion which we don't care about updating hitbar for
		# otherwise, update hitbar
		if settings_autoclick || autoclick_speed <= 0 || !using_autoclick:
			hit_bar.progress = max(0, hit_bar.progress - 0.17)
	
	GameManager.player.hit_strength = hit_bar.colour
	
	var bodies = get_overlapping_areas()
	
	var asteroids = bodies.filter(func (x): return x.has_meta("asteroid"))
	
	var current_hit_data: HitData = hit_data.get_copy()
	
	if asteroids.size() >= 3:
		current_hit_data.damage_mult *= GameManager.get_item_stat("refined_tech", "multihit_multiplier") * 1.5
		if GameManager.planet == Enums.Planet.KRUOS:
			current_hit_data.damage_mult *= ClickEffectManager.stats[ClickEffectManager.ClickType.BLACKHOLE][ClickEffectManager.StatType.MULTI_HIT]
		
		GameManager.multi_hit.emit()
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.MULTI_HIT)
	
	var p := 0
	
	for body in bodies:
		if body.has_meta("asteroid"):
			GameManager.asteroid_hit.emit(body, current_hit_data)
		if body.has_meta("powerup") and can_pop_powerups and !autoclick:
			p += 1
			GameManager.powerup_hit.emit(body)
	
	AchievementManager.update(AchievementManager.A.BROKE_MULTI_IN_1, asteroids.filter(
		func (a: Asteroid): return a.is_queued_for_deletion() || a.hits <= 0
	).size())
	
	AchievementManager.update(AchievementManager.A.POWERUP_MULTI, p)
	
	if click_effect == ClickEffectManager.ClickType.EXPLOSION:
		exploded.emit(asteroids.size() * hit_data.damage_mult * (3 if asteroids.size() >= 3 else 1))
