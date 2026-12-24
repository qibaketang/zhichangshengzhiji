extends SceneTree

# Exercise both save families, including the exact point at which a venue
# has been charged but the result has not been collected yet.
const Career=preload("res://scripts/career.gd")
const Pilot=preload("res://scripts/yunfan.gd")
const City=Career.City
const V=preload("res://scripts/data/venue.gd")
const P=V.People
const T=V.Table
var checks=0
var failures=0

func check(ok,description):
	checks+=1
	if not ok:
		failures+=1
		if failures<=24: printerr("FAIL ",description)

func fresh(pilot=true,seed_number=17):
	var r=Pilot.new(seed_number) if pilot else Career.new(seed_number)
	if pilot: r.begin()
	return r

func copy_run(r,context):
	var copy=Pilot.new() if r is Pilot else Career.new()
	var source=r.s.duplicate(true)
	check(copy.load_state(source) and r.s==copy.s and r.s==source,"save roundtrip "+context)
	return copy

func visit(r,i):
	City.doorstep(r.s,City.GARDEN+i)
	r.s.hour=17 if i==2 else 12
	r.s.minute=0.0
	if r is Pilot: r.s.pilot.base=98
	if i not in r.s.met: r.s.met.append(i)

func start(r,k):
	visit(r,V.RULES[k][0])
	var old=r.now_minute()
	var before=r.s.money
	var cost=V.price(r.s,k)
	check(V.begin(r,k),"enter "+k+" "+V.block(r,k))
	check(r.s.money==before-cost and r.now_minute()==old+V.RULES[k][2],"charge time & price "+k)
	check(not V.begin(r,k),"one activity at once "+k)
	var state=r.s.duplicate(true)
	r.settle()
	check(r.s==state,"sleep blocked during activity "+k)
	return r.s.venue_game

func finish(r,k):
	var g=r.s.venue_game
	check(g and g.done,"finished "+k)
	var cash=r.s.money
	var again=copy_run(r,k+" finished")
	check(not V.reveal(again) and not V.finish(again,99,99,"invalid"),"no repeat receipt "+k)
	check(V.leave(again) and not V.leave(again) and not again.s.venue_game and again.s.money==cash,"close restored receipt "+k)
	check(V.leave(r) and not r.s.venue_game and r.s.money==cash,"close receipt "+k)

