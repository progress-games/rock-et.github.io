extends Control

const CIRCLE = preload("uid://ctp0u7d2j72xr")

const HOVER_LOCATION = -4
const OFF_HOVER_LOCATION = -130

const ITEM_CHANCE := .75

const ENHANCEMENT_COLOURS := {
	"tall order": Color(0.137, 0.565, 0.388, 1.0),
	"double shot": Color(0.282, 0.29, 0.467, 1.0),
	"binge": Color(0.635, 0.294, 0.435, 1.0),
	"microdose": Color(0.561, 0.973, 0.886, 1.0),
	"zero percent": Color(0.984, 1.0, 0.525, 1.0),
	"lethal": Color(0.682, 0.137, 0.204, 1.0)
}

const ENHANCEMENT_DESCRIPTIONS := {
	"tall order": "drink is active for two days",
	"double shot": "drink positives are enhanced",
	"binge": "drink negatives are stronger but is free and instantly restocked",
	"microdose": "drink is much weaker and permanently active",
	"zero percent": "drink negatives are removed",
	"lethal": "drink positives and negatives are quadrupled"
}

const ITEM_TO_ENHANCEMENT := {
	"lost glasses": "double shot", 
	"old cd": "tall order", 
	"rotten fish": "binge", 
	"right hand": "microdose",
	"rock": "zero percent", 
	"syringe": "lethal"
}

@export var drinks: Dictionary[String, Drink]
@export var items: Array[BarItem]

@onready var drink_buttons: Array[TextureButton] = [
	$Drinks/Drink, $Drinks/Drink2, $Drinks/Drink3, $Drinks/Drink4, $Drinks/Drink5
]

@onready var item_buttons: Array[TextureButton] = [
	$Drinks/Item, $Drinks/Item2, $Drinks/Item3, $Drinks/Item4, $Drinks/Item5
]

@onready var item_keys: Array[TextureRect] = [
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect, 
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect2, 
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect3, 
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect4, 
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect5, 
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect6,
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect7, 
	$ItemKey/MarginContainer/MarginContainer2/HBoxContainer/TextureRect8
]

@onready var price: Label = $Price
@onready var drink_name: Label = $Details/DrinkName/MarginContainer/Label
@onready var positives: RichTextLabel = $Details/Desc/Positives/MarginContainer/Label
@onready var negatives: RichTextLabel = $Details/Desc/Negatives/MarginContainer/Label
@onready var details: VBoxContainer = $Details

@onready var positives_panel: MarginContainer = $Details/Desc/Positives
@onready var negatives_panel: MarginContainer = $Details/Desc/Negatives
@onready var discount: Sprite2D = $Discount
@onready var discount_label: Label = $Discount/Label

@onready var drink_description: HBoxContainer = $Details/Desc
@onready var item_description: MarginContainer = $Details/ItemDescription
@onready var item_description_label: Label = $Details/ItemDescription/MarginContainer/Label

@onready var reroll: TextureButton = $Reroll

@onready var item_key_hbox: HBoxContainer = $ItemKey

@onready var enhancement_keys: Array[TextureRect] = [
	$EnhancementKey/MarginContainer2/GridContainer/TextureRect, 
	$EnhancementKey/MarginContainer2/GridContainer/TextureRect2, 
	$EnhancementKey/MarginContainer2/GridContainer/TextureRect3, 
	$EnhancementKey/MarginContainer2/GridContainer/TextureRect4, 
	$EnhancementKey/MarginContainer2/GridContainer/TextureRect5, 
	$EnhancementKey/MarginContainer2/GridContainer/TextureRect6
]
@onready var enhancement_key: MarginContainer = $EnhancementKey

@onready var speech_bubble_fishing: SpeechBubble = $"../SpeechBubbleFishing"

# counts each item based on instance
var owned_items: Dictionary[String, int]

# item_name -> texturerect (label is first and only child)
var item_key_dict: Dictionary[String, TextureRect]

var daily_rolls := 0
var rolls_remaining := 0

var can_add_items: bool = false

