extends "res://scenes/game/world_state/world_record.gd"

const TYPE_ID := "development_counter"
const SCHEMA_VERSION := 1
const MAX_COUNT := 999

var _count: int


func _init() -> void:
	super(TYPE_ID, SCHEMA_VERSION)


func initialize_values(values: Variant) -> bool:
	if not values is Dictionary or values.size() != 1 or not values.has("count"):
		return false
	return set_count(values.count)


func set_count(value: Variant) -> bool:
	if typeof(value) != TYPE_INT or value < 0 or value > MAX_COUNT:
		return false
	_count = value
	return true


func read_count() -> int:
	return _count


func encode_values() -> Dictionary:
	return {"count": _count}