func housing():
	for pilot in [true,false]:
		for mode in 3:
			var r=fresh(pilot)
			r.configure(mode)
			var s=r.s
			var daily=[78,88,98][mode]
			var monthly=[420,476,525][mode]
			check(r.schedule()[0].cost==daily+int(r.plan()[4]/7.0),"rent and food shown")
			s.money=monthly-1
			check(not r.sign_house(false),"no overdraft")
			s.money=200000
			s.debt=0
			s.day=5
			var old=s.money
			check(r.sign_house(false) and s.money==old-monthly and not r.sign_house(false),"single monthly payment")
			check(s.lease_end==11 and r.under_contract(),"seven nights start now")
			for d in range(5,12):
				check(r.scheduled(r.weekday()+1)[0]==0,"no duplicate rent "+str(d))
				s.paid=true
				r.settle()
				s.unread=false
				check(not s.result and s.day==d+1,"lease advances exactly one day")
				copy_run(r,"lease "+str(d))
			check(not r.under_contract() and r.scheduled(r.weekday()+1)[0]==daily,"lease expires after seven nights")
			check(r.sign_house(false),"new month can be bought")
			old=s.money
			check(r.sign_house(true) and s.money==old-Career.HOUSE_PRICE and not r.sign_house(true),"buy once")
			check(not r.sign_house(false) and r.scheduled(7)[0]==0 and r.under_contract(),"owner pays no rent")
			copy_run(r,"owner")
	var r=fresh()
	r.s.money=1200
	r.s.arrears=1
	check(not r.sign_house(false),"pay rent arrears before lease")
	r.repay(1)
	check(r.sign_house(false),"back in good standing")
	for n in [1,6]:
		var a=fresh(true,n)
		var b=fresh(true,n)
		for run in [a,b]:
			run.s.energy=20
			run.s.mood=65
			run.s.paid=true
			run.s.hour=22
			run.s.pilot.base=130
		City.doorstep(b.s,City.GARDEN)
		b.s.outside=true
		check(a.schedule()[1].left==b.schedule()[1].left-78,"only tonight is free")
		copy_run(b,"park")
		a.settle()
		b.settle()
		check(a.s.energy==69 and b.s.energy==46 and b.s.mood==55 and a.s.mood==75,"outdoor recovery")
		check(a.s.pilot.health-b.s.pilot.health==(14 if b.s.seed==6 else 9),"rain exposure")
		check(b.s.money-a.s.money==78 and b.s.park_count==1 and City.at_place(b.s,City.GARDEN),"wakes at bench")
		check(not b.s.outside and b.s.period.rent==0 and b.scheduled(2)[0]==78,"no free second night")
	for pilot in [true,false]:
		var locked=fresh(pilot)
		var state=locked.s
		state.day=3
		state.arrears=81
		state.rent_since=1
		state.deadline_cash=4
		state.money=0
		state.energy=10
		state.paid=true
		check(locked.locked_tonight() and locked.scheduled(3)[0]==0 and locked.scheduled(4)[0]==78,"no charge for an inaccessible room")
		check(locked.rest_effect().energy==28,"no indoor recovery after lockout")
		City.doorstep(state,City.GARDEN)
		state.outside=true
		check(locked.rest_effect().energy==36 and locked.scheduled(3)[0]==0,"park is better than a doorway")
		state.outside=false
		state.money=81
		check(not locked.locked_tonight() and locked.scheduled(3)[0]==78,"pay arrears first for access")
		state.day=7
		state.money=0
		state.base_pay=730
		check(not locked.locked_tonight() and locked.scheduled(7)[0]==78,"payday can restore access")
	var old=fresh()
	old.s.day=5
	old.s.period.rent=1250
	old.s.period.principal=600
	old.s.prepaid=600
	old.s.money=4000
	var state=old.s.duplicate(true)
	state.version=7
	for key in preload("res://scripts/data/character.gd").neighborhood(): state.erase(key)
	check(old.load_state(state) and old.old_rent() and old.scheduled(7)[0]==0,"honor legacy rent")
	check(old.scheduled(6)[2]==400 and state.version==7,"honor old instalment")
	for d in 3:
		old.s.paid=true
		old.settle()
	old.s.unread=false
	check(not old.old_rent() and old.scheduled(1)[0]==78,"daily rent begins next month")

func neighbors():
	for pilot in [true,false]:
		for i in 5:
			for choice in 2:
				var r=fresh(pilot)
				r.s.money=1800
				var s=r.s
				var item=P.LIKES[i][choice]
				if pilot: s.retail.bag[item]=1
				check(not P.chat(r,i,choice) and not P.give(r,i,item),"no remote chat or gift")
				visit(r,i)
				var old=r.now_minute()
				check(P.chat(r,i,choice)==P.STORIES[i][3+choice] and not P.chat(r,i,choice),"once per day")
				check(P.give(r,i,item)!="" and s.friends[i]==4 and not P.give(r,i,item),"favorite gift")
				check(r.now_minute()==old+15,"chat and gift duration")
				if pilot: check(s.retail.bag.is_empty() and s.money==1800,"gift consumes inventory")
				else: check(s.money==1800-P.Goods.ITEMS[item][1],"local counter gift")
				var next=copy_run(r,"story")
				next.s.paid=true
				next.settle()
				visit(next,i)
				check(P.chat(next,i)==P.STORIES[i][choice+5] and next.s.friends[i]==5,"remember last choice")
				next.s.paid=true
				next.settle()
				visit(next,i)
				check(P.chat(next,i)==P.STORIES[i][7] and next.s.chapters[i]==3 and "friend"+str(i) in next.s.badges,"friend reward")
				check(next.s.chapters.count(0)==4 and next.s.friends.count(0)==4,"no required relationship chain")
				if i==1:
					check(V.price(next.s,"pool")==0 and V.price(next.s,"slots")==2,"only first table free")
					start(next,"chess")
					V.leave(next)
					finish(next,"chess")
					check(V.price(next.s,"pool")==6,"tea charged next time")
				if i==3:
					check(V.price(next.s,"meal")==6,"meal discount")
					start(next,"meal")
					finish(next,"meal")
					check(V.price(next.s,"meal")==12,"only one discounted meal")
	var r=fresh()
	visit(r,2)
	r.s.hour=16
	check(not P.chat(r,2,0) and not V.begin(r,"mix"),"bar not open")
	r.s.hour=22
	r.s.minute=1.0
	check(not V.begin(r,"mix"),"one minute short")
	r.s.minute=0.0
	r.s.pilot.base=134
	check(V.begin(r,"mix") and r.s.hour==24 and not P.chat(r,2,0),"shift to midnight")
	V.leave(r)
	check(not r.s.venue_game.pay and r.gig_used(),"leave empty shift no money")
	finish(r,"mix")