func _ready() -> void:
	#GameManager.add_mineral.emit(Enums.Mineral.COIN, 1000)
	
	for n in drinks.keys():
		drinks[n].drink_name = n
	
	drink_buttons.map(
		func (d: TextureButton):
			d.mouse_entered.connect(hover_drink.bind(d))
			d.mouse_exited.connect(off_hover_drink.bind(d))
			d.pressed.connect(buy_drink.bind(d))
	)
	
	item_buttons.map(
		func (i: TextureButton):
			i.mouse_entered.connect(hover_item.bind(i))
			i.mouse_exited.connect(off_hover_item.bind(i))
			i.pressed.connect(buy_item.bind(i))
	)
	
	SaveManager.loaded_save.connect(
		func ():
			for item in SaveManager.save.owned_bar_items.keys():
				var i = items[items.find_custom(func (x): return x.item_name == item)]
				owned_items.set(item, SaveManager.save.owned_bar_items[item])
				bought_item(i)
			can_add_items = SaveManager.save.states[Enums.State.BAR].dialogue_progress >= 1
			refresh_bar()
	)
	
	GameManager.day_changed.connect(func (_d): refresh_bar())
	
	price.pivot_offset_ratio = Vector2.ONE * 0.5
	
	speech_bubble_fishing.visibility_changed.connect(
		func ():
			$"../Tab".visible = !speech_bubble_fishing.visible
	)
	
	speech_bubble_fishing.tree_exited.connect(
		func ():
			can_add_items = true
			refresh_bar()
			$"../Tab".hide()
	)
	
	refresh_bar()
	off_hover_drink(drink_buttons[0])
	setup_item_key()
	setup_enhancement_keys()

func setup_enhancement_keys() -> void:
	for k in enhancement_keys:
		k.mouse_entered.connect(hover_enhancement_key.bind(k))
		k.mouse_exited.connect(off_hover_enhancement_key.bind(k))

func hover_enhancement_key(k: TextureRect) -> void:
	var enhancement_name = k.get_meta("enhancement_name", "locked!")
	var enhancement_desc = k.get_meta("enhancement_desc", "locked!")
	
	on_hover(k)
	
	drink_name.text = enhancement_name
	item_description_label.text = enhancement_desc
	drink_description.hide()
	item_description.show()
	
	show_description()

func off_hover_enhancement_key(k: TextureRect) -> void:
	off_hover(k)

# -- ITEM KEYS -- 

func setup_item_key() -> void:
	for i in range(item_keys.size()):
		var item_key = item_keys[i]
		var item = items[i]
		item_key.texture = item.texture
		item_key.hide()
		item_key.set_meta("item", item)
		item_key.mouse_entered.connect(hover_owned_item.bind(item_key))
		item_key.mouse_exited.connect(off_hover_owned_item.bind(item_key))
		
		item_key_dict.set(item.item_name, item_key)

func hover_owned_item(item_key: TextureRect) -> void:
	on_hover(item_key)
	
	var item_type = item_key.get_meta("item")
	
	drink_name.text = item_type.item_name
	item_description_label.text = item_type.get_description(
		owned_items.get(item_type.item_name, 0))
	drink_description.hide()
	item_description.show()
	
	show_description()

func off_hover_owned_item(item_key: TextureRect) -> void:
	off_hover(item_key)

func refresh_bar() -> void:
	hide_description()
	
	item_buttons.map(func (x): x.hide())
	drink_buttons.map(func (x): x.hide())
	
	var item_slot = randi_range(0, item_buttons.size() - 1) if randf() < ITEM_CHANCE else -1
	
	for slot in range(drink_buttons.size()):
		if slot == item_slot && can_add_items:
			setup_item(item_buttons[slot])
		setup_drink(drink_buttons[slot])

# -- DRINKS --

func setup_drink(drink: TextureButton) -> void:
	var drink_type: Drink = drinks.values().pick_random()
	
	# get unique drink
	while drink_buttons.any(func (x): return x.get_meta("drink_type", {"drink_name": ""}).drink_name == drink_type.drink_name):
		drink_type = drinks.values().pick_random()
	
	drink.disabled = false
	drink.modulate = Color.WHITE
	drink.show()
	drink.texture_normal = drink_type.texture
	drink.set_meta("drink_type", drink_type)
	drink.set_meta("price", (drink_type.price * 0.8) + randi_range(-2, 5) * \
		(1 - owned_items.get("ten bucks", 0) * 0.1))
	
	var active_drink = ActiveDrink.new()
	active_drink.drink_name = drink_type.drink_name
	active_drink.enhancement = get_enhancement()
	active_drink.drink_modifiers = drink_type.modifiers
	drink.set_meta("active_drink", active_drink)
	
	drink.set_instance_shader_parameter("sparkle", active_drink.enhancement != ActiveDrink.EnhancementType.NONE)
	drink.modulate = ENHANCEMENT_COLOURS.get(
		ActiveDrink.EnhancementType.find_key(active_drink.enhancement).to_lower().replace("_", " "),
		Color.WHITE
	)
	
	if active_drink.enhancement == ActiveDrink.EnhancementType.BINGE:
		drink.set_meta("price", 0)
	elif active_drink.enhancement != ActiveDrink.EnhancementType.NONE:
		drink.set_meta("price", drink.get_meta("price") * 1.5)

