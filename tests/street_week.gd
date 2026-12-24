extends SceneTree

const City=preload("res://scripts/data/city.gd")
const Yunfan=preload("res://scripts/yunfan.gd")
var game
var failures=0
var checks=0
var seed_number=0
var strategy=""
var visits=0
var meals=0
var handled=0
var orders=0
var stalls=0

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func check(ok,what):
	checks+=1
	if not ok:
		if failures<12: printerr("FAIL seed ",seed_number," ",strategy," D",game.s.day," ",game.run.time_label()," ",game.panel," ",what)
		failures+=1
	return ok

func follow():
	for frame in 450:
		if not game.auto_walk: break
		game._process(0.08)
	check(not game.auto_walk,"arrive")

func go(stop:int):
	var q=City.quote(game.s,stop)
	var start_at=game.run.now_minute()
	game.open_map(stop)
	game.activate("walk_route")
	follow()
	check(game.run.now_minute()-start_at==q.walk,"quote for "+City.STOPS[stop][0])
	check(City.district(game.s)==City.STOPS[stop][2],"district")
	visits+=1

func resolve():
	if game.panel in ["receipt","market_done","delivery_done","payout","office_summary"]: game.activate("next")
	if game.panel=="event":
		handled+=1
		game.activate("choice1")
	check(game.s.pending<0,"resolve event")

func work(key:String):
	var r=game.run
	var s=r.s
	if not check(r.begin_shift(key,r.correct()),"shift "+key+" "+r.reason(key)+" energy "+str(s.energy)+" food "+str(r.hunger())): return false
	for turn in 10:
		if not s.pilot.shift: break
		for id in s.pilot.shift.order: r.hit_piece(id)
	check(not s.pilot.shift,"shift completed")
	game.show_panel("payout")
	resolve()
	return true

func eat():
	var r=game.run
	var s=r.s
	var stop=City.nearest_store(s)
	go(stop)
	if not check(s.zone=="store","reach shop"): return false
	var item=8 if s.money>=22 else 0
	var start_money=s.money
	var start_food=r.hunger()
	if s.money>=8:
		game.activate("go2" if item==8 else "go0")
		follow()
		if not check(game.panel=="shelf","reach shelf"): return false
		game.activate("pick_"+str(item))
		var total=r.Retail.total(s)
		game.activate("to_till")
		follow()
		game.activate("store_pay")
		check(game.panel=="shop_paid" and s.money==start_money-total and total>0,"checkout")
		game.activate("bag")
		game.activate("consume_"+str(item))
	else:
		game.activate("go"+str(r.Room.TILL))
		follow()
		game.activate("eat_3")
	if not check(r.hunger()>start_food,"ate meal"): return false
	meals+=1
	game.activate("go"+str(r.Room.EXIT))
	follow()
	return check(City.at_place(s,stop),"leave store")

func courier():
	var r=game.run
	var s=r.s
	go(City.DELIVERY)
	if not check(game.panel=="delivery","station"): return
	var id="express" if not r.dispatch_block(r.dispatch("express")) else "pickup"
	var d=r.dispatch(id)
	if not check(not r.dispatch_block(d),"eligible "+r.dispatch_block(d)): return
	game.activate("route_"+id)
	game.activate("take_route")
	var start_money=s.money
	var start_time=r.now_minute()
	for i in d.stops.size():
		check(game.panel=="map" and game.destination==d.stops[i],"target pinned")
		game.activate("walk_route")
		follow()
		check(game.panel=="handoff","customer at door")
		var extra=not r.handoff_block(true)
		game.activate("help_dropoff" if extra else "dropoff")
		check(game.panel=="delivery_done","receipt at each stop")
		if s.courier: game.activate("guide_order")
		else:
			check(s.money-start_money==d.pay+(d.tip if extra else 0),"total fare")
			check(r.now_minute()-start_time==d.duration-4+(7 if extra else 0),"delivery elapsed")
			resolve()
	orders+=1

