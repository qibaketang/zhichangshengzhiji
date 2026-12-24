extends SceneTree

const Career=preload("res://scripts/career.gd")
const Character=preload("res://scripts/data/character.gd")
var failed=0
var checks=0
func check(cond,what):
	checks+=1
	if not cond:
		printerr("FAIL ",what)
		failed+=1

func _initialize():
	cashflow()
	for strategy in ["advance","courier","loan","market"]:
		for value in range(1,25): play_week(strategy,value)
	offers()
	market()
	assets()
	career_to_freedom()
	migrate()
	print("LIFE CHECKS ",checks," FAILURES ",failed)
	quit(1 if failed else 0)

func old_lease(value):
	var r=Career.new(value)
	r.s.old_rent_end=7
	r.s.money=850
	r.s.opening=850
	return r

func cashflow():
	# An already paid or guaranteed v7 lease keeps the old bill calendar.
	var r=old_lease(8)
	var rows=r.schedule()
	check(rows.map(func(x):return x.cost)==[50,650,50,1050,50,450,130],"ordinary schedule")
	check(rows[3].left==-950 and rows[5].left==-1450,"cash gap")
	check(r.pressure().level==1 and not r.draw_salary(),"initial warning")
	r.settle()
	r.settle()
	check(r.s.debt==4400 and r.s.money==150 and r.s.prepaid==600,"first due")
	r.settle()
	check(r.pressure().level==2,"urgent warning")
	r.settle()
	check(r.s.arrears==900 and r.overdue()==950 and r.s.deadline_cash==7,"rent grace")
	r.settle()
	check(r.homeless() and not r.s.result,"locked out")
	r.settle()
	check(r.s.unpaid_interest==20 and r.s.late_principal==400 and r.pressure().level==3,"new late fee only")
	r.settle()
	check(r.s.result=="broke" and r.s.last.due==1608,"bankruptcy at grace end")
	r=Career.new(7)
	r.configure(2)
	r.settle()
	r.settle()
	check(r.s.deadline_cash==4,"extreme grace")
	r.cash(5000)
	r.repay(r.overdue())
	check(not r.s.deadline_cash and r.s.prepaid==380,"rescue")
	r=old_lease(81)
	r.repay(800)
	check(r.schedule()[1].cost==50 and r.schedule()[5].cost==250,"early payment cancels future principal")
	r.settle_bills()
	var snap=r.s.duplicate(true)
	r.settle_bills()
	check(r.s==snap,"idempotent daily settlement")
	r=old_lease(14)
	check(r.borrow() and not r.borrow() and r.outstanding()==5880,"one loan per month")
	r.repay(99999)
	check(r.s.debt==3350 and r.s.period.bridge==880,"bridge repaid automatically only")
	r.s.day=7
	r.settle()
	check(r.s.last.bridge==880 and r.overdue()==2297 and not r.s.period.bridge,"unpaid bridge rolls over once")

const City=Career.City
func travel(r,stop):
	var q=City.quote(r.s,stop)
	check(q.walk_ok,"enough time to reach "+City.STOPS[stop][0])
	r.spend_minutes(q.walk)
	City.doorstep(r.s,stop)

func deliver(r,key):
	travel(r,City.DELIVERY)
	if not r.take_delivery(key): return false
	while r.s.courier:
		travel(r,r.delivery_stop())
		if not r.deliver(): return false
	return true

func trade(r,count,price,method=0):
	travel(r,City.MARKET)
	if r.s.hour<17: check(r.wait_for_market(),"explicit wait")
	if not r.open_stall(count,price): return false
	while r.s.stall:
		var stock=r.s.stall.stock
		if not stock: return r.close_stall()
		if not r.sell_hour(price,method): return false
	return true

