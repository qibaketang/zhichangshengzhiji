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
func hold(k,seconds):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	Input.parse_input_event(e)
	await create_timer(seconds).timeout
	e.pressed=false
	Input.parse_input_event(e)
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

func follow():
	var until=Time.get_ticks_msec()+12000
	while game.auto_walk and Time.get_ticks_msec()<until:
		await process_frame
	await RenderingServer.frame_post_draw
	verify(not game.auto_walk,"arrive on foot")

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await create_timer(.2).timeout
	check_panel("title")
	var baseline=game.s.duplicate(true)
	await press("fish_demo")
	check_panel("fish_ready")
	await tap(KEY_ENTER)
	check_panel("fish")
	await hold(KEY_SPACE,.14)
	verify(game.fish_keys==0 and game.fish_round.score>0,"hold and release")
	await press("fish_pause")
	check_panel("fish_pause")
	var fish_time=game.fish_round.elapsed
	await create_timer(.13).timeout
	verify(game.fish_round.elapsed==fish_time,"stopped clock")
	await tap(KEY_ESCAPE)
	check_panel("fish")
	game.fish_round.phase="watch"
	game.fish_round.left=2.0
	await click_at(502,795)
	check_panel("fish_end")
	verify(game.fish_round.result=="caught","same-frame mouse click during inspection")
	await press("fish_again")
	game.fish_round.phase="watch"
	game.fish_round.left=2.0
	await tap(KEY_SPACE)
	check_panel("fish_end")
	verify(game.fish_round.result=="caught","same-frame key tap during inspection")
	await press("fish_again")
	check_panel("fish")
	await tap(KEY_ESCAPE)
	await press("fish_leave")
	verify(game.s==baseline,"practice isolated")
	check_panel("title")
	await press("pilot")
	check_panel("pilot_start")
	await press("pilot_create")
	check_panel("creator")
	await press("auto")
	await press("depart")
	verify(game.pilot() and game.s.firm==0 and game.s.debt==22000,"pilot onboarding")
	check_panel("agenda")
	await press("close")
	await tap(KEY_J)
	check_panel("agenda")
	await tap(KEY_J)
	check_panel("")
	await tap(KEY_L)
	check_panel("")
	verify(game.hits.filter(func(h): return h[0]=="map").size()==1,"one map control")
	game.activate("eat_0")
	verify(game.s.money==720,"cannot eat remotely")
	await tap(KEY_M)
	await press("stop_9")
	await press("walk_route")
	await follow()
	check_panel("grocery")
	await press("eat_0")
	verify(game.s.money==712,"meal payment")
	await tap(KEY_J)
	check_panel("agenda")
	await tap(KEY_ENTER)
	check_panel("map")
	verify(game.destination==2,"route selected by task")
	verify(game.hits.all(func(h): return not h[0].begins_with("ride_")),"no tickets on map")
	await press("station")
	await follow()
	check_panel("station")
	await press("ride_1")
	await tap(KEY_ENTER)
	verify(game.City.at_station(game.s) and game.s.zone=="town","commute ends at business station")
	await tap(KEY_J)
	await tap(KEY_ENTER)
	await press("walk_route")
	await follow()
	verify(game.s.zone=="office","walk from station to office")
	await tap(KEY_J)
	check_panel("agenda")
	await press("follow_step")
	await create_timer(1.42).timeout
	check_panel("work")
	await press("punch")
	await press("do_fish")
	check_panel("fish_ready")
	await tap(KEY_ESCAPE)
	check_panel("work")
	await press("do_regular")
	check_panel("shift")
	var time_before=game.run.now_minute()
	await tap(KEY_ESCAPE)
	check_panel("shift_pause")
	await press("shift_abandon")
	check_panel("")
	verify(not game.s.pilot.shift and game.run.now_minute()==time_before and not game.run.gross(),"quit back to office")
	await tap(KEY_J)
	await tap(KEY_ENTER)
	await create_timer(.25).timeout
	await press("do_regular")
	check_panel("shift")
	await tap(KEY_SPACE)
	check_panel("shift_pause")
	await tap(KEY_SPACE)
	check_panel("shift")
	for part in game.s.pilot.shift.order: await press("piece"+str(part))
	var order=game.s.pilot.shift.order
	verify(game.s.pilot.shift.good==1 and game.s.pilot.shift.pick==0,"immediate next card")
	await press("piece"+str(order[0]))
	verify(game.s.pilot.shift.pick==1 and not game.s.pilot.shift.bad,"first piece of second card accepted")
	await tap(KEY_1+(order[1]+1)%5)
	verify(game.s.pilot.shift.pick==1,"retain correct first piece")
	for j in range(1,order.size()): await tap(KEY_1+order[j])
	verify(game.s.pilot.shift.good==2,"early finish ready")
	await press("shift_finish")
	check_panel("payout")
	verify(game.run.gross()==730 and game.s.done==1,"first delivery")
	await press("mission")
	check_panel("agenda")
	await press("close")
	game.s.paid=true
	game.s.done=3
	game.s.hour=14
	game.s.minute=0
	game.s.event_today=true
	game.s.speed=0
	game.s.pilot.base=95
	await tap(KEY_J)
	await press("follow_step")
	check_panel("activity")
	await press("agenda")
	check_panel("agenda")
	await press("close")
	await tap(KEY_ESCAPE)
	await press("pilot_exit")
	check_panel("title")
	verify(game.s==baseline and not game.pilot(),"pilot isolated")
	await press("office_demo")
	check_panel("brief")
	await press("close")
	check_panel("")
	# All three moving hit boxes stay attached to the right identities.
	var staff=game.run.crowd.walkers
	var origin=staff[0].feet
	var manager_moved=false
	for sample in 10:
		for i in 18: game.indoor_tick(1.0/60,Vector2.ZERO,false)
		await process_frame
		await RenderingServer.frame_post_draw
		var count=0
		for item in game.hits:
			if not item[0].begins_with("talk_"): continue
			var index=item[0].substr(5).to_int()
			verify(item[1]==staff[index].click_rect(),"moving conversation target")
			count+=1
		verify(count==3,"three coworkers available")
		if origin.distance_to(staff[0].feet)>20: manager_moved=true
	verify(manager_moved,"manager walks before interaction")
	var name_pos=staff[0].click_rect().position+Vector2(63,16)
	var motion=InputEventMouseMotion.new()
	motion.position=name_pos
	root.push_input(motion,true)
	var stopped=staff[0].feet
	for i in 24: game.indoor_tick(1.0/60,Vector2.ZERO,false)
	verify(staff[0].feet==stopped,"hover briefly holds the intended colleague")
	await click_at(name_pos.x,name_pos.y)
	check_panel("brief")
	await press("staff")
	check_panel("staff")
	await press("talk_2")
	check_panel("talk")
	await press("staff")
	await press("brief")
	await press("bid_pair")
	check_panel("office_summary")
	await press("to_work")
	check_panel("work")
	await press("do_quiz")
	await press("answer"+str(game.run.correct()))
	check_panel("feedback")
	await tap(KEY_ENTER)
	await press("talk_1")
	await press("decide1")
	check_panel("office_summary")
	verify(game.s.completed==1 and game.s.money==1420,"cooperation payout")
	await press("close")
	await tap(KEY_F)
	check_panel("staff")
	await press("to_work")
	await tap(KEY_F)
	check_panel("staff")
	await press("close")
	await tap(KEY_ESCAPE)
	await press("office_demo")
	verify(game.s.money==420 and not game.s.completed,"fresh demo")
	await press("bid_skip")
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	await press("preview_end")
	check_panel("title")
	verify(game.s==baseline,"office demo isolated")
	await press("stroll")
	check_panel("")
	var initial=game.street_camera()
	await hold(KEY_D,0.75)
	verify(game.street_camera()>initial+100 and game.s.zone=="lane","east pan")
	var moved=game.s.pos.x
	await hold(KEY_A,0.42)
	verify(game.s.pos.x<moved and game.facing_left,"turn around")
	await press("station")
	await create_timer(1.62).timeout
	check_panel("station")
	verify(game.City.at_station(game.s),"station sign")
	await press("close")
	await click_at(1040,656)
	await create_timer(0.59).timeout
	verify(absf(game.s.pos.x-1952)<2,"screen click maps to street coordinates")
	await tap(KEY_M)
	await press("stop_8")
	await press("walk_route")
	await create_timer(.4).timeout
	await tap(KEY_ESCAPE)
	check_panel("")
	verify(not game.auto_walk,"cancel navigation")
	await tap(KEY_ESCAPE)
	await press("preview_end")
	check_panel("title")
	verify(game.s==baseline,"street preview isolated")
	await press("survival")
	check_panel("today")
	verify(game.s.money==420 and game.run.schedule()[0].left==-630,"rent scenario")
	await press("act_contract")
	check_panel("activity")
	await press("accept_offer")
	check_panel("receipt")
	verify(game.s.contract.due==5 and game.s.money==770,"upfront contract")
	await tap(KEY_ENTER)
	await tap(KEY_1)
	await create_timer(0.8).timeout
	check_panel("market")
	await press("stock_24")
	await press("price_25")
	await press("trade")
	check_panel("receipt")
	verify(game.s.money==1082 and game.s.hour==20,"market covers rent")
	await press("next")
	await tap(KEY_N)
	await press("settle")
	check_panel("morning")
	verify(game.s.money==32 and not game.run.overdue(),"rent paid")
	await press("today")
	await press("act_finish")
	await press("accept_offer")
	verify(not game.s.contract and game.s.money==332,"contract balance")
	await press("next")
	await tap(KEY_B)
	await press("nights")
	check_panel("nights")
	await press("bank")
	await press("finance")
	await press("advance_pay")
	check_panel("bank")
	verify(game.s.money==1352 and game.run.accrued()==680,"salary advance")
	await press("fund")
	await press("invest_200")
	await press("freedom")
	check_panel("freedom")
	await press("fund")
	await press("redeem")
	verify(game.s.money==1352 and game.s.fund==0,"sale")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	await press("preview_end")
	check_panel("title")
	verify(game.s==baseline and not game.preview,"rent preview isolated")
	await press("preview")
	check_panel("branch")
	await press("lead")
	check_panel("promoted")
	verify(game.run.team_size()==2 and game.preview,"team lead")
	await press("jobs")
	await press("job2")
	await press("contract")
	check_panel("contract")
	var expected=game.run.package_pay(2,"dev")
	await press("sign")
	check_panel("map")
	await press("walk_route")
	await follow()
	check_panel("")
	verify(game.s.company=="yuanwan" and game.s.track=="lead" and game.run.salary()==expected and not game.s.trial,"signed offer")
	await tap(KEY_R)
	check_panel("roadmap")
	await press("skills")
	check_panel("skills")
	await press("train1")
	verify(game.s.skills.architecture==39 and game.s.trained,"course")
	await tap(KEY_ESCAPE)
	check_panel("settings")
	await press("preview")
	await press("expert")
	verify(game.s.track=="expert","expert")
	await tap(KEY_ESCAPE)
	await tap(KEY_1)
	await create_timer(1.4).timeout
	check_panel("work")
	await press("link_intro")
	await press("link_start")
	game.timer=0.01
	await create_timer(0.15).timeout
	check_panel("feedback")
	verify(game.s.challenge and not game.s.paid and game.s.hour==11,"timeout")
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	await press("preview_end")
	check_panel("title")
	verify(not game.preview and game.s==baseline,"preview preserves prior save")
	await press("begin")
	await press("skip")
	check_panel("creator")
	await click_at(581,292)
	verify(game.field.has_focus(),"name field focus")
	game.field.text="晴湾测试"
	await press("female")
	await press("mode1")
	await press("auto")
	game.draft.s.seed=11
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
	check_panel("map")
	await press("walk_route")
	await create_timer(5.0).timeout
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
	await press("link_intro")
	check_panel("link_intro")
	await press("link_start")
	check_panel("circuit")
	await press("assist")
	for i in game.board.path:
		for j in 3:
			if game.panel!="circuit" or game.board.tiles[i]==game.board.solution[i]: break
			await press("tile"+str(i))
	check_panel("feedback")
	verify(game.s.money==450 and game.run.accrued()==850 and not game.s.trial,"earned, not spendable")
	await tap(KEY_ENTER)
	if game.panel=="event": await tap(KEY_2)
	await tap(KEY_T)
	check_panel("phone")
	var stamp=game.s.minute
	await create_timer(.15).timeout
	verify(stamp==game.s.minute,"phone pause")
	var before_repay=game.s.money
	await press("bank")
	await press("repay200")
	await press("pay")
	verify(game.s.debt==8800 and game.s.money==before_repay-200,"repay")
	await tap(KEY_ESCAPE)
	await tap(KEY_N)
	check_panel("sleep")
	await press("settle")
	check_panel("morning")
	await tap(KEY_ENTER)
	check_panel("")
	verify(game.s.day==2 and game.s.zone=="lane","next morning")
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
	await press("stop_1")
	await press("walk_route")
	await follow()
	check_panel("cafe")
	await press("close")
	await tap(KEY_O)
	check_panel("today")
	await press("harbor")
	check_panel("map")
	await press("station")
	await follow()
	check_panel("station")
	var q=game.City.bus_quote(game.s,3)
	var start=game.s.minute+game.s.hour*60
	var funds=game.s.money
	verify(game.hits.all(func(h): return h[0]!="ride_0"),"no ticket to current stop")
	await press("ride_3")
	check_panel("bus")
	await create_timer(1.38).timeout
	check_panel("")
	verify(game.City.at_station(game.s) and game.s.zone=="harbor","arrive at harbor station")
	verify(game.s.money==funds-q.fare and absf(game.s.hour*60+game.s.minute-start-q.minutes)<3,"transport")
	await tap(KEY_1)
	await follow()
	check_panel("market")
	verify(game.s.zone=="harbor","harbor entrance")
	await press("close")
	await press("west")
	await create_timer(1.1).timeout
	verify(game.s.zone=="park","west through boundary")
	await tap(KEY_2)
	await create_timer(0.85).timeout
	check_panel("delivery")
	await press("act_pickup")
	await press("accept_offer")
	check_panel("receipt")
	await tap(KEY_ENTER)
	await press("east")
	await create_timer(1.2).timeout
	verify(game.s.zone=="harbor","reverse through boundary")
	print("INPUT FAILURES ",failed)
	quit(failed)
