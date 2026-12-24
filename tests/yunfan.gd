extends SceneTree
const Yunfan=preload("res://scripts/yunfan.gd")
const Standard=preload("res://scripts/career.gd")
const City=preload("res://scripts/data/city.gd")
var failed=0
var count=0

func check(ok,desc):
	count+=1
	if not ok:
		if failed<25: printerr("FAIL ",desc)
		failed+=1

func fresh(seed_value=8):
	var r=Yunfan.new(seed_value)
	r.begin()
	return r

func office(r):
	r.s.zone="office"
	r.s.pos=Vector2(768,642)
	r.punch()

func answer(r):
	var a=r.s.pilot.shift
	if r.exercise()=="sequence":
		for i in a.order: check(r.hit_piece(i),"piece")
	else: check(r.hit_piece(r.anomaly()),"choice")

func finish(r,key,price=18,stock=12):
	if not r.begin_shift(key,r.correct(),stock,price):
		check(false,"failed start "+key+" on day "+str(r.s.day)+" energy "+str(r.s.energy)+" hunger "+str(r.hunger()))
		return
	var tickets=r.ticket_count()
	for i in tickets:
		answer(r)
	check(not r.s.pilot.shift and r.receipt.good==tickets,"shift finished")
	if r.s.pending>=0: r.respond(1 if r.event()[3][1]+r.s.money>=0 else 0)

func clock_and_save():
	var r=fresh()
	var s=r.s
	check(s.money==286 and s.debt==22000 and r.salary()==3650 and r.target()==3,"starting plan")
	check(not r.join_company(1,"dev") and not r.join_company(2,"finance"),"employer isolation")
	check(not Standard.new().load_state(s) and not Yunfan.new().load_state(Standard.new().s),"save isolation")
	check(r.schedule()[3].left==-574 and r.schedule()[1].left==-170,"food is not billed twice")
	r.advance(90)
	check(s.hour==9 and r.hunger()==56,"clock")
	office(r)
	check(r.begin_shift("regular"),"regular")
	answer(r)
	var a=s.pilot.shift
	check(a.round==1 and a.good==1 and a.pick==0 and r.exercise()=="sequence","instant order, same rule")
	check(r.hit_piece(a.order[0]),"first piece of second order")
	check(not r.hit_piece((a.order[1]+1)%5) and a.pick==1,"error only retries the current step")
	a.speed=0
	r.advance(1000)
	check(not r.hit_piece(a.order[1]) and a.pick==1 and not s.attended,"pause")
	var saved=Yunfan.new()
	check(saved.load_state(s) and saved.s==s,"restore partial shift")
	var active=saved.s.pilot.shift
	active.speed=1
	for j in range(1,active.order.size()): check(saved.hit_piece(active.order[j]),"continue same order")
	check(active.good==2 and not saved.s.attended,"early finish available")
	saved.commit_shift()
	check(saved.s.hour==11 and saved.s.done==1 and saved.accrued()==730 and s.hour==9,"early finish consumes full shift")
	saved.commit_shift()
	check(saved.accrued()==730 and saved.s.done==1,"one payout only")
	var legacy=s.duplicate(true)
	legacy.pilot.shift.erase("tickets")
	legacy.pilot.shift.merge({"speed":4,"round":1,"elapsed":17.0,"pick":a.order.size()+1},true)
	check(saved.load_state(legacy) and saved.s.pilot.shift.good==1 and saved.s.pilot.shift.pick==0,"upgrade old failed comparison")
	check(saved.hit_piece(saved.s.pilot.shift.order[0]),"old order is playable")
	r=fresh()
	office(r)
	r.begin_shift("regular")
	r.advance(135)
	r.commit_shift()
	check(not r.s.attended and not r.gross() and not r.s.done and r.s.pilot.shift.good==0,"can't idle for delivery")
	r.abandon_shift()
	check(r.s.hour==8 and not r.s.pilot.shift and not r.receipt,"abandon returns without rewards")
	r=fresh()
	r.advance(1439.99)
	check(r.s.hour==23,"day edge")
	r.advance(0.02)
	check(r.s.hour==24,"1440 seconds")

