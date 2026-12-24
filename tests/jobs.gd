extends SceneTree

const Career=preload("res://scripts/career.gd")
const Yunfan=preload("res://scripts/yunfan.gd")
const City=Career.City
const Courier=Career.Courier
const Market=Career.Market
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		if failures<20: printerr("FAIL ",label)
		failures+=1

func _initialize():
	Engine.set_meta("test_run",true)
	tests.call_deferred()

func new_run(seed_number:int,pilot:bool=true):
	var r=Yunfan.new(seed_number) if pilot else Career.new(seed_number)
	if pilot:
		r.begin()
		r.s.pilot.base=150
	else: r.join_company(0,"dev")
	# Sufficient working capital to test every stock tier, even on day one.
	r.s.money=720
	return r

func reload_run(r):
	var copy=Yunfan.new() if r is Yunfan else Career.new()
	check(copy.load_state(r.s) and copy.s==r.s,"save roundtrip")
	return copy

func go(r,stop):
	var q=City.quote(r.s,stop)
	r.spend_minutes(q.walk)
	City.doorstep(r.s,stop)

func delivery_cases():
	for k in 3:
		for n in range(1,7):
			for t in [480,1019,1020,1210,1260,1285,1304,1318]:
				for id in Courier.IDS:
					var r=new_run(n,k!=0)
					if k==2: r.s.pilot.bike=true
					check(not r.take_delivery(id),"no remote pickup")
					City.doorstep(r.s,City.DELIVERY)
					r.spend_minutes(t-480)
					var d=r.dispatch(id)
					var cash=r.s.money
					var before=r.s.energy
					var possible=d.duration+t<=d.end
					check(r.take_delivery(id)==possible,"guard %s %d"%[id,t])
					if not possible:
						check(not r.s.courier and r.s.energy==before and not r.gig_used(),"rejection is free")
						continue
					check(r.s.money==cash and r.now_minute()==t+4 and r.s.energy==before-d.energy,"pickup fee and time")
					check(not r.deliver() and not r.take_delivery("pickup"),"cannot hand off remotely")
					for i in d.stops.size():
						r=reload_run(r)
						check(r.delivery_stop()==d.stops[i],"address matches waybill")
						go(r,r.delivery_stop())
						var balance=r.s.money
						if i==0 and d.stops.size()>1: check(not r.deliver(true),"no early tip")
						check(r.deliver() and r.s.money==balance+d.fees[i],"paid at each stop")
					check(r.now_minute()==d.duration+t and r.s.money==cash+d.pay,"ETA and fare match")
					check(not r.deliver() and not r.take_delivery("express") and not r.s.courier,"no duplicate pay")
					check(r.s.delivery_count==1 and r.s.contacts[0]==1,"progress recorded")
					if k>0: check(r.s.pilot.today_extra==d.pay,"delivery appears in daily report")
	var r=new_run(10)
	City.doorstep(r.s,City.DELIVERY)
	r.take_delivery("express")
	go(r,r.delivery_stop())
	r.deliver()
	var first=r.s.money
	var mood=r.s.mood
	var copy=reload_run(r)
	check(r.cancel_delivery() and not r.cancel_delivery() and r.s.money==first and r.s.mood==mood-2,"partial cancellation once")
	copy.spend_minutes(copy.s.courier.end-copy.now_minute()-2)
	check(copy.expire_delivery() and not copy.expire_delivery() and copy.s.mood==mood-5 and copy.s.money==first,"late penalty once")
	r=new_run(9)
	City.doorstep(r.s,City.DELIVERY)
	r.take_delivery("priority")
	go(r,r.delivery_stop())
	var pay=r.s.courier.pay+r.s.courier.tip
	var now=r.now_minute()
	check(r.deliver(true) and r.s.money==720+pay and r.now_minute()==now+10,"help costs seven extra minutes")
	r=new_run(10)
	City.doorstep(r.s,City.DELIVERY)
	r.take_delivery("pickup")
	go(r,r.delivery_stop())
	r.spend_minutes(r.s.courier.end-r.now_minute()-3)
	check(not r.deliver(true) and r.deliver(),"exact delivery boundary")

