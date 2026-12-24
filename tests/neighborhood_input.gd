extends SceneTree
# Rendered mouse & keyboard smoke test. The save paths below are private to this run.
const City=preload("res://scripts/data/city.gd")
var game
var bad=0
var count=0
var prefix="user://test-neighbors-%d"%Time.get_ticks_usec()

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func make_game():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound=false
	game.music=false
	game.save_path=prefix+".main"
	game.pilot_save=prefix+".pilot"
	game.testing=false

func verify(ok,label):
	count+=1
	if not ok:
		bad+=1
		if bad<14: printerr("FAIL ",label," / ",game.panel," ",game.run.time_label())

func refresh():
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func mouse(pos,pressed):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=pos
	e.pressed=pressed
	root.push_input(e,true)

func click(id):
	for h in game.hits:
		if h[0]==id:
			mouse(h[1].get_center(),true)
			mouse(h[1].get_center(),false)
			await refresh()
			return true
	verify(false,"missing "+id)
	return false

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await refresh()

func go(stop):
	if game.panel!="map": await click("map")
	await click("stop_"+str(stop))
	await click("walk_route")
	for tick in 500:
		if not game.auto_walk: break
		game._process(.08)
	await refresh()
	verify(City.at_place(game.s,stop) and game.panel=="venue","entrance "+str(stop))

func begin(k):
	await click("invite_"+k)
	verify(game.panel=="invite","offer "+k)
	await key(KEY_ENTER)
	verify(game.panel=="play_room" and game.s.venue_game.key==k,"activity "+k)
	return game.panel=="play_room"

func resume_disk():
	var state=game.s.duplicate(true)
	game.persist()
	verify(game.saved_ok,"test save")
	game.free()
	make_game()
	await refresh()
	await click("pilot")
	await click("pilot_resume")
	verify(game.s==state and game.panel=="play_room","resume "+state.venue_game.key)
	return game.panel=="play_room"

