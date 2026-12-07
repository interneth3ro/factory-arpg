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


func _check(ok: bool, description: String) -> bool:
	if not ok:
		failures += 1
		push_error(description)
	return ok


func _marker(id: String, initial := 0) -> Marker:
	var marker := Marker.new()
	marker.object_id = id
	marker.initial_count = initial
	marker_host.add_child(marker)
	return marker


func _run() -> void:
	# Require an explicit completion result even if a script error aborts an exercise.
	for exercise: Callable in [_identity_and_lifetime, _registration_conflicts, _serialization, _session_lifecycle, _standalone_arena]:
		var prior_failures := failures
		if not exercise.call() and failures == prior_failures:
			_check(false, "%s did not complete" % exercise.get_method())
	marker_host.free()
	print("F3 world state acceptance: %d failures" % failures)
	quit(1 if failures else 0)


func _identity_and_lifetime() -> bool:
	var registry := Registry.new()
	var old := _marker("marker", 3)
	var proposal := old.prepare("alpha")
	if not _check(registry.register_location("alpha", [proposal]), "First registration"):
		return false
	proposal["values"].count = 99
	var entries: Variant = registry.encode().get("records")
	_check(entries is Array and entries.size() == 1 and registry.binding_count() == 1, "One record and binding")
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
	return true


func _registration_conflicts() -> bool:
	var registry := Registry.new()
	var live := _marker("live")
	var known := _marker("known", 4)
	if not _check(registry.register_location("loc", [live.prepare("loc"), known.prepare("loc")]), "Conflict baseline"):
		return false
	if not _check(registry.unbind("loc", known, known.current_ticket()), "Keep known unbound record"):
		return false
	var ticket := live.current_ticket()
	if not _check(registry.set_count("loc", live, ticket, 7), "Change baseline"):
		return false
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
	wrong_instance.instance = marker_host
	var queued := _marker("queued")
	queued.queue_free()
	if not _check(is_instance_valid(queued) and queued.is_queued_for_deletion(), "Ineligible marker is alive and queued"):
		return false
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

	var repeated := _marker("repeated")
	for reverse: bool in [false, true]:
		var batch := [unseen.prepare("loc"), repeated.prepare("loc"), repeated.prepare("loc")]
		if reverse:
			batch.reverse()
		_check(not registry.register_location("loc", batch), "Reject repeated instance, reversed=%s" % reverse)
		_check(registry.encode() == before and registry.binding_count() == 1, "Repeated instance preserves complete baseline")
		_check(unseen.current_ticket() == null and repeated.current_ticket() == null, "Neither proposed marker received a ticket")
		_check(live.current_ticket() == ticket and registry.set_count("loc", live, ticket, 8), "Original ticket can change the record")
		_check(registry.read_count("loc", "live") == 8 and registry.set_count("loc", live, ticket, 7), "Observe change and restore baseline")
	registry.clear()
	return true


func _serialization() -> bool:
	var source := Registry.new()
	var marker := _marker("marker", 2)
	if not _check(source.register_location("loc", [marker.prepare("loc")]), "Round-trip registration"):
		return false
	if not _check(source.set_count("loc", marker, marker.current_ticket(), 13), "Change round-trip record"):
		return false
	var loaded := source.encode()
	_check(not source.decode({"format_version": 1, "records": []}), "Reject adoption over a live binding")
	_check(source.encode() == loaded and source.unbind("loc", marker, marker.current_ticket()), "Retain live record and ticket")
	marker.free()
	var wire := source.encode()
	var expected := {
		"location_id": "loc", "object_id": "marker", "type": "development_counter",
		"schema_version": 1, "values": {"count": 13},
	}
	if not _check(wire == {"format_version": 1, "records": [expected]}, "Exact data-only unloaded envelope"):
		return false
	var recovered := Registry.new()
	if not _check(recovered.decode(wire) and recovered.encode() == loaded and wire == loaded, "Equivalent fresh registry and intact input"):
		return false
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
	return true


func _reject(registry: Registry, input: Variant, before: Dictionary, context: String) -> void:
	_check(not registry.decode(input), "Reject " + context)
	_check(registry.encode() == before and registry.binding_count() == 0, "Preserve full baseline after " + context)


func _instantiate_checked(scene: PackedScene, expected_script: Script) -> Node:
	var node := scene.instantiate()
	if _check(is_instance_valid(node) and node.get_script() == expected_script, "Expected root script " + expected_script.resource_path):
		return node
	if is_instance_valid(node):
		node.free()
	return null


func _invalid_location_scene() -> PackedScene:
	# pack() includes owned descendants. Explicitly author the same marker relationship as the placeholder.
	var invalid := Location.new()
	invalid.location_id = Registry.SESSION_SCOPE
	var marker := Marker.new()
	marker.name = "StateMarker"
	marker.object_id = "marker"
	invalid.add_child(marker)
	marker.owner = invalid
	invalid.marker = marker
	var packed := PackedScene.new()
	var result := packed.pack(invalid)
	invalid.free()
	if not _check(result == OK, "Pack the reserved-scope location: " + error_string(result)):
		return null

	var probe := _instantiate_checked(packed, Location) as Location
	if probe == null:
		return null
	var child := probe.get_node_or_null("StateMarker") as Marker
	var valid := _check(probe.location_id == Registry.SESSION_SCOPE, "Packed location retains reserved scope")
	if valid:
		valid = _check(is_instance_valid(child) and child.owner == probe and child == probe.marker
				and child.object_id == "marker", "Packed location retains its owned, exported marker")
	if valid:
		# Change only the scope on this disposable copy to isolate the reason for rejection.
		var registry := Registry.new()
		valid = _check(not probe.bind_objects(registry), "Reserved-scope probe rejects registration")
		if valid:
			probe.location_id = "control"
			valid = _check(probe.bind_objects(registry) and registry.read_count("control", "marker") == 0
					and registry.binding_count() == 1, "Same packed marker binds under a valid scope")
		registry.clear()
	probe.free()
	return packed if valid else null


