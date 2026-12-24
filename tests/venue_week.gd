extends SceneTree
# Six paid shifts, a bridge loan and low-cost meals. No office request or
# overtime. A missed order per shift models less-than-perfect service.
const Pilot=preload("res://scripts/yunfan.gd")
const City=Pilot.City
const Venue=preload("res://scripts/data/venue.gd")
var r
var checks=0
var failures=0
var cases=0
var career_done=false

func check(ok,what):
	checks+=1
	if not ok:
		if failures<12: printerr("FAIL ",what," seed ",r.s.seed," day ",r.s.day," ",r.time_label()," cash ",r.s.money," overdue ",r.overdue()," energy ",r.s.energy," hunger ",r.hunger())
		failures+=1
	return ok

func walk(stop:int):
	var q=City.quote(r.s,stop)
	check(q.walk_ok,"travel to "+City.STOPS[stop][0])
	r.spend_minutes(q.walk)
	City.doorstep(r.s,stop)

func meal():
	if r.s.money<12:
		var store=City.nearest_store(r.s)
		walk(store)
		check(r.enter_store(store),"visit physical store")
		if r.s.money<8:
			r.s.pos=r.Room.spot(r.s,r.Room.TILL)
			check(r.eat(3),"emergency meal at till")
		else:
			r.s.pos=r.Room.spot(r.s,0)
			check(r.Retail.pick(r.s,0),"pick bread")
			r.s.pos=r.Room.spot(r.s,r.Room.TILL)
			check(r.Retail.checkout(r) and r.Retail.use_item(r,0),"pay for bread")
		r.leave_store()
	else:
		walk(City.DINER)
		check(Venue.begin(r,"meal") and Venue.leave(r),"buy noodles")

func work(key):
	if not check(r.begin_shift(key,r.correct()),key+" "+r.reason(key)): return
	for i in r.ticket_count():
		for part in r.s.pilot.shift.order: r.hit_piece(part)
	check(not r.s.pilot.shift,"complete "+key)
	if r.s.pending>=0: r.respond(1)

func cook():
	var g=r.s.venue_game
	Venue.input(r,"pot",0)
	# One serving is pulled early and rejected.
	Venue.input(r,"pot",0)
	for t in 10:
		for j in 3:
			if g.tray[j]>=0 and g.boil[j]>=g.tray[j]+2:
				Venue.input(r,"pot",j)
			if g.done: return
			if g.loaded<5 and g.tray[j]<0: Venue.input(r,"pot",j)
		Venue.input(r,"stir")

func mix():
	var g=r.s.venue_game
	for j in 5:
		Venue.input(r,"flavor",g.orders[j])
		if j: g.elapsed=g.marks[j]/48.0
		Venue.input(r,"stop")

func run_week(seed_number,key):
	r=Pilot.new(seed_number)
	r.begin()
	var s=r.s
	for day in range(1,8):
		if not check(s.day==day and not s.result,"active "+key): return
		if day==2: check(r.borrow() and not r.draw_salary(),"bridge loan")
		if day<=5:
			if r.hunger()<43: meal()
			walk(City.FIRM)
			s.zone="office"
			r.punch()
			if s.energy<58 or s.mood<38:
				r.perform("break")
				if s.pending>=0: r.respond(1)
			work("quiz")
			work("regular")
			check(s.paid,"full duty")
			if s.energy<32 and not r.reason("break"):
				r.perform("break")
				if s.pending>=0: r.respond(1)
		if day<7:
			var bar=key=="mix"
			if r.hunger()<(42 if bar else 6): meal()
			walk(City.BAR if bar else City.DINER)
			if bar: r.spend_minutes(maxi(0,1020-r.now_minute()))
			if not check(Venue.begin(r,key),"start "+key+" "+Venue.block(r,key)): return
			if bar: mix()
			else: cook()
			var g=s.venue_game
			check(g.done and g.round==5 and g.score==4 and g.pay==(44 if bar else 31),"earned wages")
			Venue.leave(r)
			if day<=4:
				walk(City.GARDEN)
				check(Venue.begin(r,"collect"),"recycle")
				for j in [0,1,3,4,6,7]: Venue.input(r,"found",j)
				Venue.leave(r)
			if day==3 or (day==4 and r.schedule()[0].left<0):
				walk(City.GARDEN)
				s.outside=true
		var effects=r.rest_effect()
		if seed_number==1: print(key," D",day," ",r.time_label()," money ",s.money," tonight ",r.schedule()[0].left," energy ",s.energy," park ",s.outside," debt ",r.overdue())
		r.settle()
		if not check(s.result!="broke","still solvent "+key): return
		check(effects.energy==s.energy and effects.mood==s.mood and effects.food==r.hunger(),"preview matches restoration")
		check(Pilot.new().load_state(s),"end-of-day save")
	check(s.unread and not r.overdue() and s.last.bridge==480 and s.last.pay==3650 and s.debt==21250,"wages and loan "+key)
	check(s.park_count>=1 and s.park_count<=2 and s.money>=1200,"can now lease "+key)
	check(s.last.rent==(7-s.park_count)*78,"park nights remain free")
	s.unread=false
	check(r.sign_house(false) and s.lease_end==14,"spend salary on housing")
	cases+=1
	if seed_number==1 and key=="cook": follow_career()

