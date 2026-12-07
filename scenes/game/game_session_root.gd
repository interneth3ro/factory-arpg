extends Node

const Player = preload("res://scenes/combat/combat_test_player.gd")
const Registry = preload("res://scenes/game/world_state/world_registry.gd")
const Location = preload("res://scenes/game/f1_placeholder_location.gd")
const Counter = preload("res://scenes/game/world_state/counter_record.gd")

@export var location_scene: PackedScene

var _active_location: Location
var _registry: Registry
var _location_id: String
var _marker_id: String
var _player: Player
var _health_label: Label
var _style_label: Label
var _death_message: Label
var _record_label: Label
var _increment_button: Button
var _toggle_button: Button


func initialize() -> bool:
	var host := get_node_or_null("ActiveLocation")
	if _registry != null or host == null or location_scene == null:
		return false
	_player = get_node_or_null("Player") as Player
	_health_label = get_node_or_null("SessionHUD/Health") as Label
	_style_label = get_node_or_null("SessionHUD/Style") as Label
	_death_message = get_node_or_null("SessionHUD/Death") as Label
	if _player == null or _health_label == null or _style_label == null or _death_message == null:
		return false
	_record_label = get_node_or_null("SessionHUD/Development/Record") as Label
	_increment_button = get_node_or_null("SessionHUD/Development/Buttons/Increment") as Button
	_toggle_button = get_node_or_null("SessionHUD/Development/Buttons/Toggle") as Button
	if _record_label == null or _increment_button == null or _toggle_button == null:
		return false

	_registry = Registry.new()
	if not _create_placeholder():
		_registry = null
		return false
	return true


func _create_placeholder() -> bool:
	var candidate := location_scene.instantiate()
	var location := candidate as Location
	if location == null or not location.bind_objects(_registry):
		if candidate != null:
			candidate.free()
		return false
	_location_id = location.location_id
	_marker_id = location.marker.object_id
	_active_location = location
	$ActiveLocation.add_child(location)
	return true


func _ready() -> void:
	if _active_location == null:
		return
	_player.configure_combat([], [])
	_player.player_health.health_changed.connect(_update_health)
	_player.style_changed.connect(_update_style)
	_update_health()
	_update_style()
	$SessionHUD/Development.visible = OS.is_debug_build()
	if OS.is_debug_build():
		_update_marker_controls()


func _update_health() -> void:
	var hp := _player.player_health
	_health_label.text = "HP: %d / %d" % [hp.health, hp.max_health]
	_death_message.visible = hp.health == 0


func _update_style() -> void:
	_style_label.text = "Style: " + Player.style_name(_player.active_style)
	if _player.pending_style != Player.Style.NONE:
		_style_label.text += "   |   Pending: " + Player.style_name(_player.pending_style)


func _increment_marker() -> void:
	if OS.is_debug_build() and _active_location != null:
		_active_location.increment(_registry)
		_update_marker_controls()


func _toggle_placeholder() -> void:
	if not OS.is_debug_build() or _registry == null:
		return
	if _active_location != null:
		_unload_placeholder()
	elif not _create_placeholder():
		_update_marker_controls()
		_record_label.text += "   ·   Recreation failed"
		return
	_update_marker_controls()


func _update_marker_controls() -> void:
	var count := _registry.read_count(_location_id, _marker_id)
	var loaded := _active_location != null
	_record_label.text = "%s / %s   ·   Record %d   ·   %s" % [
		_location_id, _marker_id, count, "Bound" if loaded else "Unloaded",
	]
	_increment_button.disabled = not loaded or count >= Counter.MAX_COUNT
	_toggle_button.text = "Unload Placeholder" if loaded else "Recreate Placeholder"


func _unload_placeholder() -> void:
	if _active_location != null:
		_active_location.unbind_objects(_registry)
		_active_location.free()
		_active_location = null


func teardown() -> void:
	_unload_placeholder()
	if _registry != null:
		_registry.clear()
		_registry = null