func buy_meal(r,stop:int,item:int) -> bool:
	if not r.enter_store(stop): return false
	var ok=false
	if item==3:
		r.s.pos=r.Room.spot(r.s,r.Room.TILL)
		ok=r.eat(3)
	else:
		var id=8 if item==1 else 0
		r.s.pos=r.Room.spot(r.s,2 if id==8 else 0)
		if r.Retail.pick(r.s,id):
			r.s.pos=r.Room.spot(r.s,r.Room.TILL)
			ok=r.Retail.checkout(r) and r.Retail.use_item(r,id)
	r.leave_store()
	return ok

func office_meal(r,item:int) -> bool:
	var stop=City.nearest_store(r.s)
	r.spend_minutes(City.quote(r.s,stop).walk)
	City.doorstep(r.s,stop)
	var bought=buy_meal(r,stop,item)
	r.spend_minutes(City.quote(r.s,City.FIRM).walk)
	office(r)
	return bought

func decisions():
	var r=fresh()
	office(r)
	check(r.bid("solo").cash==168 and r.bid("pair").cash==84,"urgent pay")
	check(r.accept_request("pair"),"accept")
	finish(r,"quiz")
	check(r.decide("1",1) and r.s.money==370 and not r.s.paid,"support only progresses project")
	finish(r,"regular")
	check(r.s.paid and r.gross()==780 and r.salary_limit()==156,"daily pay")
	check(r.draw_salary() and not r.borrow() and r.accrued()==624,"advance lock")
	r.s.hour=17
	var before_meal=r.s.money
	check(not r.eat(1) and office_meal(r,1),"lunch requires walking to shop")
	finish(r,"late")
	check(r.s.money==before_meal-22+58+8,"overtime and bonus")
	r=fresh()
	r.s.base_pay=3000
	check(r.salary_limit()==260 and r.borrow() and not r.draw_salary() and not r.borrow(),"bridge lock")
	check(r.s.period.bridge==480,"maturity")
	r=fresh()
	check(not r.eat(1) and not r.eat(0) and not r.eat(4),"no purchases at apartment door")
	City.doorstep(r.s,City.STORE)
	check(buy_meal(r,City.STORE,0) and r.s.money==278 and r.s.pilot.food_cost==8,"meal location and spending")
	r.s.money=0
	r.s.pilot.base=0
	check(buy_meal(r,City.STORE,3) and not buy_meal(r,City.STORE,3),"emergency meal")
	r.s.hour=21
	r.s.energy=5
	r.s.pilot.health=55
	r.settle()
	check(r.s.pilot.health==38 and r.s.pilot.sick,"persistent health")
	r=fresh()
	r.s.money=2200
	var before=City.quote(r.s,City.MARKET)
	check(r.buy_bike() and not r.buy_bike() and r.s.money==520,"bike")
	check(City.quote(r.s,City.MARKET).walk==ceili(before.walk/2.0),"transport")
	r=fresh()
	check(r.life_action("contract") and r.s.money==366 and r.s.contract.advance==80,"contract")
	check(not r.life_action("rush") and not r.begin_shift("side"),"one gig")
	r.settle()
	office(r)
	check(r.next_step().id=="act_finish","guide to active commission")
	var expected=r.s.money+r.s.contract.balance
	check(r.begin_shift("finish"),"start client release")
	answer(r)
	var next=r.s.pilot.shift.order
	check(r.exercise()=="sequence" and r.hit_piece(next[0]),"commission second order uses same visible sequence")
	for i in range(1,next.size()): r.hit_piece(next[i])
	r.commit_shift()
	check(not r.s.contract and r.s.money==expected+r.receipt.bonus,"commission fulfilled with correct pay")
	r.commit_shift()
	check(r.s.money==expected+r.receipt.bonus,"no double commission")
	r=fresh()
	check(not r.begin_shift("side"),"no remote cafe")
	City.doorstep(r.s,City.CAFE)
	finish(r,"side")
	check(r.s.money==354 and not r.begin_shift("rush"),"cafe")
	r=fresh()
	check(not r.begin_shift("trade",-1,12,18),"no remote stall")
	City.doorstep(r.s,City.MARKET)
	check(r.wait_for_market() and r.open_stall(12,15),"open market")
	check(r.s.money==142,"cost up front")
	while r.s.stall:
		if r.s.stall.stock==0 or r.hunger()==0: r.close_stall()
		else: check(r.sell_hour(15,0),"sell one hour")
	check(r.s.sales==1 and r.s.money<=322 and not r.open_stall(12,15),"market")
	r=fresh()
	City.doorstep(r.s,City.DELIVERY)
	var d=r.dispatch("express")
	check(r.take_delivery("express") and r.s.money==286 and not r.deliver(),"no direct delivery payout")
	City.doorstep(r.s,d.stops[0])
	check(r.deliver() and r.delivery_stop()==d.stops[1] and r.s.money==286+d.fees[0],"first customer paid")
	var copy=Yunfan.new()
	check(copy.load_state(r.s),"delivery save")
	City.doorstep(copy.s,d.stops[1])
	check(copy.deliver() and copy.s.money==286+d.pay and not copy.deliver(),"last customer")
	r.s.hour=12
	City.doorstep(r.s,d.stops[1])
	check(not r.deliver() and not r.s.courier and r.s.money==286+d.fees[0],"late courier keeps first payment")

