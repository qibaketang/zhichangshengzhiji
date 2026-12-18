extends SceneTree
const Fish=preload("res://scripts/fishing.gd")
const Yunfan=preload("res://scripts/yunfan.gd")
var failures=0
var checks=0

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func check(ok,desc):
	checks+=1
	if not ok:
		failures+=1
		if failures<=15: printerr("FAIL ",desc)

func timing():
	var times=[]
	var losses=0
	var low=0
	var high=0
	for seed_value in 1000:
		var a=Fish.start(seed_value)
		while not a.result:
			if a.phase=="away" and a.step==0: Fish.tick(a,0.28,false)
			var odds=Fish.chance(a)
			Fish.tick(a,a.left,a.phase=="away" and odds<56)
			if a.phase=="turn":
				if odds<10: low+=1
				if odds>=56: high+=1
		if a.result!="win": losses+=1
		times.append(a.elapsed)
	times.sort()
	print("1000 RUNS p05 ",times[50]," median ",times[500]," p95 ",times[950]," longest ",times[-1]," timeout ",losses)
	check(times[50]>=120 and times[950]<=175 and losses<10,"two to three minutes")
	check(low>0 and high>0,"both surprise and late turns")
	for n in 100:
		var a=Fish.start(n)
		var b=a.duplicate()
		Fish.tick(a,15.0,true)
		while not b.result: Fish.tick(b,.016,true)
		check(a.result=="caught" and b.result=="caught" and absf(a.elapsed-b.elapsed)<.0001 and absf(a.score-b.score)<.001,"frame independent detection")
	var idle=Fish.start(54)
	Fish.tick(idle,200,false)
	check(idle.result=="timeout" and idle.elapsed==180.0 and idle.score==0,"idle timeout")
	var a=Fish.start(33)
	a.step=11
	Fish.tick(a,1,true)
	check(a.phase=="turn" and absf(a.left-.5)<.001,"forced turn")
	Fish.tick(a,.49,true)
	Fish.tick(a,.02,false)
	check(a.phase=="watch" and not a.result and a.chain==0,"last moment release")
	Fish.tick(a,0,true)
	check(a.result=="caught","short clicks during inspection count")
	a=Fish.start(6)
	a.score=99.99
	Fish.tick(a,1,true)
	check(a.result=="win" and a.score==100 and a.elapsed<.1,"finish as soon as full")
	for n in 7:
		a.chain=float(n)
		check(Fish.combo(a)==[1.,1.,1.3,1.3,1.6,1.6,2.][n],"combo")

func worker():
	var r=Yunfan.new(43)
	r.begin()
	r.s.zone="office"
	r.punch()
	r.s.hour=9
	return r

func career():
	var r=worker()
	var s=r.s
	check(r.begin_fish() and not r.begin_fish() and not r.begin_shift("regular"),"mutual exclusion")
	var a=s.pilot.shift
	Fish.tick(a,.65,true)
	var old=s.duplicate(true)
	check(not r.finish_fish() and s==old,"no early settlement")
	var saved=Yunfan.new()
	check(saved.load_state(old) and saved.s==s,"save mid-round")
	var invalid=old.duplicate(true)
	invalid.pilot.shift.step=15
	check(not Yunfan.new().load_state(invalid),"reject invalid probability index")
	invalid=old.duplicate(true)
	invalid.pilot.shift.result="win"
	check(not Yunfan.new().load_state(invalid),"reject completed round")
	var b=saved.s.pilot.shift
	while not a.result:
		var hold=a.phase=="away"
		var delta=a.left
		Fish.tick(a,delta,hold)
		Fish.tick(b,delta,hold)
	check(a==b and a.result=="win","random state persists")
	var receipt=r.finish_fish()
	check(receipt.units==1 and receipt.due==730 and s.hour==11 and s.attended and s.done==1,"salary and delivery")
	check(not r.begin_fish() and not r.finish_fish() and r.gross()==730,"once per day and no double pay")
	check(r.begin_shift("regular"),"can keep working")
	r=worker()
	s=r.s
	s.office.bonds[0][0]=2
	var rep=s.rep
	r.begin_fish()
	Fish.tick(s.pilot.shift,16,true)
	receipt=r.finish_fish()
	check(s.hour==11 and not s.attended and s.rep==rep-8 and r.trust(0)==1 and r.gross()==0 and not receipt.dismissed,"caught consequences")
	r=worker()
	r.s.rep=8
	r.begin_fish()
	Fish.tick(r.s.pilot.shift,16,true)
	check(r.finish_fish().dismissed and r.s.firm==-1 and r.s.zone!="office","dismissal")
	r=worker()
	r.s.pilot.base=100
	r.s.hour=18
	check(r.begin_fish(),"two hours before closing")
	Fish.tick(r.s.pilot.shift,181,false)
	receipt=r.finish_fish()
	check(receipt.rep==0 and not r.s.attended and r.s.hour==20 and r.gross()==0,"timeout no salary")
	r=worker()
	r.s.pilot.base=100
	r.s.hour=19
	check(not r.begin_fish(),"after deadline")
	r=worker()
	r.s.pilot.base=0
	check(not r.begin_fish(),"cannot start hungry")
	r=worker()
	r.s.done=2
	r.begin_fish()
	r.s.pilot.shift.score=99.99
	Fish.tick(r.s.pilot.shift,.1,true)
	check(r.finish_fish().due==780 and r.s.paid and r.s.wages==1,"bonus for hitting quota")

func integration():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	var prefix="user://qa-fish-%d"%Time.get_ticks_usec()
	g.pilot_save=prefix+".pilot"
	g.save_path=prefix+".main"
	g.testing=false
	g.sound=false
	var baseline=g.s.duplicate(true)
	g.activate("fish_demo")
	g.activate("fish_go")
	g.hold_fish(1,true)
	g.hold_fish(2,true)
	g.hold_fish(1,false)
	check(g.fish_keys==2,"both controls")
	g.update_fish(.08)
	g.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.panel=="fish_pause" and g.fish_keys==0 and g.fish_round.chain==0,"pause on focus loss")
	g.activate("fish_leave")
	check(g.s==baseline and not FileAccess.file_exists(g.save_path) and not FileAccess.file_exists(g.pilot_save),"demo isolated")
	g.activate("pilot")
	g.activate("pilot_quick")
	g.at_stop(2)
	g.enter_place(0)
	g.activate("punch")
	g.activate("do_fish")
	check(g.panel=="fish_ready" and g.run.fish_block()=="","brief free to cancel")
	g.activate("fish_go")
	g.hold_fish(1,true)
	for i in 5: g.update_fish(.1)
	g.pause_fish()
	var copy=g.fish_round.duplicate(true)
	g.activate("fish_leave")
	g.activate("pilot")
	g.activate("pilot_resume")
	check(g.panel=="fish_pause" and g.fish_round==copy and g.fish_keys==0,"resume paused from disk")
	g.activate("fish_go")
	g.hold_fish(2,true)
	for i in 140:
		if g.panel=="fish": g.update_fish(.1)
	check(g.panel=="fish_end" and g.fish_round.result=="caught" and not g.s.pilot.shift,"settled")
	var rep=g.s.rep
	g.activate("fish_leave")
	g.activate("pilot_exit")
	g.activate("pilot")
	g.activate("pilot_resume")
	check(g.s.rep==rep and g.run.fish_block()!="" and not g.s.pilot.shift,"no repeated losses")
	g.activate("pilot_exit")
	for suffix in [".pilot",".pilot.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+suffix))
	g.testing=true
	g.queue_free()

func start():
	timing()
	career()
	integration()
	await process_frame
	print("FISHING CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
