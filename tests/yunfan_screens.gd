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
func finish_orders():
	while game.s.pilot.shift:
		var a=game.s.pilot.shift
		if game.run.exercise()=="change": game.run.hit_piece(game.run.anomaly())
		else: game.run.hit_piece(a.order[a.pick])
	game.show_panel("payout")
func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.pointer=Vector2.ZERO
	await create_timer(0.2).timeout
	await shot("y_title")
	game.activate("pilot")
	await shot("y_menu")
	game.activate("pilot_quick")
	game.activate("skip_inner")
	await shot("y_agenda")
	game.activate("close")
	game.toast_time=0
	game.s.speed=0
	await shot("y_start")
	game.open_map(2)
	await shot("y_map")
	game.City.arrive_station(game.s,0)
	game.activate("station")
	await shot("y_station")
	game.activate("ride_1")
	game.bus_clock=.54
	await shot("y_bus")
	game.activate("arrive")
	game.s.money=720
	game.s.minute=0.0
	game.toast_time=0
	game.show_panel("")
	game.City.doorstep(game.s,9)
	await shot("y_store")
	game.activate("interact")
	game.s.pos=game.Room.spot(game.s,2)
	game.activate("interact")
	await shot("y_food")
	game.run.leave_store()
	game.show_panel("")
	game.City.doorstep(game.s,game.City.CLINIC)
	await shot("y_park")
	game.activate("interact")
	await shot("y_clinic")
	game.show_panel("")
	game.activate("bag")
	game.activate("bag")
	game.activate("bike")
	await shot("y_bike")
	game.activate("bank")
	await shot("y_bank")
	game.activate("finance")
	await shot("y_finance")
	game.at_stop(2)
	game.enter_place(0)
	game.activate("punch")
	await shot("y_work")
	game.activate("do_regular")
	for id in game.s.pilot.shift.order: game.run.hit_piece(id)
	await shot("y_order2")
	game.run.hit_piece(game.s.pilot.shift.order[0])
	await shot("y_desk")
	game.activate("shift_pause")
	await shot("y_exit")
	game.activate("shift_resume")
	finish_orders()
	await shot("y_pay")
	game.activate("next")
	game.s.pilot.base=88
	game.at_stop(1)
	game.activate("do_side")
	await shot("y_cafe")
	finish_orders()
	game.activate("next")
	if game.s.pending>=0: game.activate("choice1")
	game.activate("sleep")
	await shot("y_sleep")
	game.activate("settle")
	game.activate("next")
	if game.panel=="thought": game.activate("skip_inner")
	game.at_stop(7)
	game.s.pilot.base=88
	game.activate("ask_wait")
	game.activate("wait_open")
	game.activate("stock_24")
	await shot("y_stall")
	game.activate("open_stall")
	await shot("y_serve")
	game.activate("sell_hour")
	game.activate("price_17")
	await shot("y_change")
	game.activate("sell_hour")
	if game.s.stall and not game.s.stall.stock: game.activate("restock")
	game.activate("sell_hour")
	game.activate("next")
	if game.s.pending>=0: game.activate("choice2")
	game.activate("settle")
	game.activate("next")
	game.at_stop(6)
	await shot("y_deliver")
	game.activate("route_express")
	game.activate("take_route")
	game.activate("close")
	await shot("y_waybill")
	game.at_stop(game.run.delivery_stop())
	await shot("y_drop")
	game.activate("dropoff")
	game.at_stop(game.run.delivery_stop())
	game.activate("dropoff")
	await shot("y_arrive")
	game.activate("next")
	game.s.money=2200
	game.activate("buy_bike")
	game.toast_time=0
	game.reward_time=0
	game.s.pos.x=2210
	game.walk_street(4)
	await shot("y_ride")
	# Start an independent weekend case so random work events cannot change the job or the bill.
	game.auto_walk=false
	game.run=load("res://scripts/yunfan.gd").new(8)
	game.run.begin()
	game.s=game.run.s
	game.s.merge({"day":6,"hour":11,"minute":4.0,"speed":0,"money":1,"base_pay":3070,"debt":21400,
		"energy":88,"mood":88,"level":1,"wages":3,"xp":0,"skill":26,"rep":61,"prepaid":600},true)
	game.s.period.rent=1250
	game.s.pilot.base=0
	game.s.pilot.health=72
	game.reward_time=0
	game.last_points=game.s.points
	game.City.doorstep(game.s,0)
	game.show_panel("")
	await shot("y_low")
	game.activate("mission")
	await shot("y_lowgoal")
	game.at_stop(9)
	game.s.pos=game.Room.spot(game.s,6)
	game.activate("interact")
	await shot("y_aid")
	game.activate("pilot_exit")
	quit()