func play_week(strategy:String,value:int):
	var r=Career.new(value)
	r.join_company(0,"dev")
	var event_income=0
	for day in range(1,8):
		var s=r.s
		if day<=5:
			travel(r,City.FIRM)
			s.zone="office"
			if day<=3:
				r.punch()
				r.perform("quiz",r.correct())
			else:
				r.perform("batch")
				var pay=r.gross()
				r.perform("batch")
				check(pay==r.gross() and s.clocked,"batch once")
			if s.pending>=0:
				var options=r.event()
				var prior=s.money
				r.respond(0 if options[2][1]>=0 and options[2][2]>=options[3][2] or options[3][1]<0 else 1)
				event_income+=s.money-prior
			check(s.paid and s.wages==day,"quota")
		if day==2 and strategy!="loan": check(r.draw_salary() and not r.draw_salary(),"advance once")
		match strategy:
			"courier":
				if day<=4: check(deliver(r,"express"),"delivery")
			"loan":
				if day==1: check(r.borrow(),"bridge")
				if day<=2: check(deliver(r,"express"),"deliver twice")
				if day in [3,4,5]:
					travel(r,City.CAFE)
					r.perform("side")
					if s.pending>=0: r.respond(2)
			"market":
				if day<=6 and s.energy<50:
					travel(r,City.COURT)
					r.life_action("breeze")
					if s.pending>=0: r.respond(2)
				if day<5: check(deliver(r,"pickup"),"short order")
				if day<=6:
					var units=24 if r.market_plan(24,15).low>=24 else 12
					check(trade(r,units,15),"night market %d d%d e%d"%[value,day,s.energy])
					if s.pending>=0: r.respond(2)
		var end=r.schedule()[0].left
		r.settle()
		check(not r.overdue() and not r.s.result and r.s.money==end,"unbroken cash flow "+strategy+str(value)+" d"+str(day))
	check(r.s.unread and r.s.day==8 and r.s.debt==4250,"payday")
	check(r.s.last.received+r.s.last.advance==4250 and r.s.last.fee==85,"no double counting")
	if strategy=="advance": check(r.s.money==3079+event_income,"advance changes timing only")
	if value==1: print("first month ",strategy," cash ",r.s.money," debt ",r.s.debt)

func offers():
	var r=Career.new(33)
	check(not r.life_action("finish") and not r.life_action("pitch"),"unavailable")
	check(r.life_action("contract") and not r.life_action("contract"),"one contract")
	var save=r.s.duplicate(true)
	var reload=Career.new()
	check(reload.load_state(save) and reload.opportunities()==r.opportunities(),"stable offers")
	r.settle()
	check(r.opportunities().back()=="finish" and r.schedule()[0].cost==758,"reserve refund")
	check(r.life_action("finish") and not r.life_action("finish") and r.s.contacts[2]==1,"complete once")
	r.settle()
	check(r.s.money==554 and r.s.rep==65,"payment released")
	reload.settle()
	reload.s.hour=19
	reload.s.minute=1
	check(not reload.life_action("finish"),"last start")
	reload.settle()
	check(reload.s.money==0 and reload.overdue()==101 and reload.s.rep==50 and not reload.s.contract,"default")
	r=Career.new(18)
	r.s.day=7
	r.s.money=6000
	check(r.life_action("contract"),"month end contract")
	r.settle()
	r.s.unread=false
	check(r.s.contract.due==8 and r.life_action("finish"),"cross-month settlement")
	check(deliver(r,"pickup") and not r.life_action("express"),"choose route")
	travel(r,City.BOOKS)
	check(r.life_action("read") and not r.life_action("club") and r.s.skills.architecture==6,"choose study")
	if r.s.pending>=0: r.respond(2)
	check(not r.life_action("consult"),"consulting gate")
	r.s.skill=20
	check(r.life_action("consult"),"consult")
	r=Career.new(8)
	r.join_company(0,"dev")
	r.s.zone="office"
	r.punch()
	check(r.life_action("pitch") and r.s.xp>=27 and not r.s.paid,"pitch not work")
	check(not r.can_batch(),"batch locked")
	r.s.level=4
	r.s.track="expert"
	r.perform("batch")
	check(r.s.paid and r.action("batch")[1]==2,"senior time saving")

	check(not Career.new().life_action("tender"),"no early tender")
	r=Career.new(2)
	r.join_company(0,"dev")
	r.s.level=3
	check(not r.life_action("tender"),"cannot pledge unpaid wages")
	r.cash(10000)
	var stake=r.stake()
	var fee=r.premium_fee()
	check(r.life_action("tender") and r.s.money==10420-stake and r.surplus()==10000,"place stake")
	reload=Career.new()
	check(reload.load_state(r.s) and reload.escrow()==stake,"stake reload")
	r.settle()
	check(r.life_action("finish") and r.s.money==10312+fee and not r.escrow(),"recover stake and profit")
	reload.settle()
	reload.s.hour=13
	reload.s.minute=1
	check(not reload.life_action("finish"),"late tender")
	reload.settle()
	check(reload.s.money==9904-stake and not reload.escrow() and reload.surplus()==9484-stake,"forfeit once")
	check(reload.s.rep==0 and reload.s.firm==-1,"default can cause dismissal")

