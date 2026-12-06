extends SceneTree

const Registry = preload("res://scenes/game/world_state/world_registry.gd")
const Marker = preload("res://scenes/game/world_state/state_marker.gd")
const Counter = preload("res://scenes/game/world_state/counter_record.gd")
const Location = preload("res://scenes/game/f1_placeholder_location.gd")
const Session = preload("res://scenes/game/game_session_root.gd")
const Entry = preload("res://scenes/game/permanent_game_entry.gd")
const ENTRY_SCENE = preload("res://scenes/game/permanent_game_entry.tscn")
const SESSION_SCENE = preload("res://scenes/game/game_session_root.tscn")
const LOCATION_SCENE = preload("res://scenes/game/f1_placeholder_location.tscn")
const ARENA_SCENE = preload("res://scenes/combat/combat_test_arena.tscn")

var failures := 0
var marker_host := Node.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _marker(id: String, initial := 0) -> Marker:
	var marker := Marker.new()
	marker.object_id = id
	marker.initial_count = initial
	marker_host.add_child(marker)
	return marker


func _run() -> void:
	_identity_and_lifetime()
	_registration_conflicts()
	_serialization()
	_session_lifecycle()
	marker_host.free()
	print("F3 world state acceptance: %d failures" % failures)
	quit(1 if failures else 0)


func _identity_and_lifetime() -> void:
	var registry := Registry.new()
	var old := _marker("marker", 3)
	var proposal := old.prepare("alpha")
	_check(registry.register_location("alpha", [proposal]), "First registration")
	proposal["values"].count = 99
	_check(registry.encode().records.size() == 1 and registry.binding_count() == 1, "One record and binding")
	_check(registry.read_count("alpha", "marker") == 3 and old.text.ends_with("Count 3"), "Detached defaults")
	var ticket := old.current_ticket()
	_check(registry.set_count("alpha", old, ticket, 8), "Current claimant can change the value")
	for invalid: Variant in [-1, Counter.MAX_COUNT + 1, 1.0, true, "8", {}, null]:
		_check(not registry.set_count("alpha", old, ticket, invalid), "Reject invalid mutation")
		_check(registry.read_count("alpha", "marker") == 8 and old.text.ends_with("Count 8"), "Rejected value preserves both views")
	var peer := _marker("peer", 4)
	var neighbor := _marker("marker", 17)
	_check(registry.register_location("alpha", [peer.prepare("alpha")]), "Sibling registration")
	_check(registry.register_location("beta", [neighbor.prepare("beta")]), "Same local ID in another location")
	_check(registry.unbind("alpha", old, ticket), "Unbind first instance")
	_check(registry.unbind("alpha", peer, peer.current_ticket()), "Unbind sibling")
	_check(registry.read_count("alpha", "marker") == 8 and registry.binding_count() == 1, "Unbound record survives")
	var fresh := _marker("marker")
	fresh.name = "DifferentNodeName"
	peer.name = "AnotherIncidentalName"
	marker_host.move_child(peer, 0)
	_check(registry.register_location("alpha", [peer.prepare("alpha"), fresh.prepare("alpha")]), "Revisit in reverse order")
	_check(fresh.text.ends_with("Count 8") and peer.text.ends_with("Count 4"), "Revisit initializes from records")
	var replacement := fresh.current_ticket()
	_check(not registry.set_count("alpha", old, ticket, 88), "Stale mutation")
	_check(not registry.unbind("alpha", old, ticket), "Stale unbind")
	_check(not registry.unbind("alpha", old, replacement), "Wrong claimant with current ticket")
	_check(not registry.set_count("alpha", fresh, ticket, 88), "Wrong ticket with current claimant")
	_check(registry.read_count("alpha", "marker") == 8, "Stale requests preserved replacement value")
	_check(registry.set_count("alpha", fresh, replacement, 9), "Replacement still works")
	_check(registry.read_count("beta", "marker") == 17, "Location scopes stay independent")
	var other := Registry.new()
	_check(not other.register_location("alpha", [fresh.prepare("alpha")]), "A live instance cannot join a second registry")
	var independent := _marker("marker")
	_check(other.register_location("alpha", [independent.prepare("alpha")]), "Identical identity in independent registry")
	_check(other.read_count("alpha", "marker") == 0, "Independent initial value")
	var left := _marker("c", 5)
	var right := _marker("b_c", 6)
	_check(other.register_location("a_b", [left.prepare("a_b")]), "First separator-sensitive identity")
	_check(other.register_location("a", [right.prepare("a")]), "Second separator-sensitive identity")
	_check(other.read_count("a_b", "c") == 5 and other.read_count("a", "b_c") == 6, "Component boundaries preserved")
	_check(registry.unbind("alpha", fresh, replacement), "Release fresh instance")
	_check(registry.register_location("alpha", [fresh.prepare("alpha")]), "Bind same instance a second time")
	_check(not registry.unbind("alpha", fresh, replacement), "Earlier ticket cannot unbind same instance")
	fresh.free()
	_check(registry.binding_count() == 2, "Destroyed instance ceases to claim a binding")
	_check(registry.register_location("alpha", [old.prepare("alpha")]) and old.text.ends_with("Count 9"), "Replace destroyed instance")
	other.clear()
	registry.clear()


