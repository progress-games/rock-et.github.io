extends Control
class_name GameComplete

var clicked = {
	"feedback": false,
	"steam": false
}
@onready var quit: TextureButton = $Quit

@onready var completed_days: Label = $Calendar/Day
@onready var endless: TextureButton = $Endless

@onready var wishlist: TextureButton = $Wishlist
@onready var feedback: TextureButton = $Feedback

@onready var wishlist_pipe: Sprite2D = $WishlistPipe

const YES_WISHLIST = preload("uid://kahylbfhbpr0")
const YES_FEEDBACK = preload("uid://bcdeoxggytvtc")

func _ready() -> void:
	quit.mouse_entered.connect(func (): 
		GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
		quit.material.set_shader_parameter("width", 1))
	
	quit.mouse_exited.connect(func (): 
		GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
		quit.material.set_shader_parameter("width", 0))
	
	quit.pressed.connect(GameManager.exit_game.emit)
	
	visibility_changed.connect(reveal)
	
	wishlist.mouse_entered.connect(func (): hover(wishlist))
	wishlist.mouse_exited.connect(func (): off_hover(wishlist))
	wishlist.pressed.connect(func (): 
		wishlist_pipe.texture = YES_WISHLIST
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.MINERAL_DEPOSIT)
		OS.shell_open("https://store.steampowered.com/app/4214860/rocket/#game_area_purchase"))
	
	feedback.mouse_entered.connect(func (): hover(feedback))
	feedback.mouse_exited.connect(func (): off_hover(feedback))
	feedback.pressed.connect(func (): 
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.MINERAL_DEPOSIT)
		OS.shell_open(GameManager.FEEDBACK_LINK))
	
	endless.mouse_entered.connect(func (): hover(endless))
	endless.mouse_exited.connect(func (): off_hover(endless))
	endless.pressed.connect(init_endless)
	$Discord.pressed.connect(OS.shell_open.bind("https://discord.com/invite/qA3YzTj3zy"))

func reveal() -> void:
	GameManager.clear_inventory.emit()
	completed_days.text = str(GameManager.day)

func hover(b: TextureButton) -> void:
	b.material.set_shader_parameter("width", 1)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)

func off_hover(b: TextureButton) -> void:
	b.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func init_endless() -> void:
	if wishlist_pipe.texture != YES_WISHLIST: 
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ERROR)
		return
	GameManager.planet_changed.emit(Enums.Planet.DYRT)
	GameManager.start_endless()
	get_tree().paused = false
	hide()
	
