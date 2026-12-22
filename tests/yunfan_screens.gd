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
	await shot("y_agenda")
	game.activate("close")
	game.toast_time=0
	game.s.speed=0
	await shot("y_start")
	game.activate("food")
	await shot("y_food")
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
	game.at_stop(7)
	game.s.pilot.base=88
	await shot("y_stall")
	game.activate("trade")
	await shot("y_serve")
	for id in game.s.pilot.shift.order: game.run.hit_piece(id)
	await shot("y_change")
	finish_orders()
	game.activate("next")
	game.activate("settle")
	game.activate("next")
	game.at_stop(6)
	await shot("y_deliver")
	game.activate("act_express")
	game.activate("accept_offer")
	game.activate("close")
	await shot("y_waybill")
	game.at_stop(5)
	await shot("y_drop")
	game.activate("dropoff")
	game.at_stop(3)
	game.activate("dropoff")
	await shot("y_arrive")
	game.s.money=2200
	game.activate("buy_bike")
	game.toast_time=0
	game.reward_time=0
	game.s.pos.x=2210
	game.walk_street(4)
	await shot("y_ride")
	game.activate("pilot_exit")
	quit()