func route_choices():
	var paths={}
	for n in range(1,7):
		var r=new_run(n)
		City.doorstep(r.s,City.DELIVERY)
		var original=r.dispatch("express")
		r.take_delivery("express")
		go(r,r.delivery_stop())
		var add=Courier.add_on(r.s,r.s.courier)
		paths[add.stop]=true
		var t=r.now_minute()
		var energy=r.s.energy
		var exact=reload_run(r)
		exact.spend_minutes(exact.s.courier.end-add.total-exact.now_minute()+1)
		check(not exact.deliver(false,true) and exact.s.money==720 and exact.deliver(),"too late for extra, original still good")
		check(not r.deliver(true,true) and r.deliver(false,true),"accept one extra")
		check(r.s.energy==energy-Courier.DETOUR_ENERGY and r.s.courier.end==original.end and r.delivery_stop()==add.stop,"fixed delivery deadline")
		r=reload_run(r)
		go(r,add.stop)
		check(not r.deliver(false,true) and r.deliver() and r.delivery_stop()==original.stops[1],"cannot stack more stops")
		go(r,r.delivery_stop())
		check(r.deliver() and r.s.money==720+original.pay+add.fee and r.now_minute()==t+add.total,"add-on validated against actual walk")
	check(paths.size()==3,"three optional routes")

func market_cases():
	for pilot in [true,false]:
		for n in range(1,13):
			for t in [1020,1141,1201,1260,1261]:
				for stock in Market.STOCK:
					for price in (Market.PILOT_PRICES if pilot else Market.PRICES):
						var r=new_run(n,pilot)
						r.spend_minutes(t-480)
						City.doorstep(r.s,City.MARKET)
						var cash=r.s.money
						var plan=r.market_plan(stock,price)
						if t>1260:
							check(not r.open_stall(stock,price) and r.s.money==cash,"late market")
							continue
						check(r.open_stall(stock,price) and r.s.money==cash-plan.cost,"payment on pickup")
						check(not r.open_stall(stock,price) and not r.sell_hour(price,0,true),"no double order, no refill on opening")
						if not r.s.stall: continue
						for i in plan.rounds:
							if not r.s.stall: break
							if not r.s.stall.stock:
								r.close_stall()
								break
							var left=r.s.stall.stock
							var f=r.round_forecast(price,0)
							check(r.sell_hour(price,0),"trade one hour")
							var results=r.s.stall if r.s.stall else r.job_receipt
							if not results: break
							var row=results.history.back()
							check(row.customers>=f.low and row.customers<=f.high and row.sold<=left and row.sold<=f.cap,"demand range, stock, capacity")
						if not r.job_receipt: continue
						var net=r.s.money-cash
						check(net>=plan.min_profit and net<=plan.max_profit,"advertised boundaries")
						check(r.job_receipt.sold+r.job_receipt.stock==stock and r.job_receipt.revenue-r.job_receipt.cost==net,"real inventory and income")
						check(not r.s.stall and not r.close_stall() and not r.open_stall(6,price),"one market per day")
						if pilot: check(net==r.s.pilot.today_extra,"market net in ledger")
	var r=new_run(1)
	check(not r.wait_for_market() and not r.open_stall(6,15),"cannot trade from home")
	City.doorstep(r.s,City.MARKET)
	check(not r.open_stall(6,15) and r.s.hour==8 and r.wait_for_market(),"explicit wait")
	check(not r.open_stall(40,32) and not r.open_stall(8,15),"invalid terms")
	check(r.open_stall(6,15) and r.close_stall() and not r.s.income and not r.s.expense and not r.gig_used(),"return unopened")
	check(r.open_stall(6,14),"open after return")
	var copy=reload_run(r)
	check(r.sell_hour(14,1) and copy.sell_hour(14,1) and copy.s==r.s,"repeatable first sale")
	var bad=r.s.duplicate(true)
	bad.stall.cost=0
	check(not Yunfan.new().load_state(bad),"reject changed stock invoice")
	copy=reload_run(r)
	check(not copy.sell_hour(15,0),"sold out must refill or stop")
	check(copy.sell_hour(17,1,true) and copy.s.stall.cost==156 and copy.s.stall.stock+copy.s.stall.sold==12,"additional stock counted")
	check(copy.close_stall() and copy.job_receipt.history.size()==2 and copy.s.hour==19,"early close")
	check(r.close_stall() and r.job_receipt.history.size()==1 and r.s.hour==18,"independent earlier close")
	r=new_run(2)
	City.doorstep(r.s,City.MARKET)
	r.wait_for_market()
	r.s.money=72
	r.s.energy=6
	check(r.open_stall(6,15) and not r.sell_hour(15,1) and r.sell_hour(15,0) and r.close_stall(),"low energy never locks player")