func _registration_conflicts() -> void:
	var registry := Registry.new()
	var live := _marker("live")
	var known := _marker("known", 4)
	_check(registry.register_location("loc", [live.prepare("loc"), known.prepare("loc")]), "Conflict baseline")
	_check(registry.unbind("loc", known, known.current_ticket()), "Keep known unbound record")
	var ticket := live.current_ticket()
	_check(registry.set_count("loc", live, ticket, 7), "Change baseline")
	var before := registry.encode()
	var unseen := _marker("new")
	var duplicate := _marker("new")
	var occupied := _marker("live")
	var bad_type := known.prepare("loc")
	bad_type.type = "incompatible"
	var bad_value := known.prepare("loc")
	bad_value["values"] = {"count": -1}
	var extra_field := known.prepare("loc")
	extra_field["values"].extra = 1
	var wrong_instance := known.prepare("loc")
	wrong_instance.instance = Node.new()
	var queued := _marker("queued")
	queued.queue_free()
	var bad_sets := [
		duplicate.prepare("loc"), occupied.prepare("loc"), known.prepare("session"),
		known.prepare(""), known.prepare("different"), _marker("bad/id").prepare("loc"),
		bad_type, bad_value, extra_field, wrong_instance, queued.prepare("loc"),
	]
	for bad: Dictionary in bad_sets:
		for reverse: bool in [false, true]:
			var batch := [unseen.prepare("loc"), bad]
			if reverse:
				batch.reverse()
			_check(not registry.register_location("loc", batch), "Reject entire registration in either order")
			_check(registry.encode() == before and registry.binding_count() == 1, "Complete prior state survives")
			_check(unseen.current_ticket() == null and known.current_ticket() == null, "No proposed tickets published")
			_check(live.current_ticket() == ticket and registry.set_count("loc", live, ticket, 7), "Prior binding still operates")
	_check(not registry.register_location("session", [unseen.prepare("session")]), "Reserved location rejected")
	_check(registry.encode() == before and live.current_ticket() == ticket, "Reserved batch preserves baseline")
	wrong_instance.instance.free()
	registry.clear()


func _serialization() -> void:
	var source := Registry.new()
	var marker := _marker("marker", 2)
	_check(source.register_location("loc", [marker.prepare("loc")]), "Round-trip registration")
	_check(source.set_count("loc", marker, marker.current_ticket(), 13), "Change round-trip record")
	var loaded := source.encode()
	_check(not source.decode({"format_version": 1, "records": []}), "Reject adoption over a live binding")
	_check(source.encode() == loaded and source.unbind("loc", marker, marker.current_ticket()), "Retain live record and ticket")
	marker.free()
	var wire := source.encode()
	var expected := {
		"location_id": "loc", "object_id": "marker", "type": "development_counter",
		"schema_version": 1, "values": {"count": 13},
	}
	_check(wire == {"format_version": 1, "records": [expected]}, "Exact data-only unloaded envelope")
	var recovered := Registry.new()
	_check(recovered.decode(wire) and recovered.encode() == wire, "Equivalent fresh registry")
	wire.records[0]["values"].count = 90
	wire.records[0].location_id = "altered"
	wire.records.clear()
	_check(recovered.encode() == loaded and source.encode() == loaded, "Encoding and adoption detach mutable input")
	var restored := _marker("marker", 99)
	_check(recovered.register_location("loc", [restored.prepare("loc")]) and restored.text.ends_with("Count 13"), "Rebind decoded record")
	_check(recovered.set_count("loc", restored, restored.current_ticket(), 14), "Operate on decoded record")
	_check(source.read_count("loc", "marker") == 13, "Decoded mutation isolated from source")
	_check(recovered.unbind("loc", restored, restored.current_ticket()), "Release decoded record before adoption")

	# Keep two different old records so replacing either or publishing a valid prefix is observable.
	var extra := _marker("prior", 22)
	_check(recovered.register_location("loc", [extra.prepare("loc")]), "Second baseline record")
	_check(recovered.unbind("loc", extra, extra.current_ticket()), "Baseline is adoptable")
	var before := recovered.encode()
	var changed := expected.duplicate(true)
	changed["values"].count = 51
	var second := expected.duplicate(true)
	second.object_id = "new"
	var good := {"format_version": 1, "records": [changed, second]}
	for version: Variant in [2, 1.0, true, "1"]:
		var versioned := good.duplicate(true)
		versioned.format_version = version
		_reject(recovered, versioned, before, "envelope version")
	for malformed: Variant in [null, [], {}, {"format_version": 1}, {"format_version": 1, "records": {}}, {"format_version": 1, "records": [], "extra": 0}]:
		_reject(recovered, malformed, before, "envelope shape")
	for patch: Dictionary in [
		{"schema_version": 2}, {"schema_version": 1.0}, {"type": "unknown"},
		{"location_id": "session"}, {"location_id": "loc/"}, {"object_id": ""},
		{"location_id": 1}, {"object_id": "marker"}, {"values": {"count": true}},
		{"values": {"count": -1}}, {"values": {"count": 0, "extra": 1}},
		{"values": []}, {"values": {}}, {"extra": 1},
	]:
		var invalid := second.duplicate(true)
		invalid.merge(patch, true)
		_reject(recovered, {"format_version": 1, "records": [changed, invalid]}, before, str(patch))
	for field: String in second:
		var missing := second.duplicate(true)
		missing.erase(field)
		_reject(recovered, {"format_version": 1, "records": [changed, missing]}, before, "missing " + field)
	for tail: Variant in [null, [], changed]:
		_reject(recovered, {"format_version": 1, "records": [changed, tail]}, before, "bad final entry")
	_check(recovered.decode(good) and recovered.encode() == good, "Adopt all records together and replace obsolete state")
	_check(recovered.register_location("loc", [extra.prepare("loc")]), "Fresh record after replacement")
	_check(recovered.read_count("loc", "prior") == 22, "Absent prior identity starts from authored defaults")
	recovered.clear()


