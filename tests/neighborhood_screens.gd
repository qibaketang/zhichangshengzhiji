extends SceneTree
const City=preload("res://scripts/data/city.gd")
var g
func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func snap(label:String):
	g.toast_time=0
	g.fade=0
	g.pointer=Vector2(-100,-100)
	g.speech_time=10
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/n_"+label+".png")
	print(label," ",g.run.time_label()," ",g.panel," ",g.s.money)

func start():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.activate("pilot")
	await snap("start")
	g.activate("pilot_quick")
	await snap("intro")
	g.activate("skip_inner")
	g.activate("close")
	g.s.speed=0
	g.s.seed=11
	await snap("hud")
	g.activate("sidejob")
	await snap("jobs")
	g.activate("map")
	await snap("map")
	g.at_stop(City.HOME)
	await snap("room")
	g.activate("sleep")
	await snap("sleep")
	g.activate("housing")
	await snap("housing")
	g.s.money=640
	g.activate("lease")
	await snap("sign")
	g.activate("close")
	g.activate("close")
	g.activate("close")
	g.s.retail.bag={0:2,1:1,3:1,4:1,5:1,7:1,12:1}
	for i in 5:
		var stop=City.GARDEN+i
		g.s.hour=18 if i==2 else 14
		g.s.side=false
		g.s.pilot.base=101
		g.s.energy=94
		g.s.activities.clear()
		g.at_stop(stop)
		await snap("host"+str(i))
		g.activate("npc_chat")
		await snap("chat"+str(i))
		g.activate("choose_0")
		if i==1: await snap("reply")
		g.activate("to_host")
		g.activate("npc_gift")
		if not i:
			await snap("gifts")
			g.activate("gift_7")
			await snap("gifted")
		g.activate("to_host")
		g.activate("venue_exit")
		await snap("outside"+str(i))
		g.at_stop(stop)
		for key in g.Venue.ACTIONS[i]:
			g.s.hour=18 if i==2 else 14
			g.s.pilot.base=97
			g.activate("invite_"+key)
			if key=="camp":
				await snap("camp")
				g.activate("close")
				g.at_stop(stop)
				continue
			if key=="cook": await snap("prompt")
			g.activate("venue_begin")
			if key=="chess":
				g.activate("stone_60")
				g.activate("stone_72")
				g._process(.25)
			if key=="cook":
				g.activate("pot_0")
				g.activate("stir")
				g.activate("pot_1")
				g.activate("stir")
			if key=="mix":
				g.activate("flavor_2")
				g._process(.1)
				g.s.venue_game.elapsed=1.4
			await snap(key)
			if key=="cards":
				g.activate("stand")
				await snap("match")
			if key=="scratch":
				g.activate("reveal")
				await snap("reveal")
			g.activate("exit_game")
			if g.panel=="leave_game": g.activate("abandon_game")
			if g.panel=="play_room": g.activate("exit_game")
	g.activate("venue_exit")
	g.activate("phone")
	await snap("phone")
	g.activate("neighbors")
	await snap("neighbors")
	g.s.chapters[4]=3
	g.s.friends[4]=7
	g.activate("recall")
	await snap("comic")
	quit()