func stock_meal():
	var r=new_run(2)
	r.s.pilot.base=67
	r.s.energy=100
	City.doorstep(r.s,City.MARKET)
	check(r.market_plan(24,15).rounds==2,"estimated safe turns before waiting")
	r.wait_for_market()
	check(r.open_stall(24,15) and not r.eat_skewer(),"no free food before sales")
	check(r.sell_hour(15,0),"first round")
	var remaining=r.s.stall.stock
	var money=r.s.money
	var satiety=r.hunger()
	check(r.eat_skewer() and r.hunger()==satiety+18 and r.s.stall.stock==remaining-1 and money==r.s.money,"one stock meal")
	r=reload_run(r)
	check(not r.eat_skewer() and r.sell_hour(15,0),"consume once only")
	if r.s.stall.stock: r.sell_hour(15,0)
	else: r.close_stall()
	check(r.job_receipt.sold+r.job_receipt.stock+1==24 and r.s.money==720+r.job_receipt.revenue-288,"meal is not revenue")

func location_and_events():
	var seen={}
	for n in range(1,61):
		var r=new_run(n)
		r.s.hour=14
		for stop in [0,1,2,5,6,7,8]:
			City.doorstep(r.s,stop)
			for key in ["play","breeze","read","club","rush","relief"]:
				var a=r.activity(key)
				if not r.unavailable(a): check(stop==r.activity_stop(key),"job at correct door")
			for action in ["regular","rest","coffee","read","breeze","play"]:
				for idx in r.encounter_pool(action):
					check(idx not in [0,1,2,4,6,8,9],"no office or apartment events outside")
		r.s.zone="home"
		r.perform("rest")
		check(r.s.pending in [-1,1,9],"at home only")
		if r.s.pending>=0:
			var id=r.s.pending
			var state=reload_run(r)
			state.respond(2)
			check(state.s.pending==-1 and state.s.hour==16,"safe decline")
			state.s.event_today=false
			state.s.day+=1
			state.queue_encounter("rest")
			check(state.s.pending!=id,"no replay next day")
		for place in ["home","office","book","court","market","cafe","rush"]:
			var q=new_run(n)
			q.s.hour=13+n%6
			var action="regular"
			match place:
				"office":
					q.s.zone="office"
					q.s.clocked=true
					q.s.attended=true
					q.s.team=true
					q.s.done=2
					q.s.day=1+n%5
				"home":
					q.s.zone="home"
					action="study"
				"book":
					City.doorstep(q.s,City.BOOKS)
					action="read"
				"court":
					City.doorstep(q.s,City.COURT)
					action="breeze"
				"market":
					q.s.hour=20
					City.doorstep(q.s,City.MARKET)
					action="market"
				"cafe":
					City.doorstep(q.s,City.CAFE)
					action="coffee"
				"rush":
					City.doorstep(q.s,q.activity_stop("rush"))
					action="rush"
			for id in q.encounter_pool(action):
				seen[id]=true
				if id==7: check(q.scene_index()==1 and q.s.hour>=17,"music only at festival")
				if id==0: check(q.s.hour in [12,13],"lunchtime only")
				if id==4: check(q.s.team,"team attribution only")
				if id==12: check(q.scene_index()==3,"ball game only")
			q.queue_encounter(action)
			if q.s.pending<0: continue
			for choice in 3:
				var run=reload_run(q)
				var t=run.now_minute()
				var m=run.s.money
				if choice==2:
					run.s.money=0
					run.s.energy=0
				var a=run.event_option(choice)
				run.respond(choice)
				check(run.s.pending==-1 and run.s.event_today,"answer or decline")
				if choice<2: check(run.now_minute()==t+a.effect[7] and run.s.money==m+a.effect[1],"event time and money")
				run.queue_encounter(action)
				check(run.s.pending==-1,"once per day")
	check(seen.size()==Career.EVENTS.size(),"all encounters can occur "+str(seen.keys()))
	var r=new_run(4)
	r.s.hour=14
	r.s.zone="office"
	r.s.clocked=true
	r.s.attended=true
	r.s.done=1
	r.s.day=6
	check(not r.encounter_pool("regular"),"no office events on weekend")
	r.s.day=3
	r.s.office.bonds[0][0]=3
	check("留任" in r.headline()[1] and r.headline()[3][1][0]=="retain","trust branch")
	check(r.decide("news",1) and r.s.money==850 and not r.encounter_pool("regular"),"no duplicate department event")
	var regular=new_run(5)
	regular.s.zone="office"
	regular.s.clocked=true
	regular.s.attended=true
	regular.s.day=3
	regular.s.hour=15
	check(regular.decide("news",0) and regular.s.hour==16 and regular.s.energy==90,"customer trial charges time and effort")
	check(regular.s.pilot.today_extra==105 and regular.gig_used() and not regular.begin_shift("freelance"),"trial counts toward daily gigs")
	r.s.zone="home"
	r.s.arrears=100
	r.s.rent_since=1
	check(not r.encounter_pool("rest"),"no apartment event after eviction")
	r=new_run(11)
	check(not r.life_action("rush") and not r.begin_shift("rush"),"physical job only")
	City.doorstep(r.s,r.activity_stop("rush"))
	check(r.life_action("relief") and r.s.hour==9 and r.s.pilot.today_extra==r.s.money-720 and not r.life_action("rush"),"one-hour shift")