func week(seed_value:int,route:int):
	var r=fresh(seed_value)
	var s=r.s
	var actions=0
	for day in range(1,8):
		if day<=5:
			office(r)
			if r.hunger()<45: office_meal(r,1 if s.money>=22 else (0 if s.money>=8 else 3))
			if route==1 and day==1: r.accept_request("solo")
			finish(r,"quiz")
			finish(r,"regular")
			if route==1 and day==1: finish(r,"team")
			if route>0:
				if r.hunger()<44 and (s.money>=8 or "food3" not in s.activities): office_meal(r,1 if s.money>=22 else (0 if s.money>=8 else 3))
				if day==2 and route==2: check(r.borrow(),"choose bridge instead of advance")
				if day==3 and route==1: check(r.draw_salary(),"draw earned salary")
				if route==2 and day==3: r.decide("news",1)
				if s.energy<35: r.perform("break")
				if s.pending>=0: r.respond(1 if r.event()[3][1]+r.s.money>=0 else 0)
				if route==1:
					City.doorstep(s,City.CAFE)
					finish(r,"side")
				else:
					r.spend_minutes(maxi(0,17*60-r.now_minute()))
					finish(r,"late")
			actions+=2+(2 if route==1 and day==1 else int(route>0))
		r.settle()
		if s.result=="broke":
			if seed_value==8: print("ROUTE ",route," D",s.day," bankrupt, due ",r.overdue())
			check(route==0 and s.day==4,"passive route fails at the end of D4")
			return
		check(s.day==day+1 and not s.dismissed,"day %d seed %d route %d pending %d rep %d"%( [day,seed_value,route,s.pending,s.rep] ))
		if day==4:
			if seed_value==8: print("ROUTE ",route," D4 cash ",s.money," due ",r.overdue())
			if route==0: check(r.overdue()>1000,"wages alone leave rent gap")
			if route==1: check(r.overdue()==0,"project and gigs cover rent")
	check(route!=0,"no waiting out rent")
	check(s.unread and s.closed==1 and not r.overdue(),"first payday resolves")
	check(s.debt==21250 and not r.can_batch(),"still in debt after one month")
	if seed_value==8: print("ROUTE ",route," D7 cash ",s.money," debt ",s.debt," shifts ",actions)

func goals_and_needs():
	var r=fresh()
	check(r.next_step().id=="commute","guide to Yunfan")
	r.s.zone="office"
	check(r.next_step().id=="work" and not r.s.clocked,"guide to punch")
	office(r)
	check(r.next_step().id=="work" and r.next_step().title.contains("0 / 3"),"track delivery")
	var cost=r.action("regular")[3]
	r.s.pilot.base=18
	check(r.action("regular")[3]==cost-9 and r.next_step().id=="work","low food need not replace job")
	r.s.pilot.base=0
	check(r.next_step().id=="supply" and not r.eat(0),"blocked work suggests route only")
	r.s.pilot.base=65
	check(r.action("regular")[3]==cost+4,"satiated discount")
	r.s.energy=29
	r.s.mood=34
	check(r.next_step().id=="work" and r.order_count(180)==5 and r.morale_bonus()==-3,"tired and low morale")
	r.perform("break")
	check(r.s.energy==47 and r.s.mood==49 and r.order_count(180)==4 and r.reason("break")!="","free rest once")
	r.s.mood=75
	check(r.morale_bonus()==4,"inspired")
	r.s.event_today=true
	finish(r,"regular")
	check(r.receipt.morale==4 and r.receipt.food==-14 and r.s.done==1,"work settles status and delivery")
	r=fresh()
	City.doorstep(r.s,City.MARKET)
	check(not r.begin_shift("trade",-1,12,18) and not r.open_stall(12,15),"before opening")
	check(r.s.hour==8 and r.s.money==286 and not r.gig_used(),"cancel before opening without time jump")
	check(r.wait_for_market() and r.open_stall(12,15) and r.close_stall(),"return unopened goods")
	check(r.s.hour==17 and r.s.money==286 and r.s.expense==0 and r.s.income==0 and not r.gig_used(),"waiting separate from expense")
	r=fresh()
	office(r)
	r.s.event_today=true
	finish(r,"regular")
	finish(r,"quiz")
	check(r.s.paid and r.next_step().id=="sidejob","follow up after daily quota")
	r.s.day=6
	check(r.next_step().id!="work","no office quota on weekend")
	r.s.firm=-1
	check(r.next_step().id=="jobs","re-employment")

