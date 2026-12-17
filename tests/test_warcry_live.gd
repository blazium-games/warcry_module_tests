extends AutoworkTest


func _before_each() -> void:
	note_orphan_baseline()
	var client = Engine.get_singleton("Warcry")
	if client:
		client.disconnect_from_server()


func _after_each() -> void:
	var client = Engine.get_singleton("Warcry")
	if client:
		client.disconnect_from_server()
	assert_no_new_orphans("No orphan nodes should remain after live Warcry test")


func _parse_server_url(raw_url: String) -> Dictionary:
	var cleaned := raw_url.strip_edges()
	var scheme_sep := cleaned.find("://")
	if scheme_sep != -1:
		cleaned = cleaned.substr(scheme_sep + 3)
	var slash := cleaned.find("/")
	if slash != -1:
		cleaned = cleaned.substr(0, slash)
	var host := cleaned
	var port := 27015
	var colon := cleaned.rfind(":")
	if colon != -1:
		host = cleaned.substr(0, colon)
		var parsed_port := cleaned.substr(colon + 1).to_int()
		if parsed_port > 0:
			port = parsed_port
	return {"host": host, "port": port}


func test_live_connect_auth_and_channel_flow() -> void:
	var url := OS.get_environment("WARCRY_TEST_URL")
	if url.is_empty():
		pending("Set WARCRY_TEST_URL (and optional WARCRY_TEST_TOKEN) to run live Warcry server tests")
		return

	var target := _parse_server_url(url)
	var token := OS.get_environment("WARCRY_TEST_TOKEN")
	var username := OS.get_environment("WARCRY_TEST_USER")
	if username.is_empty():
		username = "autowork_tester"

	var client = Engine.get_singleton("Warcry")
	watch_signals(client)

	var started: bool = client.connect_to_server(target["host"], target["port"], username)
	assert_true(started, "connect_to_server should start ENet connection to %s:%d" % [target["host"], target["port"]])

	var deadline := Time.get_ticks_msec() + 5000
	while not client.is_client_connected() and Time.get_ticks_msec() < deadline:
		client.poll()
		await wait_process_frames(1)

	assert_true(client.is_client_connected(), "Client should connect to live Warcry server")

	if not token.is_empty():
		assert_true(client.authenticate(username, token), "authenticate() should send AUTH when connected")
		var authed: bool = await wait_for_signal(client.authenticated, 5.0, "Server should emit authenticated")
		assert_true(authed, "authenticated signal should fire for valid WARCRY_TEST_TOKEN")

	assert_true(client.join_channel(1), "join_channel(1) should succeed while connected")
	assert_true(client.leave_channel(1), "leave_channel(1) should succeed while connected")

	client.disconnect_from_server()
	assert_false(client.is_client_connected(), "Client should be disconnected after disconnect_from_server()")