func migration_cases():
	for i in [0,1]:
		var old=new_run(5).s.duplicate(true)
		old.version=6
		for key in ["courier","stall","event_history"]: old.erase(key)
		old.activities.append("delivery")
		old.pilot.courier={"index":1,"step":i,"end":580,"pay":122}
		var r=Yunfan.new()
		check(r.load_state(old) and old.has("pilot") and old.pilot.courier.step==i and r.s.version==8,"v6 migration keeps original")
		r=reload_run(r)
		if i==0:
			City.doorstep(r.s,5)
			check(r.deliver() and r.s.money==720,"v6 first step not charged twice")
		City.doorstep(r.s,3)
		check(r.deliver() and r.s.money==842 and not r.deliver(),"v6 promised amount")
	var legacy=new_run(1)
	City.doorstep(legacy.s,City.MARKET)
	var state=legacy.s
	state.version=6
	state.pilot.courier={}
	state.pilot.shift={"key":"trade","name":"夜市小吃摊","duration":180,"elapsed":90.0,"round":2,"order":[1,2,3],"pick":0,
		"good":2,"bad":0,"choice":-1,"count":12,"price":18,"speed":0,"lane":2,"paid":false,"start_xp":0,"start_cash":720,
		"start_due":0,"start_completed":0,"tickets":4}
	var r=Yunfan.new()
	check(r.load_state(state),"v6 paused kitchen")
	r.commit_shift()
	check(r.s.sales==1 and r.s.hour==20 and not r.s.pilot.shift,"v6 kitchen completes once")
	var after=r.s.money
	r.commit_shift()
	check(r.s.money==after and not r.begin_shift("trade",-1,12,18),"old kitchen disabled")

