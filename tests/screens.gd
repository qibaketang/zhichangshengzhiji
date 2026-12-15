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
	await shot("title")
	game.activate("begin")
	await shot("story")
	game.activate("skip")
	game.activate("auto")
	await shot("creator")
	game.activate("depart")
	await shot("welcome")
	game.activate("close")
	await shot("town")
	game.activate("phone")
	await shot("phone")
	game.activate("jobs")
	await shot("jobs")
	game.activate("job0")
	await shot("offer")
	game.activate("interview")
	game.activate("reply0")
	game.toast_time=0
	await shot("office")
	game.enter_place(0)
	await shot("clockin")
	game.activate("punch")
	await shot("work")
	game.activate("fast")
	await shot("sprint")
	for i in 6:
		game.activate("match"+str(game.code_choices.find(game.ticket)))
	await shot("feedback")
	if game.s.pending>=0: game.activate("choice1")
	for p in ["profile","ability","goals","bank","sidejob","bag","savings","map","help","sleep"]:
		game.show_panel(p)
		await shot(p)
	game.s.day=7
	game.s.base_pay=3650
	game.s.perf_pay=600
	game.activate("settle")
	await shot("month")
	game.activate("read")
	game.s.level=1
	game.show_panel("promoted")
	await shot("promoted")
	game.show_panel("")
	game.s.hour=19
	await shot("evening")
	quit()