func kitchen(r):
	var g=r.s.venue_game
	for step in 18:
		for i in 3:
			if g.tray[i]>=0 and g.boil[i]==g.tray[i]+2: check(V.input(r,"pot",i),"serve on time")
			if g.done: return
			if g.tray[i]<0 and g.loaded<5: check(V.input(r,"pot",i),"load pot")
		check(V.input(r,"stir"),"cook a beat")
	check(false,"kitchen did not finish")

func jobs():
	var standard=fresh(false)
	var service=start(standard,"cook")
	var before=standard.s.energy
	kitchen(standard)
	check(service.score==5 and standard.s.energy==before+8,"employee meal in standard mode")
	finish(standard,"cook")
	for n in range(1,81):
		var r=fresh(true,n)
		var g=start(r,"cook")
		check(not V.input(r,"stir") and not V.input(r,"pot",3),"invalid pot or empty stove")
		var prior=r.hunger()
		kitchen(r)
		check(g.done and g.score==5 and g.beats<=8 and g.pay==35,"three pots can finish in eight beats")
		check(r.hunger()==mini(prior+32,100) and r.s.pilot.today_extra==35 and r.s.money==321,"cash and staff meal")
		finish(r,"cook")
		visit(r,2)
		check(not V.begin(r,"mix") and r.gig_used() and not r.begin_shift("freelance"),"no second paid job")
		r=fresh(true,n)
		g=start(r,"mix")
		for j in 5:
			check(V.input(r,"flavor",g.orders[j]),"pick drink")
			g.elapsed=g.marks[j]/48.0
			check(V.input(r,"stop"),"on target")
		check(g.score==5 and g.pay==50 and r.s.money==336 and r.s.pilot.today_extra==50,"bar wages")
		finish(r,"mix")
	var r=fresh()
	var g=start(r,"cook")
	V.input(r,"pot",0)
	for j in V.BEATS: V.input(r,"stir")
	check(not V.input(r,"stir") and V.input(r,"pot",0) and g.done and g.pay==3,"overcooked at closing")
	finish(r,"cook")
	r=fresh()
	g=start(r,"mix")
	V.input(r,"flavor",(g.orders[0]+1)%4)
	g.elapsed=g.marks[0]/48.0
	check(V.input(r,"stop") and g.score==0 and g.round==1,"wrong ingredient")
	check(V.leave(r) and g.pay==4 and not V.input(r,"stop"),"partial settlement")
	finish(r,"mix")

func boards():
	check(T.total([0,13,8])==21 and T.total([0,12,9])==21,"flexible ace")
	for n in range(1,25):
		var r=fresh(true,n)
		var g=start(r,"cards")
		for j in 10:
			if g.done: break
			V.input(r,"hit" if T.total(g.hands[0])<16 else "stand")
		check(g.done and g.pay==0 and r.s.money==283,"card showdown for mood")
		finish(r,"cards")
	var a=fresh()
	var board=start(a,"chess")
	check(V.input(a,"stone",60) and not V.input(a,"stone",60) and not V.input(a,"stone",-1),"legal stones only")
	check(board.grid.count(1)==1 and board.grid.count(2)==1,"AI reply")
	copy_run(a,"board")
	for k in 121:
		if board.done: break
		if not board.grid[k]: V.input(a,"stone",k)
	finish(a,"chess")
	for vector in [1,11,12,10]:
		var game=T.create("chess",RandomNumberGenerator.new())
		for j in 4: game.grid[16+j*vector]=1
		check(T.stone(game,16+4*vector)==1,"five in a row "+str(vector))
	a=fresh()
	var pool=start(a,"pool")
	check(V.input(a,"strike") and not V.input(a,"strike"),"one shot at a time")
	var contacts=[]
	var listen=func(kind,force):
		if force>0: contacts.append(kind)
	for j in 20: T.step(pool,.016,listen)
	var alt=copy_run(a,"pool in motion").s.venue_game
	for frame in 1000:
		if not pool.moving: break
		T.step(pool,.01,listen)
		T.step(alt,.01)
	check(pool==alt and not pool.moving,"repeatable pool physics")
	check("ball" in contacts,"feedback on actual impact")
	var pocket=T.create("pool",RandomNumberGenerator.new())
	pocket.balls[1]=T.POCKETS[1]+Vector2(0,29)
	pocket.speeds[1]=Vector2(0,-300)
	pocket.moving=true
	T.step(pocket,.035,listen)
	check(contacts.count("pocket")==1 and T.scored(pocket)==1,"one feedback cue on sinking a ball")
	for shot in 5:
		if pool.done: break
		pool.aim=Vector2(516,355)
		check(V.input(a,"strike"),"next shot")
		for tick in 500:
			if not pool.moving: break
			var result=T.step(pool,.04)
			if result: V.end_match(a,result)
	check(pool.done and (pool.shots==6 or T.scored(pool)==3),"pool end")
	finish(a,"pool")

