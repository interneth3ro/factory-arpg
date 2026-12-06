extends Label

const Counter = preload("res://scenes/game/world_state/counter_record.gd")

@export var object_id: String
@export var initial_count: int

# The registry owns the opaque ticket. The view holds no record or registry.
var _ticket: WeakRef


func current_ticket() -> RefCounted:
	return _ticket.get_ref() if _ticket != null else null


func prepare(location_id: String) -> Dictionary:
	return {
		"location_id": location_id, "object_id": object_id, "instance": self,
		"type": Counter.TYPE_ID, "values": {"count": initial_count},
	}


func display_count(value: int) -> void:
	text = "Marker #%d   ·   Count %d" % [get_instance_id(), value]
