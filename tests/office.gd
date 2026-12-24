extends SceneTree
const Career=preload("res://scripts/career.gd")
var checks=0
var failed=0

func check(ok,what):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL: ",what)

func employed(firm=0,job="dev",day=1):
	var r=Career.new(44)
	r.s.money=850
	check(r.join_company(firm,job),"hired")
	r.s.zone="office"
	r.s.day=day
	r.s.hour=9
	r.punch()
	return r

func reload_run(r):
	var copy=Career.new(7)
	check(copy.load_state(r.s) and copy.s==r.s,"same state after load")
	return copy

func exercise_office():
	var people=[]
	for firm in 3:
		for job in Career.Companies.OPENINGS[firm]:
			var r=employed(firm,job)
			for i in 3:
				if r.coworker(i) not in people: people.append(r.coworker(i))
			var s=r.s
			check(not r.decide("desk",0) and not r.decide("late",0) and not r.decide("news",0),"morning locks")
			check(not r.accept_request("invest") and not r.accept_request("bogus"),"no locked or unknown bid")
			check(r.accept_request("pair") and s.bonus==1000 and s.deadline==2 and s.project_goal==4,"pair offer")
			check(not r.resign() and not r.join_company((firm+1)%3,"dev"),"no abandoning order")
			check(not r.accept_request("solo") and r.trust(1)==2,"exclusive offer")
			r.hire_support()
			check(s.progress==0,"no outside support")
			r.perform("quiz",r.correct())
			check(s.progress==2 and s.done==2,"work counts twice")
			check(r.decide("1",1) and s.completed==1 and not s.deadline,"co-worker finish")
			check(s.money==1850 and s.xp>=56 and r.trust(0)==2 and r.trust(1)==2,"reward and bonds")
			check(not r.decide("0",0) and not r.decide("1",1),"one daily chat")
			s.level=1
			r.take_project(false)
			check(not s.deadline,"cannot stack")
			s.day=3
			check(not r.accept_request("solo"),"monthly limit")
			r.take_project(false)
			check(s.deadline==5 and not r.accept_request("pair"),"standard project retained")
			r.close_project()
			r=reload_run(r)
			for d in range(1,6):
				for option in 2:
					r=employed(firm,job,d)
					r.s.attended=true
					r.s.paid=true
					r.s.hour=13
					var event_id=r.scene_id()
					check(r.decide("news",option),"available headline")
					check(not r.decide("news",1-option),"single vote")
					r=reload_run(r)
					if event_id==2 and option==0:
						if job=="dev": check(r.offer_active(),"job offer")
						else: check(r.s.money==1510,"consultant welcome")
					var next=r.next_workday()
					var xp=r.s.xp
					var rep=r.s.rep
					var promise=r.s.office.follow
					if promise:
						check(r.s.office.tomorrow==next,"follow date")
						while r.s.day<next:
							r.settle()
							r.s.unread=false
						check(not r.s.office.follow,"follow delivered")
						if promise=="rival": check(r.s.xp==xp+24,"rival")
						if promise=="assist":
							check(r.s.office.assistant,"assistant present")
							r.punch()
							r.perform("regular")
							check(r.s.done==2 and not r.s.office.assistant,"first unit")
						if promise=="credit": check(r.s.rep==rep+5,"credit returned")
						if promise=="blame": check(r.s.rep==rep-6,"consequence")
						if promise=="fee": check(r.s.income==480,"next workday fee")
						var amount=r.s.money
						r=reload_run(r)
						r.office_morning()
						check(r.s.money==amount,"no double payment")
	check(people.size()==9,"distinct characters")