func get_enhancement() -> ActiveDrink.EnhancementType:
	var chances := {
		ActiveDrink.EnhancementType.DOUBLE_SHOT: owned_items.get("lost glasses", 0) * .1,
		ActiveDrink.EnhancementType.TALL_ORDER: owned_items.get("old cd", 0) * .1,
		ActiveDrink.EnhancementType.BINGE: owned_items.get("rotten fish", 0) * .1,
		ActiveDrink.EnhancementType.MICRODOSE: owned_items.get("right hand", 0) * .1,
		ActiveDrink.EnhancementType.ZERO_PERCENT: owned_items.get("rock", 0) * .1,
		ActiveDrink.EnhancementType.LETHAL: owned_items.get("syringe", 0) * .1,
	}
	
	var order = chances.keys()
	var values = chances.values()
	
	var none_chance = max(1. - values.reduce(func (a, x): return a + x, 0), 0.3)
	order.append(ActiveDrink.EnhancementType.NONE)
	values.append(none_chance)
	
	var r = RandomNumberGenerator.new()
	return order[r.rand_weighted(values)]

func buy_drink(drink: TextureButton) -> void:
	if !GameManager.can_afford(drink.get_meta("price"), Enums.Mineral.COIN):
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ERROR)
		return
	
	GameManager.add_mineral.emit(Enums.Mineral.COIN, -int(ceil(drink.get_meta('price'))))
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUY)
	
	var active_drink: ActiveDrink = drink.get_meta("active_drink")
	DrinksManager.add_active_drink(active_drink)
	
	if active_drink.enhancement != ActiveDrink.EnhancementType.BINGE:
		drink_buttons.map(func (button: TextureButton): 
			button.set_meta("price", int(ceil(button.get_meta("price") * 1.5)))
		)
	
	if active_drink.enhancement != ActiveDrink.EnhancementType.NONE:
		AchievementManager.unlock(AchievementManager.A.ENHANCED_DRINK)
	
	off_hover_drink(drink)
	drink.disabled = true
	drink.modulate = Color(0.0, 0.0, 0.0, 0.412)
	drink.set_instance_shader_parameter("sparkle", false)
	has_bought_out()
	
	if active_drink.enhancement == ActiveDrink.EnhancementType.BINGE:
		setup_drink(drink)

func hover_drink(drink: TextureButton) -> void:
	if drink.disabled: return
	on_hover(drink)
	
	var drink_type: Drink = drink.get_meta("drink_type")
	var e = drink.get_meta("active_drink").enhancement
	drink_name.text = drink_type.drink_name
	price.text = str(int(ceil(drink.get_meta("price"))))
	positives.text = drink_type.get_positives_str(e)
	negatives.text = drink_type.get_negatives_str(e)
	
	if e != ActiveDrink.EnhancementType.NONE:
		drink_name.text += " (" + ActiveDrink.EnhancementType.find_key(
			drink.get_meta("active_drink").enhancement).to_lower().replace("_", " ") + \
			")"
	
	positives_panel.visible = positives.text != ""
	negatives_panel.visible = negatives.text != ""
	price.visible = true
	
	item_description.hide()
	drink_description.show()
	
	details.visible = true
	show_description()

func off_hover_drink(drink: TextureButton) -> void:
	if drink.disabled: return
	off_hover(drink)
	price.visible = false

# -- ITEMS --

func setup_item(item: TextureButton) -> void:
	var item_type = items.pick_random()
	
	item.disabled = false
	item.modulate = Color.WHITE
	item.show()
	item.texture_normal = item_type.texture
	item.set_meta("item", item_type)
	item.set_meta("price", item_type.price * \
		(1 - owned_items.get("ten bucks", 0) * 0.05) * \
		pow(item_type.scale, owned_items.get(item_type.item_name, 0)))

