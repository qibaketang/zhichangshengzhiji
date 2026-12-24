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
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/jobs_"+label+".png")
	print(label," ",g.run.time_label()," ",g.panel," ",g.s.money)

func walk():
	g.activate("walk_route")
	for frame in 1600:
		if not g.auto_walk: break
		g._process(1.0/40)

func start():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.activate("pilot")
	g.activate("pilot_quick")
	g.activate("skip_inner")
	g.activate("close")
	g.s.speed=0
	g.s.seed=11
	g.s.hour=15
	g.s.paid=true
	g.s.clocked=true
	g.s.pilot.base=118
	g.activate("sidejob")
	await snap("hall")
	g.activate("dispatch_map")
	walk()
	await snap("station")
	g.activate("route_express")
	await snap("confirm")
	g.activate("take_route")
	await snap("map")
	walk()
	await snap("handoff")
	g.activate("close")
	await snap("street")
	g.activate("mission")
	g.activate("add_stop")
	await snap("paid")
	g.activate("guide_order")
	walk()
	await snap("extra")
	g.activate("dropoff")
	g.activate("guide_order")
	walk()
	await snap("help")
	g.activate("help_dropoff")
	await snap("done")
	g.activate("next")
	g.s.activities.clear()
	g.s.day+=1
	g.s.side=false
	g.s.money=410
	g.s.seed=12
	g.s.hour=15
	g.s.minute=0.0
	g.activate("harbor")
	walk()
	await snap("early")
	g.activate("ask_wait")
	await snap("wait")
	g.activate("wait_open")
	g.activate("stock_24")
	await snap("plan")
	g.activate("open_stall")
	await snap("counter")
	g.activate("method_1")
	g.activate("sell_hour")
	g.activate("price_17")
	await snap("round2")
	g.activate("sell_hour")
	g.activate("restock")
	g.activate("method_2")
	await snap("round3")
	g.activate("sell_hour")
	await snap("results")
	g.activate("next")
	if g.panel=="event": g.activate("choice2")
	g.activate("sleep")
	g.activate("settle")
	g.activate("next")
	g.activate("today")
	await snap("today")
	g.activate("act_rush")
	await snap("rush")
	g.activate("offer_venue")
	walk()
	await snap("local")
	g.activate("take_relief")
	await snap("relief")
	g.activate("next")
	if g.panel=="event": g.activate("choice2")
	g.s.pending=10
	g.City.doorstep(g.s,City.CAFE)
	g.required_panel()
	await snap("event")
	g.activate("choice0")
	g.s.office.bonds[0][0]=3
	g.s.hour=14
	g.s.day=3
	g.s.zone="office"
	g.s.clocked=true
	g.s.attended=true
	g.activate("talk_news")
	await snap("loyalty")
	g.s.day=4
	g.s.seed=9
	g.s.activities.clear()
	g.s.pilot.base=96
	g.s.hour=12
	g.s.minute=0.0
	g.City.doorstep(g.s,City.DELIVERY)
	g.show_panel("")
	await snap("rain")
	g.activate("act_rush")
	await snap("rain_job")
	g.s.mood=50
	g.s.day=5
	g.s.hour=8
	g.s.event_today=false
	g.s.contract={"title":"排查漏单记录","advance":80,"balance":105,"due":5}
	g.activate("sidejob")
	await snap("risk")
	g.City.doorstep(g.s,City.MARKET)
	g.s.pilot.base=49
	g.show_panel("market")
	await snap("hungry")
	g.s.pilot.base=74
	g.activate("ask_wait")
	await snap("hungry_wait")
	quit()
