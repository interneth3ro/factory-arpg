extends RefCounted

const Counter = preload("res://scenes/game/world_state/counter_record.gd")
const Record = preload("res://scenes/game/world_state/world_record.gd")
const Marker = preload("res://scenes/game/world_state/state_marker.gd")
const FORMAT_VERSION := 1
const SESSION_SCOPE := "session"

class Claim:
	var instance: WeakRef
	var ticket := RefCounted.new()

	func _init(marker: Marker) -> void:
		instance = weakref(marker)

# Keys are private two-element arrays of validated strings, never mutated.
var _records: Dictionary[Array, Record] = {}
var _bindings: Dictionary[Array, Claim] = {}


static func _valid_id(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING or not value.is_valid_ascii_identifier():
		return false
	return value == value.to_lower() and not value.begins_with("_")


static func _valid_pair(location: Variant, object_id: Variant) -> bool:
	return _valid_id(location) and location != SESSION_SCOPE and _valid_id(object_id)


static func _has_fields(data: Variant, fields: Array) -> bool:
	return data is Dictionary and data.size() == fields.size() and data.has_all(fields)


static func _make_record(type_id: Variant, values: Variant) -> Record:
	if typeof(type_id) != TYPE_STRING or type_id != Counter.TYPE_ID:
		return null
	var record := Counter.new()
	return record if record.initialize_values(values) else null


func register_location(location: String, proposal: Array) -> bool:
	if not _valid_id(location) or location == SESSION_SCOPE:
		return false
	var additions: Dictionary[Array, Record] = {}
	var claims: Dictionary[Array, Claim] = {}
	var proposed_instances: Dictionary[Marker, bool] = {}
	for item: Variant in proposal:
		if not _has_fields(item, ["location_id", "object_id", "instance", "type", "values"]):
			return false
		if not _valid_pair(item.location_id, item.object_id) or item.location_id != location:
			return false
		if typeof(item.instance) != TYPE_OBJECT or not is_instance_valid(item.instance) or not item.instance is Marker:
			return false
		var marker: Marker = item.instance
		if proposed_instances.has(marker):
			return false
		proposed_instances[marker] = true
		var key := [location, item.object_id]
		if claims.has(key) or _has_live_claim(key):
			return false
		if marker.is_queued_for_deletion() or marker.object_id != item.object_id:
			return false
		if marker.current_ticket() != null:
			return false
		var initial := _make_record(item.type, item["values"])
		if not initial is Counter:
			return false
		if not _records.has(key):
			additions[key] = initial
		elif _records[key].type_id != item.type:
			return false
		claims[key] = Claim.new(marker)

	_records.merge(additions)
	_bindings.merge(claims, true)
	for key: Array in claims:
		var marker: Marker = claims[key].instance.get_ref()
		marker._ticket = weakref(claims[key].ticket)
	for key: Array in claims:
		var marker: Marker = claims[key].instance.get_ref()
		marker.display_count((_records[key] as Counter).read_count())
	return true


func _has_live_claim(key: Array) -> bool:
	return _bindings.has(key) and _bindings[key].instance.get_ref() != null


func binding_count() -> int:
	var count := 0
	for key: Array in _bindings:
		if _has_live_claim(key):
			count += 1
	return count


func _owns(key: Array, marker: Marker, ticket: RefCounted) -> bool:
	if not is_instance_valid(marker) or not _bindings.has(key):
		return false
	var claim := _bindings[key]
	return claim.instance.get_ref() == marker and claim.ticket == ticket


func set_count(location: String, marker: Marker, ticket: RefCounted, value: Variant) -> bool:
	if not is_instance_valid(marker) or marker.is_queued_for_deletion():
		return false
	var key := [location, marker.object_id]
	if not _owns(key, marker, ticket):
		return false
	var record := _records[key] as Counter
	if record == null or not record.set_count(value):
		return false
	marker.display_count(record.read_count())
	return true


func unbind(location: String, marker: Marker, ticket: RefCounted) -> bool:
	if not is_instance_valid(marker):
		return false
	var key := [location, marker.object_id]
	if not _owns(key, marker, ticket):
		return false
	marker._ticket = null
	_bindings.erase(key)
	return true


func read_count(location: String, object_id: String) -> int:
	var record := _records.get([location, object_id]) as Counter
	return record.read_count() if record != null else -1


func encode() -> Dictionary:
	var entries := []
	for key: Array in _records:
		var record := _records[key]
		entries.append({
			"location_id": key[0], "object_id": key[1], "type": record.type_id,
			"schema_version": record.schema_version, "values": record.encode_values(),
		})
	return {"format_version": FORMAT_VERSION, "records": entries}


# Adoption is supported only between location bindings.
func decode(snapshot: Variant) -> bool:
	if binding_count() != 0 or not _has_fields(snapshot, ["format_version", "records"]):
		return false
	if typeof(snapshot.format_version) != TYPE_INT or snapshot.format_version != FORMAT_VERSION:
		return false
	if not snapshot.records is Array:
		return false
	var candidate: Dictionary[Array, Record] = {}
	for entry: Variant in snapshot.records:
		if not _has_fields(entry, ["location_id", "object_id", "type", "schema_version", "values"]):
			return false
		if not _valid_pair(entry.location_id, entry.object_id):
			return false
		var key := [entry.location_id, entry.object_id]
		if candidate.has(key) or typeof(entry.schema_version) != TYPE_INT:
			return false
		var record := _make_record(entry.type, entry["values"])
		if record == null or entry.schema_version != record.schema_version:
			return false
		candidate[key] = record
	_records = candidate
	_bindings.clear()
	return true


func clear() -> void:
	for claim: Claim in _bindings.values():
		var marker: Marker = claim.instance.get_ref()
		if marker != null:
			marker._ticket = null
	_bindings.clear()
	_records.clear()
