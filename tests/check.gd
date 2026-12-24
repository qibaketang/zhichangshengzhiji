extends SceneTree
const Career=preload("res://scripts/career.gd")
var fails=0
var checks=0
func check(value,msg):
	checks+=1
	if not value:
		fails+=1
		printerr("FAILED: ",msg)
func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func act(r,id):
	if r.reason(id)!="":return
	r.perform(id,r.correct())
	if r.s.pending>=0:
		var event=r.event()
		r.respond(0 if (event[2][1]>=0 and r.s.energy>=20) or event[3][1]+r.s.money<0 else 1)
		check(r.s.pending<0,"resolve affordable event")
	check(r.s.money>=0 and r.s.energy>=0 and r.s.energy<=100 and r.s.mood>=0 and r.s.mood<=100,"stat bounds")
	check(r.s.hour<=22,"day bounds")
func campaign(i,seed_value,path=""):
	var r=Career.new(seed_value)
	r.join_company(i,"dev" if path else "")
	for d in range(84):
		var s=r.s
		if not r.weekend():
			r.punch()
			if s.mood<50: act(r,"rest")
			act(r,"quiz")
			if r.due(): act(r,"regular")
			if r.due(): act(r,"regular")
			check(s.paid,"quota not met on day %s, %s"%[s.day,i])
			act(r,"team")
			if s.energy<30: act(r,"break")
			act(r,"regular")
			if s.energy>=30: act(r,"regular")
			if r.qualifies() and s.hour<20:
				r.promote(path if path else "lead")
				if s.won: break
		else:
			check(r.reason("regular")!="" and not r.due(),"weekend")
			act(r,"side")
			act(r,"study")
			act(r,"rest")
		if r.weekday()==2 and r.pressure().level and r.salary_limit(): r.draw_salary()
		r.settle()
		s.unread=false
		if s.result!="":break
	check(r.s.result=="win" and r.s.level==r.final_level(),"campaign %s, %s, %s"%[i,r.s.day,r.s.result])
	if seed_value==7: print("campaign ",r.firm()[0]," ",r.title()," day ",r.s.day," funds ",r.s.money," earned days ",r.s.wages)

func start():
	for i in 3:
		for value in range(1,22):
			campaign(i,value,"expert")
			campaign(i,value,"lead")
			if i!=0: campaign(i,value)
	var contract=Career.new(10)
	contract.join_company(0)
	contract.take_project(false)
	check(contract.s.deadline==0,"contract lock")
	contract.s.level=1
	contract.s.money=2000
	contract.s.day=5
	contract.punch()
	contract.take_project(false)
	check(contract.s.deadline==9,"Friday -> Tuesday")
	contract.hire_support()
	contract.hire_support()
	check(contract.s.money==1840 and contract.s.progress==2,"single support")
	act(contract,"quiz")
	act(contract,"team")
	check(contract.s.progress==5,"task and team progress")
	contract.settle()
	check(contract.project_reason()!="","weekend support")
	contract.settle()
	contract.settle()
	contract.s.unread=false
	contract.punch()
	act(contract,"quiz")
	var gold=contract.s.money
	contract.hire_support()
	check(contract.s.money==gold+250 and contract.s.deadline==0 and contract.s.completed==1,"payout")
	check(contract.project_reason()!="","cooldown")
	contract.s.day=10
	contract.take_project(true)
	check(contract.s.penalty==24 and contract.s.project_goal==13,"stretch")
	contract.s.day=contract.s.deadline
	contract.s.paid=false
	check(contract.loss_tonight()==49,"combined penalties")
	var rep=contract.s.rep
	contract.settle()
	check(contract.s.rep==rep-49 and contract.s.deadline==0,"late project")
	var job=Career.new(55)
	job.join_company(0)
	job.punch()
	act(job,"quiz")
	var paid=job.s.money
	act(job,"regular")
	check(job.s.wages==1 and job.s.money==paid,"one payment per day")
	check(job.reason("quiz")!="","challenge cooldown")
	job=Career.new(123)
	job.join_company(2)
	job.punch()
	job.perform("quiz",(job.correct()+1)%3)
	check(job.s.done==0 and job.s.rep==55,"wrong answer")
	for i in 3: job.settle()
	check(job.s.firm==-1 and job.s.result=="" and job.s.dismissed==1,"dismissal")
	job=Career.new(13)
	for i in 16:
		job.settle()
		job.s.unread=false
	check(job.s.result=="broke" and job.s.money==0,"bankruptcy")
	job=Career.new(1)
	job.s.money=850
	job.buy(0)
	job.buy(0)
	check(job.s.money==390 and job.s.upgrades.size()==1,"buy once")
	job.s.hour=23
	check(job.reason("study")!="" and job.reason("coffee")=="","24:00")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.save_path="user://qa-%d.bin"%Time.get_ticks_usec()
	game.activate("begin")
	game.activate("skip")
	game.activate("depart")
	game.activate("close")
	game.testing=false
	game.sound=false
	game.open_map(3)
	game.activate("walk_route")
	for t in 465: game._process(1.0/60)
	check(game.panel=="offer" and game.selected==1,"auto navigation")
	game.activate("interview")
	game.activate("reply1")
	check(game.s.zone=="office" and game.s.firm==1,"enter office")
	game.activate("go0")
	for t in 100: game._process(1.0/60)
	check(game.panel=="work","auto walk to station")
	game.activate("punch")
	game.activate("do_quiz")
	check(game.panel=="quiz","challenge UI")
	game.activate("answer"+str(game.run.correct()))
	check(game.panel=="feedback" and game.s.paid,"quiz feedback")
	game.persist()
	check(game.saved_ok,"save")
	var snapshot=game.s.duplicate(true)
	game.s.hour=19
	game.restore()
	check(game.s==snapshot and game.s==game.run.s,"restore")
	var broken=FileAccess.open(game.save_path,FileAccess.WRITE)
	broken.store_var("invalid")
	broken.close()
	game.s.hour=20
	game.restore()
	check(game.s==snapshot,"backup")
	for path in [game.save_path,game.save_path+".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.testing=true
	game.activate("next")
	if game.s.pending>=0: game.activate("choice1")
	game.activate("go3")
	for t in 120: game._process(1.0/60)
	check(game.s.zone=="town","exit")
	game.open_map(0)
	game.activate("walk_route")
	for t in 462: game._process(1.0/60)
	check(game.s.zone=="home","enter apartment")
	game.activate("go2")
	for t in 180: game._process(1.0/60)
	check(game.panel=="sleep","bed")
	game.activate("settle")
	check(game.s.day==2 and game.panel=="morning" and game.s.hour==8,"next day")
	print("CHECKS ", checks, " FAILURES ", fails)
	quit(1 if fails else 0)
