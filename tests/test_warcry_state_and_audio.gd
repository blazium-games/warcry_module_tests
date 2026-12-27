extends AutoworkTest


var _existing_orphans: PackedInt64Array


func _before_each() -> void:
	_existing_orphans = Node.get_orphan_node_ids()
	note_orphan_baseline()
	var client = Engine.get_singleton("Warcry")
	if client:
		client.disconnect_from_server()
		client.set_muted(false)
		client.set_deaf(false)
		client.set_master_volume(1.0)
		client.stop_speaking()


func _after_each() -> void:
	var client = Engine.get_singleton("Warcry")
	if client:
		client.disconnect_from_server()
		client.set_muted(false)
		client.set_deaf(false)
		client.set_master_volume(1.0)
		client.stop_speaking()
		client.set_playback(null)
		client.set_capture_effect(null)
	free_all()
	if not Engine.is_editor_hint():
		assert_no_new_orphans("No orphan nodes should remain after Warcry state/audio test")
		return

	# The editor detaches old bus controls and queues them for deletion while
	# updating the mixer. Waiting a frame here also runs unrelated editor scans.
	var leaks: Array[String] = []
	for id in Node.get_orphan_node_ids():
		if _existing_orphans.has(id):
			continue
		var node := instance_from_id(id) as Node
		if node == null:
			continue
		var top := node
		while top.get_parent() != null:
			top = top.get_parent()
		if top.is_class("EditorAudioBus") and top.is_queued_for_deletion():
			continue
		leaks.append("%s (%s)" % [node.name, node.get_class()])
	assert_true(leaks.is_empty(), "Unexpected orphan nodes after Warcry test: %s" % [leaks])


func test_mute_deaf_and_speaking_state() -> void:
	var client = Engine.get_singleton("Warcry")

	assert_false(client.is_muted(), "Initial muted state should be false")
	client.set_muted(true)
	assert_true(client.is_muted(), "set_muted(true) should enable mute")
	client.set_muted(false)
	assert_false(client.is_muted(), "set_muted(false) should disable mute")

	assert_false(client.is_deaf(), "Initial deaf state should be false")
	client.set_deaf(true)
	assert_true(client.is_deaf(), "set_deaf(true) should enable deaf")
	client.set_deaf(false)
	assert_false(client.is_deaf(), "set_deaf(false) should disable deaf")

	assert_false(client.is_speaking(), "Initial speaking state should be false")
	client.start_speaking()
	assert_true(client.is_speaking(), "start_speaking() should set speaking to true")
	client.stop_speaking()
	assert_false(client.is_speaking(), "stop_speaking() should set speaking to false")


func test_master_volume_and_clamping() -> void:
	var client = Engine.get_singleton("Warcry")

	assert_almost_eq(client.get_master_volume(), 1.0, 0.0001, "Default master_volume should be 1.0")

	client.set_master_volume(0.5)
	assert_almost_eq(client.get_master_volume(), 0.5, 0.0001, "master_volume should accept 0.5")

	client.set_master_volume(-1.5)
	assert_almost_eq(client.get_master_volume(), 0.0, 0.0001, "master_volume should clamp to >= 0.0")

	client.set_master_volume(5.0)
	assert_almost_eq(client.get_master_volume(), 2.0, 0.0001, "master_volume should clamp to <= 2.0")


func test_get_playback_stream_configuration() -> void:
	var client = Engine.get_singleton("Warcry")
	var stream: AudioStream = client.get_playback_stream()
	assert_not_null(stream, "get_playback_stream() should return non-null AudioStream")
	assert_is(stream, "AudioStreamGenerator", "Playback stream should be an AudioStreamGenerator")

	var gen := stream as AudioStreamGenerator
	assert_almost_eq(gen.mix_rate, 48000.0, 1.0, "Playback stream mix_rate should be 48000 Hz")
	assert_almost_eq(gen.buffer_length, 0.2, 0.01, "Playback stream buffer_length should be 0.2s")


func test_setup_audio_io_null_parent_and_node_parent() -> void:
	var client = Engine.get_singleton("Warcry")

	# The editor logs a warning and creates UI nodes on the first capture
	# attempt with input disabled. Only enable the headless dummy input.
	var dummy := AudioServer.get_driver_name() == "Dummy"
	var setting := "audio/driver/enable_input"
	var original: bool = ProjectSettings.get_setting(setting, false)
	if dummy:
		ProjectSettings.set_setting(setting, true)
	var had_bus := AudioServer.get_bus_index("WarcryCap") != -1
	var ok_null: bool = client.setup_audio_io(null)
	assert_true(ok_null, "setup_audio_io(null) should create WarcryCap capture bus")
	var bus_idx: int = AudioServer.get_bus_index("WarcryCap")
	assert_ne(bus_idx, -1, "WarcryCap audio bus should exist after setup_audio_io")
	assert_true(AudioServer.is_bus_mute(bus_idx), "WarcryCap bus should be muted")
	assert_ge(AudioServer.get_bus_effect_count(bus_idx), 1, "WarcryCap bus should have AudioEffectCapture")

	var container := Node.new()
	add_child_autofree(container)
	var ok_parent: bool = client.setup_audio_io(container)
	assert_true(ok_parent, "setup_audio_io(parent) should succeed")
	assert_true(container.has_node("WarcryPlayback"), "setup_audio_io should create WarcryPlayback child")
	assert_true(container.has_node("WarcryMic"), "setup_audio_io should create WarcryMic child")

	var playback_node := container.get_node("WarcryPlayback") as AudioStreamPlayer
	assert_not_null(playback_node, "WarcryPlayback should be an AudioStreamPlayer")
	assert_same(playback_node.stream, client.get_playback_stream(), "WarcryPlayback stream should match get_playback_stream()")

	var mic_node := container.get_node("WarcryMic") as AudioStreamPlayer
	assert_not_null(mic_node, "WarcryMic should be an AudioStreamPlayer")
	assert_eq(mic_node.bus, &"WarcryCap", "WarcryMic should route to WarcryCap bus")

	# Calling setup_audio_io a second time on the same parent must not duplicate children.
	var child_count_before := container.get_child_count()
	assert_true(client.setup_audio_io(container), "Repeated setup_audio_io should be idempotent")
	assert_eq(container.get_child_count(), child_count_before, "Repeated setup_audio_io should not duplicate nodes")
	mic_node.stop()
	playback_node.stop()
	if dummy:
		ProjectSettings.set_setting(setting, original)
	if not had_bus and bus_idx >= 0:
		AudioServer.remove_bus(bus_idx)


func test_set_capture_effect_and_playback_setters() -> void:
	var client = Engine.get_singleton("Warcry")
	var cap := AudioEffectCapture.new()
	client.set_capture_effect(cap)
	client.set_capture_effect(null)
	client.set_playback(null)
	pass_test("set_capture_effect and set_playback accept valid and null references safely")