func careers():
	var r=employed()
	check(not r.decide("0",1) and r.decide("0",0),"trust gate")
	r.s.day+=1
	check(r.decide("0",0) and r.trust(0)==3,"trust acquired")
	r.s.day+=1
	check(r.decide("0",1) and r.targets()[0]==50 and r.trust(0)==1,"recommendation")
	r.s.xp=50
	r.s.skill=5
	r.s.trial=false
	r.promote()
	check(r.s.level==1 and not r.s.office.referral and r.targets()[0]==110,"one promotion")
	r.s.energy=68
	check(r.decide("desk",0) and r.s.energy==80 and not r.decide("desk",0),"own workstation")
	r.s.day+=1
	r.s.hour=9
	check(r.decide("2",0) and r.trust(2)==2,"rival practice")
	r.s.day+=1
	r.change_trust(2,1)
	var before=r.s.money
	check(r.decide("2",1) and r.s.money==before+420 and r.trust(2)==1,"joint client")
	r.change_trust(0,99)
	check(r.trust(0)==4,"trust cap")
	r.s.office.referral=true
	check(r.join_company(1,"dev") and r.trust(0)==1 and not r.s.office.referral,"fresh department")
	r.s.day=8
	r.s.shifted=false
	check(r.join_company(0,"dev") and r.trust(0)==4,"return remembers trust")
	for track in ["lead","expert","design"]:
		r=employed(1,"design" if track=="design" else "dev")
		r.s.level=4
		if track!="design": r.s.track=track
		check(r.accept_request("solo") and r.decide("desk",1),"dispatch")
		check(r.s.progress==(2 if track=="expert" else 3) and not r.s.done,"project only")
		check(not r.aid() and not r.decide("desk",1),"team time spent")
	r=employed()
	r.s.attended=true
	r.s.hour=17
	check(r.accept_request("solo")==false,"late for requests")
	check(r.decide("late",0) and r.s.money==1210 and r.s.hour==19 and r.s.energy==78 and not r.decide("late",0),"overtime")
	r=employed()
	r.s.attended=true
	r.s.hour=18
	r.s.minute=1.0
	check(not r.decide("late",0) and not r.decide("late",1) and r.s.money==850,"late cutoff")
	r.s.minute=0
	check(r.decide("late",1) and r.s.money==850,"decline overtime")
	for slot in 3:
		r=employed(0,"dev",slot+1)
		r.s.hour=12
		r.s.attended=true
		var regular=r.headline()[1]
		r.change_trust(2-slot,2)
		check(regular!=r.headline()[1] and r.decide("news",1 if slot==2 else 0),"trusted alternative")
		if slot==0: check(r.s.xp==35 and r.trust(2)==2,"stage offered")
		if slot==1: check(r.s.rep==68 and r.s.hour==12,"email rescued")
		if slot==2: check(r.s.money==1610 and r.trust(0)==2,"counteroffer")
	r=employed()
	r.s.zone="town"
	check(not r.accept_request("solo") and not r.decide("1",0),"no remote work")
	r.s.zone="office"
	r.s.money=50
	check(not r.decide("1",0),"lunch funds")
	r.s.money=60
	check(r.decide("1",0) and r.s.money==0 and r.trust(1)==2,"lunch")

func finance():
	var r=employed()
	r.s.level=2
	var bond=r.bid("invest").bond
	check(not r.accept_request("invest") and r.s.money==850,"no cash for guarantee")
	r.s.money=12000
	var baseline=r.surplus()
	check(r.accept_request("invest") and r.s.money==12000-bond and r.surplus()==baseline,"bond is locked capital")
	var bonus=r.s.bonus
	r=reload_run(r)
	r.progress_project(12)
	check(r.s.money==12000+bonus and r.surplus()==baseline+bonus and not r.s.office.bond,"bond released once")
	r.progress_project(10)
	check(r.s.money==12000+bonus,"no repeat")
	r=employed(0,"dev",5)
	r.s.money=18000
	r.s.level=2
	r.s.paid=true
	check(r.accept_request("invest") and r.s.deadline==8,"deadline skips weekend")
	r.settle()
	check(not r.decide("desk",0),"weekend block")
	r.settle()
	r.settle()
	check(r.s.unread and r.s.period.opening_assets==bond and r.surplus()==0,"cross-month guarantee")
	r.s.unread=false
	r.s.paid=true
	r=reload_run(r)
	r.settle()
	check(r.s.day==9 and not r.s.deadline and r.s.rep==30 and r.surplus()==-bond-108 and not r.s.office.bond,"forfeit once")
	r=employed()
	r.accept_request("solo")
	r.s.rep=0
	r.check_end()
	check(r.s.firm<0 and not r.s.office.kind and not r.s.deadline,"dismissal clears order")
	r=employed()
	r.s.attended=true
	r.s.paid=true
	r.s.hour=12
	r.decide("news",1)
	check(r.resign() and not r.s.office.follow,"promises expire on departure")