func market():
	var r=game.run
	var s=r.s
	go(City.MARKET)
	if not check(game.panel=="market","market location"): return
	if s.hour<17:
		game.activate("ask_wait")
		game.activate("wait_open")
	var target=12 if r.scene_index()==2 or s.money<288 else 24
	var capital=s.money
	game.activate("stock_"+str(target))
	game.activate("price_15")
	game.activate("open_stall")
	if not check(game.panel=="stall","open stall "+r.trading_block(target)): return
	for i in 3:
		if not s.stall: break
		var a=s.stall
		if r.can_eat_skewer() and r.hunger_at(r.now_minute()+60*(a.limit-i))<10: game.activate("eat_skewer")
		var reserve=6*(a.limit-i-1)
		var can_call=s.energy>=10+reserve
		var price=17 if r.round_forecast(17,1).low>=mini(6,a.stock) else 15
		var method=1 if can_call else 0
		var f=r.round_forecast(price,method)
		game.activate("price_"+str(price))
		if i>0 and a.stock+5<=mini(f.low,f.cap) and s.money>=84: game.activate("restock")
		if r.sale_block(price,method,game.restock):
			game.activate("wrap_up")
			game.activate("finish_stall")
			break
		game.activate("method_"+str(method))
		game.activate("sell_hour")
	check(not s.stall and game.panel=="market_done","close at end")
	if not r.job_receipt.has("cost"): return
	check(s.money==capital+r.job_receipt.revenue-r.job_receipt.cost,"proceeds")
	resolve()
	stalls+=1

func week():
	var r=Yunfan.new(seed_number)
	r.begin()
	game.run=r
	game.s=r.s
	var s=game.s
	game.started=true
	s.speed=0
	game.required_panel()
	for day in range(1,8):
		if not check(s.day==day and not s.result,"new day"): return false
		if day<=5:
			go(City.FIRM)
			if not check(s.zone=="office","office"): return false
			game.activate("go0")
			follow()
			game.activate("punch")
			check(s.clocked and s.hour<11,"clock on time")
			if day==1: check(r.accept_request("solo"),"one monthly office request")
			if r.hunger()<50:
				if not eat(): return false
				go(City.FIRM)
			if not work("quiz") or not work("regular"): return false
			if day==1 and not work("team"): return false
			check(s.paid,"quota reached")
			if day==2: check(s.completed==1,"project paid")
			if day==3: check(r.draw_salary(),"advance")
			if s.energy<40 or s.mood<40:
				r.perform("break")
				game.required_panel()
				resolve()
		if day<7:
			if r.hunger()<36 and (s.money>=8 or "food3" not in s.activities):
				if not eat(): return false
			if strategy=="market" and s.money>=144 and s.energy>=18 and r.street_offer(City.MARKET).why=="":
				market()
			else:
				courier()
				if s.energy>=30 and r.hunger()>14 and not r.street_offer(City.DELIVERY).why: courier()
			check(r.gig_used() and s.pilot.today_extra!=0,"one side job")
			check(not r.begin_shift("side"),"daily slot consumed")
		if seed_number==1:
			print(strategy," D",day," ",r.time_label()," cash ",s.money," extras ",s.pilot.today_extra," energy ",s.energy," satiety ",r.hunger()," unpaid ",r.overdue())
		if r.overdue() and s.money>=r.overdue(): r.repay(r.overdue())
		var copy=Yunfan.new()
		check(copy.load_state(s) and copy.s==s,"night save")
		if day==3:
			go(City.GARDEN)
			game.activate("invite_camp")
			check(s.outside and game.panel=="sleep","stay at the park")
		else: game.activate("sleep")
		game.activate("settle")
		if s.result=="broke": return false
		if s.unread: game.activate("read")
		else: game.activate("next")
		if game.panel=="thought": game.activate("skip_inner")
	return s.day==8 and s.debt==21250 and not r.overdue() and not s.dismissed

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound=false
	for path in ["courier","market"]:
		strategy=path
		var success=0
		for number in range(1,25):
			seed_number=number
			if week(): success+=1
		print("WEEKS ",path," ",success,"/24")
		check(success==24,"reach payday")
	print("Street visits ",visits," meals ",meals," encounters ",handled," orders ",orders," stalls ",stalls)
	print("WEEK CHECKS ",checks," FAILURES ",failures)
	quit(failures)