func local_services():
	for i in 4:
		var r=fresh()
		r.s.money=1
		r.s.day=6
		r.s.hour=11
		r.s.minute=4.0
		r.s.pilot.health=72
		r.s.pilot.base=0
		r.s.prepaid=600
		r.s.period.rent=1250
		r.s.base_pay=3070
		check(r.next_step().id=="finance" and r.next_step().title.contains("227"),"cash gap outranks food reminder")
		City.arrive_station(r.s,i)
		check(not r.eat(3) and r.s.money==1 and r.hunger()==0,"no aid at bus pole")
		var destination=City.nearest_store(r.s)
		var walk=City.quote(r.s,destination)
		check(walk.walk_ok and destination==[9,10,11,11][i],"walk from station to district store")
		r.spend_minutes(walk.walk)
		City.doorstep(r.s,destination)
		check(buy_meal(r,destination,3) and r.hunger()==52 and r.s.money==1,"low cash rescue")
		check(not r.eat(3) and not r.eat(4),"aid once and no medical services at shop")
		r.s.money=200
		City.doorstep(r.s,City.CLINIC)
		check(not r.eat(0) and r.eat(4) and r.s.pilot.health>72 and not r.eat(4),"clinic location and limit")
		for shop in City.SHOPS:
			City.doorstep(r.s,shop)
			check(not r.eat(0) and r.enter_store(shop),"walk into physical shop")
			r.leave_store()
			r.s.pos.x+=111
			check(not r.enter_store(shop),"shop range")
			r.s.zone="home"
			check(not r.eat(0) and not r.eat(3),"indoor overlap ignored")

func integration():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var prefix="user://qa-yunfan-%d"%Time.get_ticks_usec()
	game.pilot_save=prefix+".pilot"
	game.save_path=prefix+".main"
	game.sound=false
	game.testing=false
	var baseline=game.s.duplicate(true)
	game.activate("pilot")
	game.activate("pilot_quick")
	game.activate("skip_inner")
	game.activate("close")
	game.at_stop(2)
	game.enter_place(0)
	game.activate("punch")
	game.activate("do_regular")
	answer(game.run)
	game.activate("shift_pause")
	var copy=game.s.duplicate(true)
	game.activate("shift_exit")
	check(game.s==baseline and not FileAccess.file_exists(game.save_path),"standard save untouched")
	game.activate("pilot")
	game.activate("pilot_resume")
	check(game.panel=="shift_pause" and game.s==copy,"resume paused shift from disk")
	game.activate("shift_resume")
	answer(game.run)
	game.activate("shift_finish")
	check(game.panel=="payout" and game.run.gross()==730,"restored wages")
	game.activate("next")
	game.activate("pilot_exit")
	game.activate("pilot")
	game.activate("pilot_resume")
	check(game.s.done==1 and game.run.gross()==730 and not game.s.pilot.shift,"no duplicate wages on reload")
	game.activate("pilot_exit")
	var bad=FileAccess.open(game.pilot_save,FileAccess.WRITE)
	bad.store_var("invalid")
	bad.close()
	game.activate("pilot")
	check(game.pilot_backup and game.candidate!=null,"backup after invalid pilot")
	game.activate("pilot_back")
	for suffix in [".pilot",".pilot.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+suffix))
	game.testing=true
	game.queue_free()

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func start():
	integration()
	await process_frame
	clock_and_save()
	goals_and_needs()
	local_services()
	decisions()
	for seed_value in range(1,25):
		for route in 3: week(seed_value,route)
	print("YUNFAN CHECKS ",count," FAILURES ",failed)
	quit(1 if failed else 0)
