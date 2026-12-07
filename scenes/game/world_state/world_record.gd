@abstract
extends RefCounted

var type_id: String
var schema_version: int


func _init(record_type: String, version: int) -> void:
	type_id = record_type
	schema_version = version


@abstract func encode_values() -> Dictionary
