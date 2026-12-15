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
func press(id:String):
	for hit in game.hits:
		if hit[0]==id:
			var point=hit[1].get_center()
			await click_at(point.x,point.y)
			return
	failed+=1
	printerr("Missing input ",id," / ",game.panel)

func verify(condition,description):
	if not condition:
		failed+=1
		printerr(description)

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(.2).timeout
	check_panel("title")
	await press("begin")
	await press("skip")
	check_panel("creator")
	await click_at(581,292)
	verify(game.field.has_focus(),"name field focus")
	game.field.text="晴湾测试"
	await press("female")
	await press("mode1")
	await press("auto")
	await press("depart")
	check_panel("welcome")
	verify(game.s.player=="晴湾测试" and game.s.gender==1 and game.s.money==450 and game.s.points==0,"custom hero")
	await press("jobs")
	await press("job0")
	await press("interview")
	await press("reply2")
	check_panel("rejected")
	await press("interview")
	await press("reply0")
	verify(game.s.zone=="office","office")
	await tap(KEY_1)
	await create_timer(1.4).timeout
	check_panel("work")
	await press("punch")
	await press("do_regular")
	check_panel("working")
	await create_timer(1.6).timeout
	verify(game.s.done==1 and game.s.hour==10 and game.run.accrued()==730,"work once")
	await tap(KEY_E)
	check_panel("work")
	await press("fast")
	check_panel("sprint")
	for i in 6:
		await press("match"+str(game.code_choices.find(game.ticket)))
	check_panel("feedback")
	verify(game.s.money==450 and game.run.accrued()==850 and not game.s.trial,"earned, not spendable")
	await tap(KEY_ENTER)
	if game.panel=="event": await tap(KEY_2)
	await tap(KEY_T)
	check_panel("phone")
	var stamp=game.s.minute
	await create_timer(.15).timeout
	verify(stamp==game.s.minute,"phone pause")
	await press("bank")
	await press("repay200")
	await press("pay")
	verify(game.s.debt==8800 and game.s.money==250,"repay")
	await tap(KEY_ESCAPE)
	await tap(KEY_N)
	check_panel("sleep")
	await press("settle")
	check_panel("morning")
	await tap(KEY_ENTER)
	check_panel("")
	verify(game.s.day==2 and game.s.zone=="town","next morning")
	await click_at(1476,57)
	check_panel("settings")
	await tap(KEY_ESCAPE)
	check_panel("")
	await press("speed0")
	stamp=game.s.minute
	await create_timer(.15).timeout
	verify(game.s.speed==0 and stamp==game.s.minute,"pause")
	await press("speed4")
	verify(game.s.speed==4,"speed")
	await tap(KEY_M)
	await press("travel1")
	check_panel("cafe")
	verify(game.s.money==240 and game.s.minute>=15,"transport")
	print("INPUT FAILURES ",failed)
	quit(failed)
