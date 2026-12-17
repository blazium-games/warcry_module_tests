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
	assert_no_new_orphans("No orphan nodes should remain after Warcry offline test")


func test_disconnected_defaults_and_poll_safety() -> void:
	var client = Engine.get_singleton("Warcry")
	assert_false(client.is_client_connected(), "Client should start disconnected")
	assert_eq(client.get_local_user_id(), 0, "Disconnected local_user_id should be 0")
	assert_eq(client.get_current_channel(), 0, "Disconnected current_channel should be 0")
	assert_eq(client.get_channels().size(), 0, "Disconnected channels list should be empty")
	assert_eq(client.get_users().size(), 0, "Disconnected users list should be empty")

	watch_signals(client)
	for i in range(5):
		client.poll()
	assert_signal_not_emitted(client, "connected", "poll() when disconnected must not emit connected")
	assert_signal_not_emitted(client, "disconnected", "poll() when disconnected must not emit disconnected")
	assert_signal_not_emitted(client, "error", "poll() when disconnected must not emit error")


func test_offline_auth_and_channel_error_handling() -> void:
	var client = Engine.get_singleton("Warcry")
	watch_signals(client)

	assert_false(client.authenticate("admin", "secret"), "authenticate() when disconnected should return false")
	assert_false(client.join_channel(1), "join_channel() when disconnected should return false")
	assert_false(client.leave_channel(1), "leave_channel() when disconnected should return false")
	assert_false(client.set_user_preference(42, 0.8, true), "set_user_preference() when disconnected should return false")

	# Repeated disconnect when already disconnected should be a safe no-op without emitting disconnected.
	client.disconnect_from_server()
	assert_signal_not_emitted(client, "disconnected", "disconnect_from_server() when never connected should not emit disconnected")


func test_connect_to_invalid_host_fails_or_cleans_up() -> void:
	var client = Engine.get_singleton("Warcry")
	watch_signals(client)

	# Invalid hostname should fail ENet connect and emit error, or remain disconnected on poll.
	var started: bool = client.connect_to_server("invalid.host.example.invalid", 0, "tester")
	if not started:
		assert_signal_emitted(client, "error", "Failed connect_to_server should emit error signal")
		assert_false(client.is_client_connected(), "Client should remain disconnected on connect failure")
	else:
		client.poll()
		assert_false(client.is_client_connected(), "Client should not be connected to invalid host")
		client.disconnect_from_server()


func test_apply_server_state_array_and_incremental_signals() -> void:
	var client = Engine.get_singleton("Warcry")
	watch_signals(client)

	# Full array roster replacement
	client._apply_server_state({
		"users": [
			{"id": 10, "username": "alice", "channelId": 2, "muted": false, "deaf": false},
			{"id": 11, "username": "bob", "channelId": 2, "muted": true, "deaf": false},
		],
		"channels": [
			{"id": 2, "name": "Lobby", "memberCount": 2},
		],
	})

	assert_eq(client.get_users().size(), 2, "Roster should contain 2 users")
	assert_eq(client.get_channels().size(), 1, "Channels should contain 1 channel")
	assert_signal_emit_count(client, "user_joined", 2, "user_joined should fire twice for 2 new users")

	# Replace array without bob -> user_left(11)
	client._apply_server_state({
		"users": [
			{"id": 10, "username": "alice", "channelId": 2, "muted": false, "deaf": false},
		],
	})
	assert_eq(client.get_users().size(), 1, "Roster should shrink to 1 user")
	assert_signal_emitted_with_parameters(client, "user_left", [11], -1, "user_left should fire for removed user 11")

	# Incremental dictionary add + null removal
	client._apply_server_state({
		"users": {
			"12": {"id": 12, "username": "carol", "channelId": 2, "muted": false, "deaf": true},
		},
	})
	assert_eq(client.get_users().size(), 2, "Incremental dictionary should add user 12")
	assert_signal_emitted_with_parameters(client, "user_joined", [12, "carol"], -1, "user_joined should fire for carol")

	client._apply_server_state({
		"users": {
			"12": null,
		},
	})
	assert_eq(client.get_users().size(), 1, "Incremental null entry should remove user 12")
	assert_signal_emitted_with_parameters(client, "user_left", [12], -1, "user_left should fire for user 12")

	# Disconnect clears cached state
	client.disconnect_from_server()
	assert_eq(client.get_users().size(), 0, "disconnect_from_server should clear users")
	assert_eq(client.get_channels().size(), 0, "disconnect_from_server should clear channels")
