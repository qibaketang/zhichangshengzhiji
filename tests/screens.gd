extends SceneTree
var game
func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()
func shot(title):
	game.fade=0
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/"+title+".png")
func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.pointer=Vector2.ZERO
	await create_timer(0.2).timeout
	await shot("town")
	game.enter_place(0)
	await shot("offer")
	game.activate("join")
	game.toast_time=0
	await shot("office")
	game.enter_place(0)
	await shot("work")
	game.activate("do_quiz")
	await shot("quiz")
	game.activate("answer"+str(game.run.correct()))
	await shot("feedback")
	game.activate("next")
	game.activate("profile")
	await shot("profile")
	game.activate("help")
	await shot("help")
	game.visit("home",Vector2(768,650))
	await shot("home")
	game.s.hour=19
	game.visit("town",Vector2(768,620))
	await shot("evening")
	game.show_panel("sleep")
	await shot("sleep")
	game.s.level=1
	game.s.hour=10
	game.show_panel("project")
	await shot("project")
	game.activate("standard")
	game.activate("project")
	await shot("active")
	game.show_panel("settings")
	await shot("settings")
	game.s.pending=2
	game.show_panel("event")
	await shot("event")
	game.s.pending=-1
	game.s.result="win"
	game.s.level=4
	game.show_panel("ending")
	await shot("win")
	quit()
