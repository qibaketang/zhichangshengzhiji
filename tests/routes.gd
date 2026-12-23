extends SceneTree
const Career=preload("res://scripts/career.gd")
const Board=preload("res://scripts/link_board.gd")
var failed=0
var count=0

func check(ok,message):
	count+=1
	if not ok:
		printerr("FAIL ",message)
		failed+=1

func migrations():
	for old in 5:
		var original=Career.new(1)
		original.join_company(0)
		var legacy=original.s.duplicate(true)
		for key in Career.Character.extra(): legacy.erase(key)
		legacy.merge({"version":2,"level":old,"won":old==4,"pending":1,"day":5,"deadline":9 if old else 0,"progress":4,"base_pay":1470,"zone":"office","trial":false},true)
		var copy=legacy.duplicate(true)
		var now=Career.new()
		check(now.load_state(legacy),"old state")
		check(now.s.level==[0,1,4,6,7][old] and now.s.track==("lead" if old>=2 else ""),"old level")
		check(legacy==copy and now.s.pending==1 and now.s.deadline==copy.deadline and now.accrued()==1470,"import unchanged")
		check(now.s.won==(old==4) and ("partner" in now.s.badges)==(old==4),"carry achievements")
		var next=Career.new()
		check(next.load_state(now.s) and next.s==now.s,"idempotent save")
	var future=Career.new().s
	future.version+=1
	check(not Career.new().load_state(future),"future version")
	var corrupt=Career.new().s
	corrupt.resume_level=5
	check(not Career.new().load_state(corrupt),"missing branch")
	check(Career.COMPANY_IDS.size()==Career.FIRMS.size(),"company profiles")
	var ids=[]
	for i in Career.FIRMS.size():
		var key=Career.COMPANY_IDS[i]
		check(not key in ids and key!="","unique ids")
		ids.append(key)
		for job in Career.Companies.OPENINGS[i]:
			check(Career.Professions.JOBS.has(job) and job in Career.JOB_IDS,"job references")

func circuits():
	var b=Board.new()
	for i in 768:
		b.start(i*617,i%8,i%6)
		check(not b.connected(),"initial route")
		b.assist()
		for cell in b.path:
			for j in 3:
				if b.tiles[cell]==b.solution[cell]: break
				b.turn(cell)
		check(b.connected(),"solution exists")

func employee(level:int=3,path:String=""):
	var r=Career.new(7)
	r.join_company(0,"dev")
	r.s.merge({"level":level,"track":path,"trial":false,"xp":420,"skill":88,"rep":94,"event_today":true},true)
	return r

func mobility():
	var r=employee(2)
	r.punch()
	r.perform("quiz",r.correct())
	r.promote()
	check(r.offer_active() and r.s.level==3,"invite")
	var pay=r.accrued()
	var offer=Career.COMPANY_IDS.find(r.s.headhunt.company)
	var salary=r.package_pay(offer,"dev")
	check(salary>=r.salary()+1000,"premium")
	check(r.join_company(offer,"dev") and r.salary()==salary and not r.s.trial,"accepted")
	check(r.s.handover and r.accrued()==pay and not r.offer_active(),"handover")
	r.punch()
	check(not r.s.clocked and not r.due() and not r.resign(),"no double attendance")
	r.settle()
	r.punch()
	r.perform("regular")
	check(r.accrued()==pay+int(salary/5.0),"new prorating")
	check(r.task() in Career.Tasks.ADVANCED or r.task() in Career.Tasks.TASKS[0],"technical quiz pool")
	r.take_project(false)
	check(r.s.deadline and not r.resign() and not r.join_company(0,"dev"),"project lock")
	r=employee(5,"expert")
	r.learn("architecture",80)
	var wage=r.salary()
	check(r.resign() and r.s.firm==-1,"resign")
	check(r.join_company(1,"design") and r.s.level==0,"new occupation")
	check(r.join_company(2,"dev") and r.s.level==5 and r.s.track=="expert","resume career")
	check(r.skill_rank("architecture")==4 and r.salary()>wage,"skills stay")
	r=employee(0)
	r.promote()
	r.s.day=r.s.headhunt.until-1
	r.s.hour=21
	r.settle()
	check(r.offer_active(),"last morning available")
	r.s.hour=16
	check(not r.offer_active(),"expired")
	r=employee(1)
	r.s.rival_day=1
	r.s.spotlight=2
	r.punch()
	r.perform("quiz",r.correct())
	var before=r.s.money
	r.perform("regular")
	if r.s.pending>=0: r.respond(1)
	r.perform("regular")
	check(r.s.rival_win and r.s.money==before+400 and r.targets()[0]==83,"contest paid once")

func branches():
	var r=employee()
	r.promote("expert")
	check(r.s.level==3 and not r.qualifies(),"missing skill")
	r.learn("architecture",8)
	r.promote("lead")
	check(r.s.level==3,"wrong branch")
	r.promote()
	check(r.s.level==3,"explicit choice required")
	r.promote("expert")
	check(r.s.level==4 and r.expert()==1,"expert")
	r.punch()
	r.perform("quiz",r.correct())
	check(r.s.done==3,"extra output")
	check(not r.switch_track(),"same day switch")
	r.settle()
	check(not r.switch_track(),"skill gate")
	r.train(2)
	check(not r.train(1) and r.switch_track(),"train and switch")
	check(r.s.level==4 and r.team_size()==2 and not r.switch_track(),"management")
	r.punch()
	r.perform("regular")
	if r.s.pending>=0: r.respond(1)
	r.perform("regular")
	check(r.s.done==3 and r.s.team_help,"once daily")
	r.settle()
	check(not r.switch_track(),"month cooldown")
	r=employee(6,"expert")
	r.learn("architecture",100)
	r.learn("team",100)
	r.promote()
	check(r.s.result=="win" and r.s.last_ending=="legend","legend")
	r.s.result=""
	r.settle()
	var cash=r.s.money
	check(r.switch_track() and r.s.result=="win" and r.s.last_ending=="partner","double ending")
	check(r.s.money==cash and "legend" in r.s.badges and "partner" in r.s.badges,"no double bonus")
	r.s.result=""
	r.s.day=8
	r.s.reviewed=false
	var points=r.s.points
	check(r.switch_track() and not r.s.result and r.s.points==points,"no duplicate endings")

func _initialize():
	migrations()
	circuits()
	mobility()
	branches()
	print("ROUTE CHECKS ",count," FAILURES ",failed)
	quit(1 if failed else 0)