func market():
	var loss=false
	var gain=false
	for seed_value in range(1,37):
		for stock in [12,24,40]:
			for price in [14,15,17]:
				var r=Career.new(seed_value)
				r.s.money=800
				var x=r.s.money
				var plan=r.market_plan(stock,price)
				check(trade(r,stock,price) and r.s.hour<=20 and r.s.energy>=82,"wait for market")
				check(r.s.money-x>=plan.min_profit and r.s.money-x<=plan.max_profit and not r.open_stall(stock,price),"price boundaries")
				loss=loss or r.s.money<x
				gain=gain or r.s.money>x
	check(loss and gain,"both market outcomes")
	var r=Career.new()
	r.s.money=143
	City.doorstep(r.s,City.MARKET)
	r.s.hour=17
	check(not r.open_stall(12,15) and not r.open_stall(-1,32) and not r.open_stall(12,500),"invalid trade")
	r.s.money=1000
	r.s.hour=21
	r.s.minute=1
	check(not r.open_stall(24,15),"late trade")

func assets():
	var r=Career.new(8)
	r.transfer(100)
	check(r.fund_buy(200) and not r.fund_buy(200) and not r.surplus(),"transfers neutral")
	var snapshot=r.s.duplicate(true)
	var reload=Career.new()
	check(reload.load_state(snapshot),"reload fund")
	r.settle()
	reload.settle()
	check(r.s.fund==reload.s.fund and r.s.fund>=164 and r.s.fund<=232 and not r.fund_yield(),"no reload reroll")
	check(r.fund_exit() and not r.fund_exit() and r.surplus()==r.s.fund_change-108,"realized return only")
	r=Career.new(21)
	r.s.debt=0
	r.s.money=175000
	r.s.opening=r.s.money
	r.transfer(135000)
	for cycle in 7:
		r.s.unread=false
		r.s.base_pay=2000
		for d in 7: r.settle()
		check(r.s.surplus_streak==cycle+1,"consecutive surplus")
		if cycle<5: check(not r.s.won,"not early")
		if cycle==5:
			check(r.s.result=="win" and r.s.last_ending=="freedom" and r.s.last.dividend==1350,"freedom without partner")
			r.s.result=""
		if cycle==6: check(not r.s.result and r.s.won,"continue without replay")
	r.s.money=9071
	r.s.deposit=0
	check(not r.freedom(756),"one unit short reserve")
	r.s.money+=1
	check(r.freedom(756) and not r.freedom(755),"passive income boundary")
	r.s.unread=false
	r.s.opening=r.s.money
	r.s.period.opening_assets=0
	r.s.base_pay=756
	for d in 7: r.settle()
	check(not r.s.surplus_streak,"zero surplus breaks streak")

func migrate():
	var r=Career.new(8)
	r.join_company(0)
	var old=r.s.duplicate(true)
	for k in Character.life(): old.erase(k)
	old.merge({"version":3,"day":4,"base_pay":2400,"money":850},true)
	check(r.load_state(old) and r.s.legacy_cycle and old.version==3,"v3 migration")
	for d in 3: r.settle()
	check(r.s.money==850 and r.s.debt==5000,"legacy billing deferred")
	r.settle()
	check(r.s.money==800 and r.s.last.fee==100 and not r.s.legacy_cycle,"old payday preserved")
	r.s.unread=false
	r.settle()
	check(r.s.money==692 and r.s.version==8,"nightly charges after migration")


# Play the real career, keep working after partner, save the earned income and retire.
func career_to_freedom():
	var r=Career.new(21)
	r.join_company(0,"dev")
	var s=r.s
	var partner_day=0
	for turn in 105:
		if not r.weekend():
			r.punch()
			for job in ["quiz","team","break","regular","regular"]:
				if not r.reason(job): r.perform(job,r.correct())
				if s.pending>=0: r.respond(0 if r.event()[2][1]>=0 else 1)
			if r.qualifies(): r.promote("lead")
			if s.result=="win":
				partner_day=s.day
				s.result=""
		else:
			travel(r,City.COURT)
			r.life_action("breeze")
			if s.pending>=0: r.respond(2)
			travel(r,City.BOOKS)
			r.life_action("read")
			if s.pending>=0: r.respond(2)
			if s.skills.team<80: r.train(2)
		if s.day==2: r.draw_salary()
		if s.money>=10000 and r.repayable()>0: r.repay(r.repayable())
		if s.money>5000 and s.deposit<140000: r.transfer(mini(s.money-5000,140000-s.deposit))
		r.settle()
		if s.result: break
		s.unread=false
	check(partner_day and s.result=="win" and s.last_ending=="freedom" and "partner" in s.badges,"earned partner to freedom")
	print("partner day ",partner_day," then ",s.last_ending," day ",s.day-1," reserve ",r.reserve())
