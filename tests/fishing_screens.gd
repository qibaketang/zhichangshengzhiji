extends SceneTree
var game
func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func shot(title):
	game.fade=0
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/f_"+title+".png")

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.pointer=Vector2.ZERO
	await create_timer(.25).timeout
	game.set_process(false)
	await shot("title")
	game.activate("fish_demo")
	await shot("ready")
	game.activate("fish_go")
	var a=game.fish_round
	a.elapsed=36.4
	a.score=63.4
	a.chain=5.3
	a.best=7.0
	a.phase="suspect"
	a.step=6
	a.left=.7
	game.fish_keys=1
	game.fish_gain=9.65
	game.fish_flash=.51
	await shot("play")
	a.step=11
	a.chain=8.5
	a.best=8.5
	game.fish_gain=22.44
	game.fish_start_score=a.score-game.fish_gain
	await shot("red")
	a.step=13
	await shot("max_risk")
	a.step=11
	a.turn_time=.75
	a.left=.62
	a.phase="turn"
	a.kind="feint"
	await shot("glance")
	a.left=.39
	await shot("feint")
	var turn=a.duplicate()
	for i in 5: game.update_fish(.1)
	await shot("kept")
	a.merge(turn,true)
	game.fish_gain=a.score-game.fish_start_score
	game.fish_bluff=0
	a.kind="snap"
	a.turn_time=.2
	a.left=.12
	await shot("snap")
	a.merge(turn,true)
	a.kind="normal"
	await shot("turn")
	game.hold_fish(1,false)
	await shot("cover")
	for i in 4: game.update_fish(.1)
	a.left=.9
	game.fish_gain_time=0.0
	a.checks=6
	a.feints=2
	await shot("proud")
	a.phase="away"
	await shot("work")
	game.pause_fish()
	await shot("pause")
	game.activate("fish_go")
	a.phase="watch"
	game.hold_fish(2,true)
	await shot("caught")
	game.activate("fish_again")
	a=game.fish_round
	a.merge({"phase":"turn","kind":"snap","turn_time":.2,"left":.08,"step":11,"score":74.6,"elapsed":82.0,"best":7.9,"checks":6,"feints":2},true)
	game.hold_fish(1,true)
	game.update_fish(.1)
	await shot("snap_caught")
	game.activate("fish_leave")
	game.activate("pilot")
	game.activate("pilot_quick")
	game.activate("skip_inner")
	game.at_stop(2)
	game.enter_place(0)
	await shot("before_work")
	game.activate("punch")
	await shot("office")
	game.activate("do_fish")
	await shot("brief")
	game.activate("fish_go")
	a=game.fish_round
	a.elapsed=62.3
	a.score=99.99
	a.checks=5
	a.feints=3
	a.best=7.2
	a.chain=4.7
	game.hold_fish(1,true)
	game.update_fish(.08)
	await shot("win")
	game.activate("fish_leave")
	game.show_panel("work")
	await shot("after_work")
	quit()