func places():
	for k in V.RULES:
		for pilot in [true,false]:
			var r=fresh(pilot)
			check(not V.begin(r,k),"activity only on location "+k)
			var g=start(r,k)
			if k=="cook": V.input(r,"pot",1)
			if k=="mix": V.input(r,"flavor",2)
			if k=="collect": V.input(r,"found",1)
			if k=="scratch": g.scraped[12]=true
			var copy=copy_run(r,"during "+k)
			if not copy.s.venue_game: continue
			if not g.done:
				check(V.leave(copy) and V.leave(r) and r.s==copy.s,"early exit "+k)
			finish(r,k)
	for k in ["slots","scratch"]:
		var r=fresh()
		var sum=0
		for j in 3:
			var g=start(r,k)
			check(V.reveal(r) and not V.reveal(r),"one result")
			sum+=g.pay-g.cost
			check(r.s.money==286+sum,"net payout")
			finish(r,k)
		check(not V.begin(r,k),"daily limit")
	var r=fresh()
	var g=start(r,"collect")
	for j in [0,1,3,4,6,7]:
		check(V.input(r,"found",j) and not V.input(r,"found",j),"pick item once")
	check(g.pay==6 and r.s.money==292 and not r.gig_used(),"small survival income")
	finish(r,"collect")
	check(not V.begin(r,"collect"),"once per day")
	check(V.begin(r,"walk") and V.input(r,"park",0) and r.s.friends[0]==1,"park choice")
	finish(r,"walk")
	check(not V.begin(r,"walk"),"one daily encounter")

func routes():
	for pilot in [true,false]:
		var r=fresh(pilot)
		var first=[]
		for j in 3:
			City.doorstep(r.s,City.DELIVERY)
			var d=r.dispatch("express")
			if j: check(first!=d.stops,"new route on return")
			first=d.stops.duplicate()
			check(d.pay>=19 and d.pay<30 and r.take_delivery("express"),"regular courier pay")
			while r.s.courier:
				var stop=r.delivery_stop()
				r.spend_minutes(City.quote(r.s,stop).walk)
				City.doorstep(r.s,stop)
				check(r.deliver(),"handoff")
		City.doorstep(r.s,City.DELIVERY)
		check(not r.take_delivery("pickup") and r.s.delivery_count==3,"daily courier cap")
		check(r.s.money-r.s.opening<90,"courier income has limits")
		copy_run(r,"three deliveries")

func damaged_saves():
	for pilot in [true,false]:
		var r=fresh(pilot)
		start(r,"mix")
		var backup=r.s.duplicate(true)
		for field in ["activities","met","stall","friends","venue_game","office","hour"]:
			var broken=backup.duplicate(true)
			broken.erase(field)
			check(not r.load_state(broken) and r.s==backup,"reject missing "+field)
		for field in ["tray","orders","boil","marks","before"]:
			var broken=backup.duplicate(true)
			broken.venue_game[field]="invalid"
			check(not r.load_state(broken) and r.s==backup,"corrupt job "+field)
		var broken=backup.duplicate(true)
		broken.met=[1,1]
		check(not r.load_state(broken) and r.s==backup,"duplicate neighbor")
		check(r.load_state(backup) and r.s==backup,"recover from backup")

func _initialize():
	damaged_saves()
	housing()
	neighbors()
	jobs()
	boards()
	places()
	routes()
	print("NEIGHBORHOOD CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