func migration():
	var r=employed()
	r.s.level=1
	r.take_project(false)
	var old=r.s.duplicate(true)
	old.erase("office")
	old.version=5
	check(r.load_state(old) and r.s.version==8 and r.s.deadline==3 and not r.s.office.kind,"v5 ordinary project")
	check(not old.has("office") and old.version==5,"v5 not overwritten")
	for key in ["bonds","kind","referral","follow","bond"]:
		var corrupt=r.s.duplicate(true)
		corrupt.office[key]={"bonds":[[],[],[]],"kind":"other","referral":3,"follow":"ghost","bond":120}[key]
		check(not r.load_state(corrupt),"reject corrupt "+key)

func scenarios():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var baseline=game.s.duplicate(true)
	for path in ["solo","pair","skip","skip_market"]:
		game.preview_office()
		var r=game.run
		var s=r.s
		check(r.schedule()[1].left==-500,"rent pressure")
		check(r.accept_request("skip" if path=="skip_market" else path),"demo choice")
		if path.begins_with("skip"): check(not r.accept_request("solo"),"decline today")
		r.perform("quiz",r.correct())
		if path=="pair": check(r.decide("1",1) and s.money==1600,"pair with help")
		if path=="solo":
			r.perform("regular")
			r.perform("team")
			check(s.progress==4 and s.money==600,"solo day one")
		if path=="skip_market":
			r.perform("regular")
			if s.pending>=0: r.respond(1)
			check(r.decide("news",1),"consultancy")
			r.spend_minutes(game.City.quote(s,game.City.MARKET).walk)
			game.City.doorstep(s,game.City.MARKET)
			if s.hour<17: check(r.wait_for_market(),"wait for market")
			# In the rain, choose a smaller lot at a regular price and leave when sold out.
			check(r.open_stall(12,15),"night market")
			for hour in 3:
				if not s.stall.stock:
					check(r.close_stall(),"close when sold out")
					break
				check(r.sell_hour(15,1),"pitch to passers-by")
			check(r.job_receipt.sold==12 and r.job_receipt.revenue-r.job_receipt.cost==36,"rainy day net")
		if s.pending>=0: r.respond(1)
		r.settle()
		check(s.day==4,"rent day")
		s.zone="office"
		r.punch()
		r.perform("quiz",r.correct())
		if path=="solo": r.perform("regular")
		if s.pending>=0: r.respond(1)
		r.settle()
		check(s.day==5,"rent settlement")
		if path=="solo": check(s.money==1500 and s.completed==1,"solo net")
		if path=="pair": check(s.money==500 and s.completed==1,"pair net")
		if path=="skip": check(r.overdue()==500 and not s.result,"rent grace")
		if path=="skip_market": check(not r.overdue(),"alternative route")
		print("OFFICE ",path," D5 cash ",s.money," overdue ",r.overdue()," rep ",s.rep," xp ",s.xp)
		game.activate("preview_end")
		check(game.s==baseline,"preview isolated")
	game.queue_free()

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func start():
	exercise_office()
	careers()
	finance()
	migration()
	scenarios()
	print("OFFICE CHECKS ",checks," FAILURES ",failed)
	quit(1 if failed else 0)