func _reject(registry: Registry, input: Variant, before: Dictionary, context: String) -> void:
	_check(not registry.decode(input), "Reject " + context)
	_check(registry.encode() == before and registry.binding_count() == 0, "Preserve full baseline after " + context)


func _session_lifecycle() -> void:
	var invalid: Location = LOCATION_SCENE.instantiate()
	invalid.location_id = "session"
	var bad_scene := PackedScene.new()
	_check(bad_scene.pack(invalid) == OK, "Prepare invalid authored location")
	invalid.free()
	var candidate: Session = SESSION_SCENE.instantiate()
	candidate.location_scene = bad_scene
	_check(not candidate.initialize(), "Failed off-tree registration rejects session")
	_check(candidate._registry == null and candidate.get_node("ActiveLocation").get_child_count() == 0, "Failed candidate released registry and location")
	candidate.free()

	var entry: Entry = ENTRY_SCENE.instantiate()
	root.add_child(entry)
	entry.start_session()
	var session := entry._active_session
	_check(session != null, "Permanent entry starts a session")
	if session == null:
		entry.free()
		return
	var registry := session._registry
	var registry_ref: WeakRef = weakref(registry)
	var player := session.get_node("Player")
	var hud := session.get_node("SessionHUD")
	var original: WeakRef = weakref(session._active_location.marker)
	var original_location: WeakRef = weakref(session._active_location)
	var buttons := hud.get_node("Development/Buttons")
	buttons.get_node("Increment").emit_signal("pressed")
	buttons.get_node("Toggle").emit_signal("pressed")
	_check(original_location.get_ref() == null and original.get_ref() == null, "Owning scene and marker really freed")
	_check(registry.read_count("f1_placeholder", "marker") == 1 and registry.binding_count() == 0, "Retained record during unload")
	session.location_scene = bad_scene
	buttons.get_node("Toggle").emit_signal("pressed")
	_check(session._active_location == null and registry.read_count("f1_placeholder", "marker") == 1, "Failed recreation is retryable")
	session.location_scene = LOCATION_SCENE
	buttons.get_node("Toggle").emit_signal("pressed")
	_check(session._active_location != null and session._active_location.marker.text.ends_with("Count 1"), "Fresh marker restored")
	_check(session == entry._active_session and registry == session._registry, "Same session and registry")
	_check(player == session.get_node("Player") and hud == session.get_node("SessionHUD"), "Same player and HUD")
	entry.end_session()
	_check(registry.encode().records.is_empty() and registry.binding_count() == 0, "Loaded teardown cleared retained registry")
	registry = null
	_check(registry_ref.get_ref() == null, "Session released registry ownership")
	entry.start_session()
	session = entry._active_session
	_check(session._active_location.marker.text.ends_with("Count 0"), "New session restores authored default")
	session._toggle_placeholder()
	var unloaded_registry: WeakRef = weakref(session._registry)
	entry.end_session()
	_check(unloaded_registry.get_ref() == null, "Unloaded teardown releases registry")
	entry.start_session()
	_check(entry._active_session._registry.read_count("f1_placeholder", "marker") == 0, "Fresh start after unloaded teardown")
	entry.end_session()
	entry.free()
	var arena := ARENA_SCENE.instantiate()
	root.add_child(arena)
	_check(arena.get_node("ArenaObjects/Player").is_node_ready(), "Standalone player ready without a session")
	arena.free()
