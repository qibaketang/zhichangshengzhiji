extends SceneTree

var game
func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func snap(label:String):
	game.fade=0
	game.toast_time=0
	game.flash_until=0
	game.pointer=Vector2(-1,-1)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/store_"+label+".png")

func walk(index:int):
	game.activate("go"+str(index))
	for j in 200:
		if not game.auto_walk: break
		game._process(1.0/45)

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.activate("pilot")
	game.activate("pilot_quick")
	game.activate("skip_inner")
	game.activate("close")
	game.s.speed=0
	for id in game.City.SHOPS:
		game.City.doorstep(game.s,id)
		await snap(str(id)+"_street")
		game.activate("interact")
		await snap(str(id))
		if id==9:
			walk(0)
			game.activate("pick_0")
			game.activate("pick_2")
			game.activate("pick_2")
			await snap("shelf")
			game.activate("close")
			walk(1)
			game.activate("pick_5")
			game.activate("close")
			walk(4)
			game.activate("pick_16")
			game.activate("close")
			await snap("aisle")
			walk(6)
			await snap("till")
			game.activate("store_pay")
			await snap("receipt")
			game.activate("bag")
			await snap("bag")
			game.activate("close")
		if id==11:
			walk(5)
			await snap("fruit")
			game.activate("close")
		walk(7)
	quit()
