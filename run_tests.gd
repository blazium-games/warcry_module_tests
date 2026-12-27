extends SceneTree

func _initialize() -> void:
	# Tests need a live SceneTree for nodes, timers and audio.
	_run.call_deferred()


func _run() -> void:
	var autowork = ClassDB.instantiate("Autowork")
	root.add_child(autowork)
	autowork.connect("tests_finished", func() -> void:
		quit(autowork.get_fail_count())
	)
	autowork.run_tests()
	if autowork.is_finished():
		quit(autowork.get_fail_count())