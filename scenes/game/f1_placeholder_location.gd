extends Node2D

const Registry = preload("res://scenes/game/world_state/world_registry.gd")
const Marker = preload("res://scenes/game/world_state/state_marker.gd")

@export var location_id: String
@export var marker: Marker


func bind_objects(registry: Registry) -> bool:
	if not is_instance_valid(marker) or not is_ancestor_of(marker):
		return false
	marker.visible = OS.is_debug_build()
	if not marker.visible:
		return registry.register_location(location_id, [])
	return registry.register_location(location_id, [marker.prepare(location_id)])


func increment(registry: Registry) -> bool:
	var count := registry.read_count(location_id, marker.object_id)
	return registry.set_count(location_id, marker, marker.current_ticket(), count + 1)


func unbind_objects(registry: Registry) -> void:
	if marker.current_ticket() != null:
		registry.unbind(location_id, marker, marker.current_ticket())