func hover_item(item: TextureButton) -> void:
	if item.disabled: return
	on_hover(item)
	
	var item_type = item.get_meta("item")
	
	drink_name.text = item_type.item_name
	item_description_label.text = item_type.get_description()
	price.text = str(int(ceil(item.get_meta("price"))))
	drink_description.hide()
	item_description.show()
	price.show()
	
	show_description()

func off_hover_item(item: TextureButton) -> void:
	if item.disabled: return
	off_hover(item)

func buy_item(item: TextureButton) -> void:
	if !GameManager.can_afford(item.get_meta("price"), Enums.Mineral.COIN):
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ERROR)
		return
	
	GameManager.add_mineral.emit(Enums.Mineral.COIN, -int(ceil(item.get_meta('price'))))
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUY)
	
	var item_name = item.get_meta("item").item_name
	
	owned_items.set(item_name, owned_items.get(item_name, 0) + 1)
	
	off_hover_item(item)
	item.disabled = true
	item.modulate = Color(0.0, 0.0, 0.0, 0.412)
	
	bought_item(item.get_meta("item"))
	DrinksManager.item_bought.emit(item_name)
	has_bought_out()

func bought_item(item: BarItem) -> void:
	item_key_hbox.show()
	item_key_dict.get(item.item_name).show()
	item_key_dict.get(item.item_name).get_child(0).text = "x" + str(owned_items.get(item.item_name))
	
	match item.item_name:
		"ten bucks":
			var discount_quantity = owned_items.get("ten bucks", 0)
			discount.visible = discount_quantity > 0
			discount_label.text = "-" + str(int(ceil(item.get_value(discount_quantity) * 100))) + "%"
			drink_buttons.map(func (x): x.set_meta("price", x.get_meta("price") * .9))
		"dice chain":
			daily_rolls = owned_items.get("dice chain", 0)
			rolls_remaining += 1
			if reroll.visible:
				reroll.disabled = false
				reroll.modulate = Color.WHITE
				return
			reroll.show()
			reroll.mouse_entered.connect(on_hover.bind(reroll))
			reroll.mouse_exited.connect(off_hover.bind(reroll))
			reroll.pressed.connect(func (): 
				refresh_bar()
				rolls_remaining -= 1
				if rolls_remaining > 0: 
					return
				reroll.modulate = Color(1, 1, 1, 0.3)
				reroll.disabled = true)
			GameManager.day_changed.connect(func (_d): 
				rolls_remaining = daily_rolls
				reroll.disabled = false
				reroll.modulate = Color.WHITE)
	
	
	if owned_items.get(item.item_name, 0) > 0 && ITEM_TO_ENHANCEMENT.has(item.item_name):
		enhancement_key.show()
		var enhancement_name = ITEM_TO_ENHANCEMENT.get(item.item_name)
		if enhancement_keys.any(func (x): return x.get_meta("enhancement_name", "") == enhancement_name):
			return
		var free_enhancement = enhancement_keys[enhancement_keys.find_custom(
			func (x): return !x.has_meta("enhancement_name")
		)]
		free_enhancement.texture = CIRCLE
		free_enhancement.modulate = ENHANCEMENT_COLOURS[enhancement_name]
		free_enhancement.set_meta("enhancement_name", enhancement_name)
		free_enhancement.set_meta("enhancement_desc", ENHANCEMENT_DESCRIPTIONS[enhancement_name])

# -- GENERAL --

func has_bought_out() -> void:
	if !item_buttons.all(func (x): return !x.visible || x.disabled):
		return
	
	if !drink_buttons.all(func (x): return !x.visible || x.disabled):
		return
	
	AchievementManager.unlock(AchievementManager.A.BAR_BUYOUT)

func show_description() -> void:
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(details, "position:y", HOVER_LOCATION, 0.25)

func hide_description() -> void:
	var t = create_tween()
	t.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	t.tween_property(details, "position:y", OFF_HOVER_LOCATION, 0.25)

func on_hover(c: Control) -> void:
	c.material.set_shader_parameter("width", 1)
	c.set_instance_shader_parameter("width", 1.)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)

func off_hover(c: Control) -> void:
	c.material.set_shader_parameter("width", 0)
	c.set_instance_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