# Follow an earned first paycheck through promotion, repayment and ownership.
# No edits to wages, abilities, cash or badge requirements. At each monthly
# report, reload the real state before continuing to the following workday.
func follow_career():
	var s=r.s
	var paid_off=0
	var moved_in=0
	var partner=0
	var independent=0
	for day in range(8,141):
		if not check(s.day==day and not s.result,"continuing career"): return
		if r.weekday()==0:
			if not s.debt and not s.owner and s.money>=Pilot.HOUSE_PRICE+1800:
				if not check(r.sign_house(true),"purchase after accumulating wages"): return
				moved_in=day
			elif not r.under_contract():
				if not check(r.sign_house(false),"lease renewal from payroll"): return
			if s.owner and not s.deposit and s.money>=52000:
				r.transfer(50000)
				check(not r.deposit_yield(),"no immediate interest on new savings")
			if s.debt and s.money>1800:
				r.repay(s.money-1800)
				if not s.debt: paid_off=day
		if r.hunger()<46: meal()
		if not r.weekend():
			walk(City.FIRM)
			s.zone="office"
			r.punch()
			work("quiz")
			work("regular")
			if not r.reason("team") and r.skill_rank("team")<5: work("team")
			if s.energy<45 or s.mood<60:
				r.perform("break")
				if s.pending>=0: r.respond(1)
			if not check(s.paid and s.firm==0,"daily quota before promotion"): return
			if not r.review_block() and r.ready_for("lead"):
				var level=s.level
				var old_pay=r.salary()
				r.promote("lead")
				check(s.level==level+1 and r.salary()>old_pay,"raise increases salary")
				if s.result=="win":
					if not check("partner" in s.badges and r.title()=="合伙人","reached partnership"): return
					partner=day
					s.result=""
		if r.hunger()<38: meal()
		var expected=r.schedule()[0].left
		r.settle()
		if s.result=="win":
			if not check("freedom" in s.badges and "partner" in s.badges and s.surplus_streak>=6 and s.last.dividend>=r.expenses(),"financial freedom after partner"): return
			independent=day
			s.result=""
		if not check(not r.overdue() and s.money==expected and not s.result,"sleep quote follows real bills"): return
		if not s.unread: continue
		check(s.last.rent==(0 if s.owner else 420),"no rent after purchase, one lease otherwise")
		check(s.last.due==0 and s.last.received>0,"payday in good standing")
		var copy=Pilot.new()
		if not check(copy.load_state(s) and copy.s==s,"restore monthly statement"): return
		r=copy
		s=copy.s
		s.unread=false
		if moved_in and partner and independent and s.day>=moved_in+14: break
	check(paid_off and partner and moved_in and s.owner and not s.debt and s.won and independent,"daily rent to home ownership")
	career_done=true
	print("LONG RUN paid off D",paid_off," partner D",partner," bought home D",moved_in," freedom D",independent," reached D",s.day," reserves ",r.reserve())

func _initialize():
	for task in ["cook","mix"]:
		for n in range(1,25): run_week(n,task)
	check(career_done and cases==48,"completed all scenarios")
	print("VENUE WEEKS ",cases,"/48 CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures or cases!=48 else 0)
