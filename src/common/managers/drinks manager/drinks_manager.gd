extends Node

var compiled_effects: Dictionary[DrinkModifier.ModifyingStat, float]

# [drink name, enhancement (if any)]
var active_drinks: Array[ActiveDrink]

var multiplier: float = 1.

signal drinks_updated
signal item_bought

func _ready() -> void:
	GameManager.day_changed.connect(reset_effects)
	GameManager.state_changed.connect(func (s: Enums.State): 
		if s == Enums.State.MISSION: compile_effects(compiled_effects, active_drinks); multiplier = 1.)
	GameManager.planet_changed.connect(
		func (p) -> void:
			if p != Enums.Planet.KRUOS:
				active_drinks.clear()
	)

func add_active_drink(d: ActiveDrink) -> void:
	active_drinks.append(d)
	drinks_updated.emit()
	AchievementManager.update(
		AchievementManager.A.MICRODOSES,
		active_drinks.reduce(func (a, x): return a + (1 if x.enhancement == ActiveDrink.EnhancementType.MICRODOSE else 0), 0)
	)

func reset_effects(_d) -> void:
	compiled_effects.clear()
	active_drinks = active_drinks.filter(
		func (d: ActiveDrink):
			d.tall_order_days_left -= 1
			return d.enhancement == ActiveDrink.EnhancementType.MICRODOSE || \
			d.enhancement == ActiveDrink.EnhancementType.TALL_ORDER && d.tall_order_days_left >= 0
	)
	drinks_updated.emit()

# compile effects, create temporary drink modifiers to use get_text() to print them
func get_effects(modifier_type: DrinkModifier.ModifierType) -> String:
	var totals = {}
	var s = ""
	
	compile_modifier_effects(totals, active_drinks, modifier_type)
	
	for modifying_stat in totals.keys():
		var temp = DrinkModifier.new()
		temp.amount = totals[modifying_stat]
		temp.modifier_type = modifier_type
		temp.modifying_stat = modifying_stat
		s += "\n" + temp.get_text(ActiveDrink.EnhancementType.NONE)
	
	return s.lstrip("\n")

func compile_modifier_effects(dict: Dictionary, drinks: Array, modifier_type: DrinkModifier.ModifierType) -> void:
	var v: float
	for d in drinks:
		for m in d.drink_modifiers:
			if m.modifier_type != modifier_type || (modifier_type == DrinkModifier.ModifierType.NEGATIVE && d.enhancement == ActiveDrink.EnhancementType.ZERO_PERCENT):
				continue
			match m.modifying_stat:
				DrinkModifier.ModifyingStat.ASTEROIDS, DrinkModifier.ModifyingStat.MINERAL_VALUE, \
				DrinkModifier.ModifyingStat.HIT_STRENGTH, DrinkModifier.ModifyingStat.HIT_SIZE, \
				DrinkModifier.ModifyingStat.ERRATIC_ASTEROIDS:
					v = dict.get(m.modifying_stat, 1)
					dict.set(m.modifying_stat, v * m.get_amount(d.enhancement))
				DrinkModifier.ModifyingStat.CLICKS:
					v = dict.get(m.modifying_stat, 1)
					dict.set(m.modifying_stat, v + m.get_amount(d.enhancement))
				DrinkModifier.ModifyingStat.DIAMOND_CHANCE,DrinkModifier.ModifyingStat.COIN_CHANCE, DrinkModifier.ModifyingStat.LIGHTNING_CHANCE, \
				DrinkModifier.ModifyingStat.INITIAL_BOOST, DrinkModifier.ModifyingStat.INITIAL_AUTOCLICK:
					v = dict.get(m.modifying_stat, 0)
					dict.set(m.modifying_stat, v + m.get_amount(d.enhancement))

func compile_effects(dict: Dictionary, drinks: Array) -> void:
	var v: float
	for d in drinks:
		for m in d.drink_modifiers:
			match m.modifying_stat:
				DrinkModifier.ModifyingStat.ASTEROIDS, DrinkModifier.ModifyingStat.MINERAL_VALUE, \
				DrinkModifier.ModifyingStat.HIT_STRENGTH, DrinkModifier.ModifyingStat.HIT_SIZE, \
				DrinkModifier.ModifyingStat.ERRATIC_ASTEROIDS:
					v = dict.get(m.modifying_stat, 1)
					dict.set(m.modifying_stat, v * m.get_amount(d.enhancement))
				DrinkModifier.ModifyingStat.CLICKS:
					v = dict.get(m.modifying_stat, 1)
					dict.set(m.modifying_stat, v + m.get_amount(d.enhancement))
				DrinkModifier.ModifyingStat.DIAMOND_CHANCE,DrinkModifier.ModifyingStat.COIN_CHANCE, DrinkModifier.ModifyingStat.LIGHTNING_CHANCE, \
				DrinkModifier.ModifyingStat.INITIAL_BOOST, DrinkModifier.ModifyingStat.INITIAL_AUTOCLICK:
					v = dict.get(m.modifying_stat, 0)
					dict.set(m.modifying_stat, v + m.get_amount(d.enhancement))

func get_stat(s: DrinkModifier.ModifyingStat):
	var v = compiled_effects.get(s, 1.)
	var m = max(1, GameManager.powerup_modifiers[Powerup.PowerupType.TIPSY])
	match s:
		DrinkModifier.ModifyingStat.ASTEROIDS, DrinkModifier.ModifyingStat.MINERAL_VALUE, \
		DrinkModifier.ModifyingStat.HIT_STRENGTH, DrinkModifier.ModifyingStat.HIT_SIZE:
			return v * (m if v > 1 else 1.)
		DrinkModifier.ModifyingStat.COIN_CHANCE, DrinkModifier.ModifyingStat.DIAMOND_CHANCE, \
		DrinkModifier.ModifyingStat.LIGHTNING_CHANCE, DrinkModifier.ModifyingStat.INITIAL_AUTOCLICK, \
		DrinkModifier.ModifyingStat.INITIAL_BOOST:
			return compiled_effects.get(s, 0) * max(1, GameManager.powerup_modifiers[Powerup.PowerupType.TIPSY])
		DrinkModifier.ModifyingStat.CLICKS, DrinkModifier.ModifyingStat.ERRATIC_ASTEROIDS:
			return compiled_effects.get(s, 0)