func run_ui():
	await refresh()
	await click("pilot")
	await click("pilot_quick")
	await click("thought_next")
	verify(game.panel=="thought" and game.thought_index==1,"dialogue progression")
	await key(KEY_ESCAPE)
	await click("close")
	game.s.speed=0
	for sound in ["wood","dish","paper","clack","drop"]:
		verify(game.tunes[sound] is AudioStreamWAV and game.tunes[sound].get_length()>.1,"loaded "+sound)
	game.s.seed=8
	game.s.retail.bag={0:1,1:1,2:1,5:1,7:1,11:1,14:1}
	await go(City.TICKET)
	await click("npc_chat")
	await click("choose_1")
	await key(KEY_ENTER)
	await click("npc_gift")
	await click("gift_page")
	await click("gift_14")
	verify(game.s.friends[4]==4 and not game.s.retail.bag.has(14),"gift from second page")
	await key(KEY_ENTER)
	await click("npc_bio")
	await key(KEY_ESCAPE)
	if not await begin("scratch"): return
	mouse(Vector2(432,345),true)
	mouse(Vector2(432,345),false)
	verify(game.s.venue_game.scraped.count(true)>0,"rub off one spot")
	if not await resume_disk(): return
	var charged=game.s.money
	var expected=game.s.venue_game.prize
	mouse(Vector2(435,311),true)
	for cell in 6:
		for row in 3:
			for col in 5:
				var e=InputEventMouseMotion.new()
				e.position=game.scratch_area(cell).position+Vector2(18+50*col,18+44*row)
				e.button_mask=MOUSE_BUTTON_MASK_LEFT
				root.push_input(e,true)
	mouse(Vector2(922,512),false)
	await refresh()
	verify(game.s.venue_game.done and game.s.money==charged+expected,"drag to reveal")
	if not await resume_disk(): return
	await key(KEY_ENTER)
	verify(not game.s.venue_game and game.s.money==charged+expected,"already paid")
	await click("venue_exit")
	await key(KEY_T)
	await click("neighbors")
	await click("recall")
	verify(game.panel=="memory_page","remember branch")
	await key(KEY_ESCAPE)
	await click("meet_1")
	await click("contact_map")
	await go(City.CLUB)
	await click("ask_open")
	await click("wait_venue")
	verify(game.run.now_minute()==600,"open precisely at ten")
	if not await begin("cards"): return
	await key(KEY_2)
	verify(game.panel=="play_room" and game.s.venue_game.done,"number key stands, no accidental exit")
	await key(KEY_ENTER)
	if not await begin("chess"): return
	await click("stone_60")
	verify(game.s.venue_game.moves==1 and game.stone_reply>0,"board clicks")
	game._process(.25)
	verify(game.stone_reply==0.0 and game.s.venue_game.grid.count(2)==1,"opponent response")
	await key(KEY_ESCAPE)
	await click("stay_game")
	await key(KEY_ESCAPE)
	await click("abandon_game")
	await click("exit_game")
	if not await begin("pool"): return
	await click("power_100")
	mouse(Vector2(755,322),true)
	mouse(Vector2(755,322),false)
	await key(KEY_SPACE)
	for i in 10: game._process(.023)
	verify(game.s.venue_game.shots==1 and game.s.venue_game.moving,"aim and shoot")
	if not await resume_disk(): return
	for i in 200: game._process(.04)
	await refresh()
	verify(not game.s.venue_game.moving,"shot settles")
	await key(KEY_ESCAPE)
	await click("abandon_game")
	await key(KEY_ENTER)
	if not await begin("slots"): return
	game._process(2.4)
	await refresh()
	verify(game.s.venue_game.done,"reels finish without input")
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	await key(KEY_T)
	await click("sidejob")
	await click("food_job")
	verify(game.panel=="map" and game.destination==City.DINER,"job directions")
	await go(City.DINER)
	if not await begin("cook"): return
	await key(KEY_1)
	await key(KEY_SPACE)
	if not await resume_disk(): return
	var g=game.s.venue_game
	for i in 10:
		for j in 3:
			if g.tray[j]>=0 and g.boil[j]==2+g.tray[j]: await click("pot_"+str(j))
			if g.done: break
			if g.loaded<5 and g.tray[j]<0: await click("pot_"+str(j))
		if g.done: break
		await click("stir")
	verify(g.done and g.score==5 and g.pay==35,"three pot kitchen")
	await key(KEY_ENTER)
	await click("venue_exit")
	await go(City.GARDEN)
	if not await begin("collect"): return
	await click("found_0")
	if not await resume_disk(): return
	for j in [1,3,4,6,7]: await click("found_"+str(j))
	verify(game.s.venue_game.done and game.s.venue_game.pay==6,"collect all")
	await key(KEY_ENTER)
	if not await begin("walk"): return
	await click("park_0")
	await key(KEY_ENTER)
	await click("invite_camp")
	await click("bank")
	await key(KEY_ESCAPE)
	verify(game.s.outside and game.panel=="sleep","bill preview returns to bench")
	await key(KEY_ESCAPE)
	verify(not game.s.outside and game.panel=="venue","cancel sleeping at park")
	await click("invite_camp")
	var rent_free=game.s.money
	var rest=game.run.rest_effect()
	await click("settle")
	verify(game.s.park_count==1 and game.s.day==2 and game.s.money==rent_free and game.s.energy==rest.energy and game.s.mood==rest.mood,"sleep quote")
	await click("mission")
	verify(game.panel=="thought" and game.thought_scene=="park_done","wake-up inner monologue")
	await key(KEY_ENTER)
	verify(game.panel=="agenda","wake-up agenda")
	await key(KEY_ESCAPE)
	game.s.hour=16
	game.s.pilot.base=131
	game.s.energy=57
	await key(KEY_T)
	await click("sidejob")
	await click("bar_job")
	verify(game.panel=="map" and game.destination==City.BAR,"bar directions")
	await go(City.BAR)
	await click("ask_open")
	await click("wait_venue")
	if not await begin("mix"): return
	g=game.s.venue_game
	for n in 5:
		await key(KEY_1+g.orders[n])
		for j in 40:
			if game.Venue.pour(g)>=g.marks[n]: break
			game._process(.08)
		await key(KEY_SPACE)
	verify(g.done and g.pay==50 and g.score==5,"five drinks")
	await key(KEY_ENTER)
	await key(KEY_ESCAPE)
	game.s.money=3000
	await click("housing")
	await click("lease")
	await click("house_yes")
	verify(game.panel=="thought" and game.s.lease_end==8 and game.s.money==2580,"lease with confirmation")
	await key(KEY_ESCAPE)
	game.s.hour=23
	game.s.minute=59.97
	game.s.speed=1
	game._process(.1)
	await refresh()
	verify(game.panel=="sleep" and game.s.hour==24,"stop at midnight")
	await key(KEY_ESCAPE)
	verify(game.panel=="sleep","no free time past midnight")

func start():
	make_game()
	await run_ui()
	game.free()
	for suffix in [".main",".main.bak",".pilot",".pilot.bak"]:
		var path=ProjectSettings.globalize_path(prefix+suffix)
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("VENUE INPUT CHECKS ",count," FAILURES ",bad)
	quit(1 if bad or count<37 else 0)
