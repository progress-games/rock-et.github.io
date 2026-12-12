extends TextureButton

@onready var steam: TextureButton = $"../Steam"
@onready var discord: TextureButton = $"../Discord"

func _ready() -> void:
	mouse_entered.connect(hover.bind(self))
	mouse_exited.connect(off_hover.bind(self))
	pressed.connect(OS.shell_open.bind(GameManager.FEEDBACK_LINK))
	
	discord.mouse_entered.connect(hover.bind(discord))
	discord.mouse_exited.connect(off_hover.bind(discord))
	discord.pressed.connect(OS.shell_open.bind("https://discord.com/invite/qA3YzTj3zy"))
	
	steam.mouse_entered.connect(hover.bind(steam))
	steam.mouse_exited.connect(off_hover.bind(steam))
	steam.pressed.connect(OS.shell_open.bind("https://store.steampowered.com/app/4214860/rocket/#game_area_purchase"))

func on_pressed() -> void:
	material.set_shader_parameter("color", Color.WHITE)
	OS.shell_open(GameManager.FEEDBACK_LINK)

func hover(c: Control) -> void:
	c.material.set_shader_parameter('width', 1)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)

func off_hover(c: Control) -> void:
	c.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
