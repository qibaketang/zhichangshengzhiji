extends SceneTree
var game
var failed=0
func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()
func tap(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame
	await RenderingServer.frame_post_draw
func click_at(x,y):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=Vector2(x,y)
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame
	await RenderingServer.frame_post_draw
func check_panel(p):
	if game.panel!=p:
		printerr("Expected ",p," got ",game.panel)
		failed+=1
func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(.2).timeout
	await click_at(300,320)
	await create_timer(1.4).timeout
	check_panel("offer")
	await click_at(944,612)
	if game.s.zone!="office": failed+=1
	await tap(KEY_1)
	await create_timer(1.4).timeout
	check_panel("work")
	await click_at(695,386)
	if game.s.done!=1: failed+=1
	await tap(KEY_E)
	check_panel("work")
	await tap(KEY_1)
	if game.s.money!=1080 or not game.s.paid: failed+=1
	if game.panel=="event": await tap(KEY_2)
	await tap(KEY_N)
	check_panel("sleep")
	await click_at(744,593)
	check_panel("morning")
	await tap(KEY_ENTER)
	check_panel("")
	if game.s.day!=2 or game.s.zone!="town": failed+=1
	await click_at(1476,57)
	check_panel("settings")
	await tap(KEY_ESCAPE)
	check_panel("")
	print("INPUT FAILURES ",failed)
	quit(failed)
