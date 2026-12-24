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
	game.activate("office_demo")
	await shot("brief")
	game.activate("staff")
	await shot("staff")
	game.activate("close")
	await shot("department")
	game.activate("talk_1")
	await shot("colleague")
	game.activate("brief")
	game.activate("bid_pair")
	await shot("order")
	game.activate("to_work")
	game.resolve_action("quiz",game.run.correct())
	game.activate("next")
	game.resolve_action("regular")
	game.activate("staff")
	await shot("midday")
	game.activate("talk_news")
	await shot("news")
	game.activate("decide1")
	game.activate("staff")
	await shot("promised")
	game.activate("talk_1")
	game.activate("decide1")
	await shot("delivered")
	game.s.hour=17
	game.activate("staff")
	game.activate("talk_late")
	await shot("late")
	game.activate("decide1")
	game.activate("close")
	if not game.run.review_block(): game.activate("promote")
	game.activate("settle")
	await shot("next_morning")
	game.s.zone="office"
	game.s.pos=Vector2(727,625)
	game.activate("punch")
	game.resolve_action("quiz",game.run.correct())
	if game.s.pending>=0: game.activate("choice1")
	game.activate("settle")
	await shot("rent_paid")
	game.activate("preview_end")
	game.activate("preview")
	game.activate("lead")
	game.activate("brief")
	game.activate("bid_solo")
	game.activate("staff")
	await shot("leaders")
	game.activate("talk_desk")
	await shot("delegate")
	game.activate("preview_end")
	game.activate("stroll")
	await shot("stroll")
	game.toast_time=0.0
	game.s.hour=16
	game.s.minute=25
	game.s.speed=0
	game.walk_street(8)
	for j in 220: game._process(1.0/60.0)
	await shot("crossing")
	for j in 315: game._process(1.0/60.0)
	await shot("heading_east")
	game.activate("preview_end")
	game.activate("survival")
	await shot("rent")
	game.activate("close")
	await shot("harbor")
	game.at_stop(6)
	await shot("delivery")
	game.activate("route_pickup")
	await shot("activity")
	game.activate("take_route")
	game.at_stop(game.run.delivery_stop())
	game.activate("dropoff")
	await shot("receipt")
	game.at_stop(7)
	game.activate("ask_wait")
	game.activate("wait_open")
	await shot("market")
	game.activate("open_stall")
	for i in 3:
		if game.s.stall:
			if game.s.stall.stock: game.activate("sell_hour")
			else:
				game.activate("wrap_up")
				game.activate("finish_stall")
	await shot("sale")
	for p in ["bank","finance","fund","freedom"]:
		game.show_panel(p)
		await shot("challenge_"+p)
	game.activate("survival")
	game.activate("act_contract")
	game.activate("accept_offer")
	game.show_panel("market")
	game.activate("open_stall")
	game.activate("method_1")
	for i in 3: game.activate("sell_hour")
	game.activate("next")
	if game.s.pending>=0: game.activate("choice2")
	await shot("deadline")
	game.show_panel("sleep")
	game.activate("settle")
	await shot("rent_result")
	game.show_panel("nights")
	await shot("nights")
	game.activate("preview_end")
	game.activate("begin")
	game.draft.s.seed=11
	await shot("story")
	game.activate("skip")
	game.activate("auto")
	await shot("creator")
	game.activate("depart")
	game.activate("skip_inner")
	await shot("welcome")
	game.activate("close")
	await shot("lane")
	game.s.speed=0
	for index in 4:
		game.s.zone=game.City.ZONES[index]
		game.s.pos=Vector2(game.City.WIDTH[index]/2.0,game.City.FEET[index])
		await shot("street"+str(index))
		game.s.hour=19
		await shot("dusk"+str(index))
		game.s.hour=8
	game.City.doorstep(game.s,1)
	await shot("east")
	game.City.doorstep(game.s,2)
	await shot("town")
	game.City.doorstep(game.s,0)
	game.open_map(7)
	await shot("transit")
	game.City.arrive_station(game.s,0)
	game.activate("station")
	game.activate("ride_3")
	game.bus_clock=0.57
	await shot("bus")
	game.activate("arrive")
	game.activate("close")
	game.City.doorstep(game.s,0)
	game.s.hour=8
	game.s.minute=0
	game.s.money=850
	game.s.speed=1
	game.activate("today")
	await shot("today")
	game.activate("phone")
	await shot("phone")
	game.activate("jobs")
	await shot("jobs")
	game.activate("job0")
	await shot("offer")
	game.activate("interview")
	game.activate("reply0")
	await shot("commute")
	game.activate("walk_route")
	for t in 360:
		if not game.auto_walk: break
		game._process(1.0/60.0)
	game.toast_time=0
	await shot("office")
	game.enter_place(0)
	await shot("clockin")
	game.activate("punch")
	await shot("work")
	game.activate("link_intro")
	await shot("intro")
	game.activate("link_start")
	game.activate("assist")
	await shot("circuit")
	for i in game.board.path:
		for j in 3:
			if game.panel!="circuit" or game.board.tiles[i]==game.board.solution[i]: break
			game.activate("tile"+str(i))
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
	game.s.level=3
	game.s.xp=214
	game.s.rep=89
	game.s.skill=38
	game.s.skills={"coding":57,"architecture":29,"team":14}
	game.reward_time=0
	game.s.rank=4
	game.s.zone="office"
	game.s.pos=Vector2(706,628)
	game.s.headhunt={"company":"yuanwan","until":12}
	game.s.clocked=true
	for panel in ["","profile","roadmap","skills","meeting","jobs"]:
		game.show_panel(panel)
		await shot(panel if panel else "studio")
	game.activate("job2")
	game.activate("contract")
	await shot("contract")
	game.show_panel("meeting")
	game.activate("promote")
	await shot("branch")
	game.activate("lead")
	await shot("promoted")
	game.show_panel("")
	game.show_panel("switch_info")
	await shot("switch")
	game.show_panel("")
	game.s.hour=19
	await shot("evening")
	game.preview_branch()
	game.activate("expert")
	game.activate("close")
	game.reward_time=0
	await shot("preview")
	game.s.money=15000
	game.show_panel("today")
	game.activate("act_contract")
	game.activate("act_tender")
	await shot("tender")
	game.s.level=7
	game.run.record_ending()
	game.show_panel("ending")
	await shot("legend")
	quit()
