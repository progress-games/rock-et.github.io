extends VBoxContainer

const TWO_PIXELS_WIDE = preload("uid://5jasf4bxnkqr")

@onready var positives: RichTextLabel = $HBoxContainer/MarginContainer/MarginContainer/RichTextLabel
@onready var negatives: RichTextLabel = $HBoxContainer/MarginContainer2/MarginContainer/RichTextLabel

@onready var active_drinks: HBoxContainer = $ActiveDrinks
@onready var drink_hbox: HBoxContainer = $ActiveDrinks/MarginContainer/MarginContainer2/HBoxContainer2

func _ready() -> void:
	visibility_changed.connect(refresh_tab)
	GameManager.day_changed.connect(func (_d): refresh_tab())

func refresh_tab() -> void:
	var positive_effects = DrinksManager.get_effects(DrinkModifier.ModifierType.POSITIVE)
	if positive_effects == "": positive_effects = "no active positive effects"
	
	var negative_effects = DrinksManager.get_effects(DrinkModifier.ModifierType.NEGATIVE)
	if negative_effects == "": negative_effects = "no active negative effects"
	
	positives.text = positive_effects
	negatives.text = negative_effects
	
	active_drinks.visible = DrinksManager.active_drinks.size() > 0
	var compiled_drinks = compile_drinks()
	
	for i in range(drink_hbox.get_child_count() - 1, 0, -1):
		drink_hbox.get_child(i).queue_free()
	
	for details in compiled_drinks.keys():
		var new = TextureRect.new()
		new.texture = load("res://bar/bar/drinks/" + details[0].replace(" ", "_") + ".png")
		new.tooltip_text = details[0]
		if details[1] != ActiveDrink.EnhancementType.NONE:
			new.tooltip_text += " (" + \
			ActiveDrink.EnhancementType.find_key(details[1]).to_lower().replace("_", " ") + ")"
		new.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		
		var l = Label.new()
		l.text = "x" + str(compiled_drinks[details])
		l.add_theme_font_override("font", TWO_PIXELS_WIDE)
		l.add_theme_font_size_override("font_size", 8)
		
		drink_hbox.add_child(new)
		new.add_child(l)
		
		l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		l.position.x += 4
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

func compile_drinks() -> Dictionary:
	var compiled_drinks: Dictionary
	for d in DrinksManager.active_drinks:
		var a = compiled_drinks.get([d.drink_name, d.enhancement], 0)
		compiled_drinks.set([d.drink_name, d.enhancement], a + 1)
	return compiled_drinks
