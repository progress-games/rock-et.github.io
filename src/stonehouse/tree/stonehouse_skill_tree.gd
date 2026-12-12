extends Control

const UNLOCKED_COLOUR := Color(0.118, 0.737, 0.451, 1.0)
const LOCKED_COLOUR := Color(1.0, 1.0, 1.0, 0.3)

const DOTTED_LINE = preload("uid://dy8s3ox168yks")

@onready var tree: Control = $Tree
@onready var lines: Node2D = $Lines
@onready var root: StonehouseNode = $Tree/Root
@onready var camera_2d: Camera2D = $Camera2D

@onready var last_burn: StonehouseNode = $Tree/Burn5
@onready var last_reflect: StonehouseNode = $Tree/Reflect9

@onready var dependent_gradient: Gradient = $Locked.gradient
@onready var dependent_texture: Texture2D = $Locked.texture

@onready var explosion: StonehouseNode = $Tree/Explosion
@onready var lightning: StonehouseNode = $Tree/Lightning

# all lines that require this node to be unlocked to be deleted
var temporary_lines: Dictionary[StonehouseNode, Array]

signal node_selected(node: StonehouseNode)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	setup_nodes()
	root.visible = true
	
	set_depth.call_deferred()
	
	explosion.node_unlocked.connect(disable_node.bind(lightning), CONNECT_ONE_SHOT)
	lightning.node_unlocked.connect(disable_node.bind(explosion), CONNECT_ONE_SHOT)
	
	last_burn.node_unlocked.connect(AchievementManager.unlock.bind(AchievementManager.A.SATOSHI_MAX))
	last_reflect.node_unlocked.connect(AchievementManager.unlock.bind(AchievementManager.A.SATOSHI_MAX))
	
	
	SaveManager.loaded_save.connect(load_nodes)

func disable_node(n: StonehouseNode) -> void:
	n.disable()

func setup_nodes() -> void:
	var nodes = tree.get_children()
	
	for node in nodes:
		node.pressed.connect(node_selected.emit.bind(node))
		node.node_unlocked.connect(draw_dependencies.bind(node))
		node.visible = false

func set_depth() -> void:
	var depth = 0
	root.depth = depth
	var next_nodes = get_next_nodes([root])
	var a = 1
	
	while next_nodes.size() != 0:
		for node in next_nodes: 
			node.depth = depth
			node.id = a
			a += 1
		
		depth += 1
		next_nodes = get_next_nodes(next_nodes)

func load_nodes() -> void:
	var m = []
	for node in tree.get_children():
		if node.id in SaveManager.save.spire_nodes:
			node.unlock()
			m.append(node)
	
	var t = Timer.new()
	t.timeout.connect(m.map.bind(func (x): x.modulate = Color.WHITE))
	t.one_shot = true
	add_child(t)
	t.start(2)
	
	node_selected.emit(root)

func get_next_nodes(a: Array[StonehouseNode]) -> Array[StonehouseNode]:
	return a.reduce(func (acc, x): return acc + x.next_nodes, [] as Array[StonehouseNode])

func draw_straight_line(from: Vector2, to: Vector2) -> Tween:
	var line = Line2D.new()
	line.width = 2
	
	lines.add_child(line)
	
	var t = create_tween()
	t.tween_method(func (p): line.points = [from, p], from, Vector2(to.x, from.y), 0.8)
	
	return t

func tween_line_to_point(from: Vector2, to: Vector2) -> Tween:
	if abs(from.y - to.y) < 5:
		return draw_straight_line(from, to)
	
	var line = Line2D.new()
	line.width = 2
	var direction = sign(from.y - to.y)
	
	lines.add_child(line)
	
	var t = create_tween()
	t.tween_method(func (p): 
		var curve = Curve2D.new()
		curve.add_point(from, Vector2.ZERO, Vector2(0, 5) * direction)
		curve.add_point(p, Vector2(0, -5) * direction, Vector2.ZERO)
		line.points = curve.get_baked_points(), 
		from, to, 0.8)
	
	return t

func draw_dependencies(upgraded_node: StonehouseNode) -> void:
	upgraded_node.modulate = Color.WHITE
	temporary_lines.get(upgraded_node, []).map(func (x): x.queue_free())
	temporary_lines.set(upgraded_node, [])
	
	for node in upgraded_node.next_nodes:
		var t = tween_line_to_point(
			upgraded_node.position + node.size / 2, 
			node.position + Vector2(1, 6))
		
		t.finished.connect(func (): 
			node.show()
			node.modulate = Color.WHITE
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.POP)
			var a = create_tween()
			a.tween_property(node, "modulate:a", 0.3, 0.4)
			a.finished.connect(func (): if node.unlocked: node.modulate = Color.WHITE)
			
			create_dependent_lines(node))
		
		camera_2d.max_x = max(camera_2d.max_x, node.position.x)
		camera_2d.max_y = max(camera_2d.max_y, node.position.y)
		camera_2d.min_y = min(camera_2d.min_y, node.position.y)

func create_dependent_lines(node: StonehouseNode) -> void:
	for dependency in node.dependencies:
		if !dependency.unlocked:
			if !temporary_lines.has(dependency):
				temporary_lines.set(dependency, [])
			
			var line = Line2D.new()
			line.width = 2
			line.texture = dependent_texture
			line.gradient = dependent_gradient
			line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
			line.points = [dependency.position + Vector2(1, 6), node.position + Vector2(1, 6)]
			temporary_lines[dependency].append(line)
			lines.add_child(line)

func draw_all_lines() -> void:
	var nodes = tree.get_children()
	
	for node in nodes:
		camera_2d.max_x = max(camera_2d.max_x, node.position.x)
		camera_2d.max_y = max(camera_2d.max_y, node.position.y)
		camera_2d.min_y = min(camera_2d.min_y, node.position.y)
		node.visible = true
		for dependency in node.dependencies:
			var line = Line2D.new()
			line.width = 1
			line.points = [node.position + node.size / 2, dependency.position + node.size / 2]
			lines.add_child(line)
		
		#for dependency in node.next_nodes:
			#var line = Line2D.new()
			#line.width = 1
			#line.points = [node.position + node.size / 2, dependency.position + node.size / 2]
			#lines.add_child(line)
	
