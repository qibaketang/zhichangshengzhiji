extends SceneTree
# A repeatable in-engine recording. Use --fixed-fps 30 and --write-movie.
func _initialize():
	Engine.set_meta("test_run",true)
	record.call_deferred()

func record():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.preview_street()
	game.toast_time=0
	game.s.hour=16
	game.s.minute=41
	game.s.speed=0
	game.s.pos.x=540
	game.pointer=Vector2.ZERO
	for frame in 863:
		match frame:
			26: game.open_map(8)
			80: game.activate("walk_route")
			648: game.activate("close")
			670: game.activate("station")
			760: game.activate("ride_0")
			819: game.path_to(Vector2(480,662))
		game._process(1.0/30)
		await process_frame
	quit()