func test_game(prefix:String):
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound=false
	game.save_path=prefix+".main"
	game.pilot_save=prefix+".pilot"
	game.testing=false
	return game

func disk_cases():
	var prefix="user://qa-street-jobs-%d"%Time.get_ticks_usec()
	var g=test_game(prefix)
	g.started=true
	g.s.seed=44
	City.doorstep(g.s,City.MARKET)
	g.s.hour=17
	g.activate("interact")
	g.activate("stock_24")
	g.activate("price_15")
	g.activate("open_stall")
	g.activate("sell_hour")
	var stall=g.s.duplicate(true)
	check(g.saved_ok and g.panel=="stall" and stall.stall.history.size()==1,"write active stall")
	g.testing=true
	g.free()
	g=test_game(prefix)
	g.restore()
	check(g.existing and g.panel=="title","load career at title")
	g.activate("resume")
	check(g.panel=="stall" and g.s==stall and g.price==15,"title resumes the exact round")
	g.activate("wrap_up")
	g.activate("finish_stall")
	check(g.panel=="market_done" and g.s.money==stall.money and not g.s.stall,"no second settlement")
	g.testing=true
	g.free()
	g=test_game(prefix)
	g.activate("pilot")
	g.activate("pilot_quick")
	g.activate("skip_inner")
	g.activate("close")
	g.s.seed=11
	City.doorstep(g.s,City.DELIVERY)
	g.activate("interact")
	g.activate("route_express")
	g.activate("take_route")
	go(g.run,g.run.delivery_stop())
	g.activate("interact")
	g.activate("add_stop")
	var order=g.s.duplicate(true)
	check(g.panel=="delivery_done" and g.saved_ok and order.courier.step==1,"write part-paid detour")
	g.testing=true
	g.free()
	g=test_game(prefix)
	g.activate("pilot")
	g.activate("pilot_resume")
	check(g.panel=="" and g.s==order and g.run.delivery_stop()==order.courier.stops[1],"restore pilot route")
	g.activate("sleep")
	check(g.panel=="return_order","sleep must warn about order")
	g.activate("close")
	g.activate("guide_order")
	go(g.run,g.run.delivery_stop())
	g.activate("interact")
	g.activate("dropoff")
	go(g.run,g.run.delivery_stop())
	g.activate("interact")
	g.activate("dropoff")
	check(g.s.money==286+order.courier.pay and not g.s.courier,"extra and last stop charged once")
	g.testing=true
	g.free()
	g=test_game(prefix)
	g.restore()
	check(g.s.money==stall.money and not g.s.stall and g.s.sales==1,"independent career archive")
	g.activate("pilot")
	g.activate("pilot_resume")
	check(g.s.money==286+order.courier.pay and not g.s.courier and g.s.delivery_count==1,"last stop persisted")
	g.s.pending=10
	g.persist()
	g.testing=true
	g.free()
	g=test_game(prefix)
	g.activate("pilot")
	g.activate("pilot_resume")
	check(g.panel=="event","pending event restored")
	g.activate("choice2")
	check(g.s.pending==-1 and g.s.event_history.has(10),"skip restored event")
	g.testing=true
	g.free()
	for suffix in [".main",".main.bak",".pilot",".pilot.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+suffix))

func tests():
	delivery_cases()
	route_choices()
	market_cases()
	stock_meal()
	location_and_events()
	migration_cases()
	disk_cases()
	print("JOBS CHECKS ",checks," FAILURES ",failures)
	quit(failures)
