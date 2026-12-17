extends AutoworkTest

var _orig_host: Variant = null
var _orig_port: Variant = null
var _orig_user: Variant = null
var _orig_pass: Variant = null


func _before_each() -> void:
	note_orphan_baseline()
	_orig_host = ProjectSettings.get_setting("blazium/warcry/host")
	_orig_port = ProjectSettings.get_setting("blazium/warcry/port")
	_orig_user = ProjectSettings.get_setting("blazium/warcry/username")
	_orig_pass = ProjectSettings.get_setting("blazium/warcry/password")


func _after_each() -> void:
	ProjectSettings.set_setting("blazium/warcry/host", _orig_host)
	ProjectSettings.set_setting("blazium/warcry/port", _orig_port)
	ProjectSettings.set_setting("blazium/warcry/username", _orig_user)
	ProjectSettings.set_setting("blazium/warcry/password", _orig_pass)
	var client = Engine.get_singleton("Warcry")
	if client:
		client.disconnect_from_server()
	assert_no_new_orphans("No orphan nodes should remain after Warcry singleton test")


func test_classdb_registration_and_singleton() -> void:
	assert_true(ClassDB.class_exists("WarcryClient"), "WarcryClient should be registered in ClassDB")
	assert_true(ClassDB.is_parent_class("WarcryClient", "Object"), "WarcryClient should inherit Object")
	assert_true(Engine.has_singleton("Warcry"), "Warcry singleton should be registered")

	var client = Engine.get_singleton("Warcry")
	assert_not_null(client, "Engine.get_singleton('Warcry') should return instance")
	assert_is(client, "WarcryClient", "Warcry singleton should be a WarcryClient")

	if ClassDB.class_exists("WarcryEditorPlugin"):
		assert_true(ClassDB.is_parent_class("WarcryEditorPlugin", "EditorPlugin"),
			"WarcryEditorPlugin should inherit EditorPlugin when registered")


func test_warcry_client_api_methods() -> void:
	var client = Engine.get_singleton("Warcry")
	var expected_methods := [
		"connect_to_server",
		"disconnect_from_server",
		"is_client_connected",
		"authenticate",
		"join_channel",
		"leave_channel",
		"set_muted",
		"is_muted",
		"set_deaf",
		"is_deaf",
		"set_master_volume",
		"get_master_volume",
		"set_user_preference",
		"start_speaking",
		"stop_speaking",
		"is_speaking",
		"poll",
		"get_channels",
		"get_users",
		"get_local_user_id",
		"get_current_channel",
		"_apply_server_state",
		"set_capture_effect",
		"set_playback",
		"get_playback_stream",
		"setup_audio_io",
	]
	for method_name in expected_methods:
		assert_has_method(client, method_name, "WarcryClient should expose %s" % method_name)


func test_warcry_client_signals() -> void:
	var client = Engine.get_singleton("Warcry")
	var expected_signals := [
		"connected",
		"disconnected",
		"server_state",
		"user_joined",
		"user_left",
		"error",
		"authenticated",
	]
	for sig_name in expected_signals:
		assert_has_signal(client, sig_name, "WarcryClient should define signal %s" % sig_name)


func test_project_settings_defaults_and_editor_roundtrip() -> void:
	assert_true(ProjectSettings.has_setting("blazium/warcry/host"), "blazium/warcry/host should be registered")
	assert_true(ProjectSettings.has_setting("blazium/warcry/port"), "blazium/warcry/port should be registered")
	assert_true(ProjectSettings.has_setting("blazium/warcry/username"), "blazium/warcry/username should be registered")
	assert_true(ProjectSettings.has_setting("blazium/warcry/password"), "blazium/warcry/password should be registered")

	assert_eq(ProjectSettings.get_setting("blazium/warcry/host"), "127.0.0.1", "Default host should be 127.0.0.1")
	assert_eq(ProjectSettings.get_setting("blazium/warcry/port"), 27015, "Default port should be 27015")
	assert_eq(ProjectSettings.get_setting("blazium/warcry/username"), "editor", "Default username should be 'editor'")
	assert_eq(ProjectSettings.get_setting("blazium/warcry/password"), "", "Default password should be empty")

	ProjectSettings.set_setting("blazium/warcry/host", "10.0.0.2")
	ProjectSettings.set_setting("blazium/warcry/port", 27020)
	ProjectSettings.set_setting("blazium/warcry/username", "tester")
	assert_eq(ProjectSettings.get_setting("blazium/warcry/host"), "10.0.0.2")
	assert_eq(ProjectSettings.get_setting("blazium/warcry/port"), 27020)
	assert_eq(ProjectSettings.get_setting("blazium/warcry/username"), "tester")