func _start_checked(entry: Entry) -> Session:
	entry.start_session()
	var session := entry._active_session
	if not _check(is_instance_valid(session) and session._registry != null, "Start creates a session with a registry"):
		return null
	if not _check(is_instance_valid(session._active_location) and is_instance_valid(session._active_location.marker),
			"Start creates the placeholder and marker"):
		return null
	return session


func _loaded_teardown(entry: Entry, bad_scene: PackedScene) -> WeakRef:
	var session := _start_checked(entry)
	if session == null:
		return null
	var registry := session._registry
	var player := session.get_node_or_null("Player")
	var hud := session.get_node_or_null("SessionHUD")
	var increment := session.get_node_or_null("SessionHUD/Development/Buttons/Increment") as Button
	var toggle := session.get_node_or_null("SessionHUD/Development/Buttons/Toggle") as Button
	if not _check(player != null and hud != null and increment != null and toggle != null, "Player, HUD and development buttons exist"):
		return null

	var original: WeakRef = weakref(session._active_location.marker)
	var original_location: WeakRef = weakref(session._active_location)
	increment.pressed.emit()
	toggle.pressed.emit()
	# Production calls free() synchronously. Hiding, detaching or queue_free() leaves the weak target alive here.
	if not _check(original_location.get_ref() == null and original.get_ref() == null and session._active_location == null,
			"Unload immediately destroys the original location and its marker"):
		return null
	_check(registry.read_count("f1_placeholder", "marker") == 1 and registry.binding_count() == 0, "Retained record during unload")
	session.location_scene = bad_scene
	toggle.pressed.emit()
	if not _check(session._active_location == null and registry.read_count("f1_placeholder", "marker") == 1,
			"Failed recreation leaves the location absent and record intact"):
		return null
	session.location_scene = LOCATION_SCENE
	toggle.pressed.emit()
	if not _check(is_instance_valid(session._active_location) and is_instance_valid(session._active_location.marker),
			"Retry creates a fresh location and marker"):
		return null
	_check(session._active_location.marker.text.ends_with("Count 1"), "Fresh marker restored")
	_check(session == entry._active_session and registry == session._registry, "Same session and registry")
	_check(player == session.get_node_or_null("Player") and hud == session.get_node_or_null("SessionHUD"), "Same player and HUD")
	entry.end_session()
	_check(not is_instance_valid(session), "Loaded teardown frees the session immediately")
	_check(registry.encode() == {"format_version": 1, "records": []} and registry.binding_count() == 0,
			"Loaded teardown clears records and bindings while the fixture still owns a reference")
	# The caller checks release after this stack frame and its strong reference are gone.
	return weakref(registry)


func _unloaded_teardown(entry: Entry) -> WeakRef:
	var session := _start_checked(entry)
	if session == null:
		return null
	_check(session._active_location.marker.text.ends_with("Count 0"), "New session restores authored default")
	session._toggle_placeholder()
	if not _check(session._active_location == null and session._registry != null and session._registry.binding_count() == 0,
			"Second teardown starts unloaded with the registry still present"):
		return null
	var unloaded_registry: WeakRef = weakref(session._registry)
	entry.end_session()
	_check(not is_instance_valid(session), "Unloaded teardown frees the session immediately")
	return unloaded_registry


func _exercise_restarts(entry: Entry, bad_scene: PackedScene) -> bool:
	var released := _loaded_teardown(entry, bad_scene)
	if not _check(released != null and released.get_ref() == null, "Loaded exercise completed and released the registry"):
		return false
	released = _unloaded_teardown(entry)
	if not _check(released != null and released.get_ref() == null, "Unloaded exercise completed and released the registry"):
		return false
	var session := _start_checked(entry)
	if session == null:
		return false
	_check(session._registry.read_count("f1_placeholder", "marker") == 0, "Fresh start after unloaded teardown")
	entry.end_session()
	return true


func _session_lifecycle() -> bool:
	if not _check(OS.is_debug_build(), "The development marker exercise requires a debug build"):
		return false
	var bad_scene := _invalid_location_scene()
	if bad_scene == null:
		return false
	var candidate := _instantiate_checked(SESSION_SCENE, Session) as Session
	if candidate == null:
		return false
	candidate.location_scene = bad_scene
	var host := candidate.get_node_or_null("ActiveLocation")
	var valid := _check(host != null, "Off-tree session has a location host")
	if valid:
		_check(not candidate.initialize(), "Failed off-tree registration rejects session")
		_check(candidate._registry == null and host.get_child_count() == 0, "Failed candidate released registry and location")
	candidate.free()

	var entry := _instantiate_checked(ENTRY_SCENE, Entry) as Entry
	if entry == null:
		return false
	root.add_child(entry)
	var completed := _exercise_restarts(entry, bad_scene)
	entry.free()
	return completed


func _standalone_arena() -> bool:
	var arena := ARENA_SCENE.instantiate()
	if not _check(is_instance_valid(arena), "Instantiate standalone arena"):
		return false
	root.add_child(arena)
	var player := arena.get_node_or_null("ArenaObjects/Player")
	_check(is_instance_valid(player) and player.is_node_ready(), "Standalone player ready without a session")
	arena.free()
	return true
