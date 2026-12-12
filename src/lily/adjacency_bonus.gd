extends Resource
class_name AdjacencyBonus

enum Direction {
	ADJACENT,
	DIAGONAL,
	SURROUNDING
}

@export var direction: Direction
@export var description: String
@export var stat: DroneEnums.StatType
@export var value: float

func get_description() -> String:
	return Direction.find_key(direction).to_lower() + " drones get " + description
