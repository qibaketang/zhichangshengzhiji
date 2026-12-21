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
	# Compare the same 0.29 s reaction with and without reading the gauge.
	# Also retain the variable-reaction profile as a separate difficulty check.
	var reactive_wins=0
	for profile in ["reactive","cautious","variable","variable_reactive"]:
		var variable=profile.begins_with("variable")
		var anticipate=profile in ["cautious","variable"]
		var times=[]
		for seed_value in 1000:
			var a=Fish.start(seed_value)
			var rng=RandomNumberGenerator.new()
			rng.seed=seed_value+1487
			var down=false
			while not a.result and a.elapsed<240:
				if Fish.open_phase(a.phase):
					if a.step==0: Fish.tick(a,.50,false)
					down=not anticipate or Fish.chance(a)<40
					Fish.tick(a,a.left,down)
				elif a.phase=="turn":
					if down:
						Fish.tick(a,rng.randf_range(.28,.50) if variable else .29,true)
						down=false
					if a.phase=="turn": Fish.tick(a,a.left,false)
				else: Fish.tick(a,a.left,false)
			if a.result=="win": times.append(a.elapsed)
		times.sort()
		var n=times.size()
		check(n>0,"some wins")
		if n==0: continue
		print("1000 RUNS ",profile," wins ",n," p05 ",times[int(.05*n)]," median ",times[int(.5*n)]," p95 ",times[int(.95*n)]," longest ",times[-1])
		var median=times[int(.5*n)]
		check(median>=55 and median<=75 if anticipate else median>=40 and median<=60,"shorter rounds")
		match profile:
			"reactive":
				reactive_wins=n
				check(n>=840 and n<=940,"fewer checks before finishing")
			"cautious": check(n>reactive_wins,"early releases reward anticipation")
			"variable": check(n>=660 and n<=780,"variable reaction with anticipation")
			"variable_reactive": check(n>=550 and n<=680,"variable reaction without anticipation")
	var expected=[0,0,2,4,7,10,15,22,30,40,55,70,85,100]
	check(Fish.ODDS==expected,"lower per-second chances")
	var counts={"feint":0,"normal":0,"quick":0,"snap":0}
	for point in [[0,180],[50,290],[100,400],[900,400]]:
		var split=counts.duplicate()
		for roll in range(1,10001): split[Fish.turn_kind(roll,point[0])]+=1
		check(split.feint==3000 and split.quick==2000 and split.snap==point[1] and split.normal==5000-point[1],"snap replaces normal only, capped after 100 s")
	var good=true
	var chances=true
	var frames=true
	for n in 10000:
		var a=Fish.start(n)
		var last_odds=0
		while Fish.open_phase(a.phase):
			last_odds=Fish.chance(a)
			chances=chances and last_odds==expected[a.step]
			Fish.tick(a,1.0,true)
		var bounds=Fish.TURNS[a.kind]
		counts[a.kind]+=1
		good=good and a.phase=="turn" and a.left>=bounds[0] and a.left<=bounds[1] and a.elapsed>=3 and a.elapsed<=14
		chances=chances and last_odds>0 and Fish.chance(a)==last_odds and Fish.valid(a)
		if n<100:
			var b=Fish.start(n)
			Fish.tick(a,80,true)
			while not b.result and b.elapsed<80: Fish.tick(b,.016,true)
			frames=frames and a.result==b.result and absf(a.elapsed-b.elapsed)<.0001 and absf(a.score-b.score)<.001
	print("10000 FIRST TURNS ",counts)
	check(abs(counts.feint-3000)<180 and abs(counts.normal+counts.snap-5000)<180 and abs(counts.quick-2000)<180 and counts.snap>100,"first turn mix")
	check(chances and good and frames,"gauge freezes, timing bounds and frame-independent results")
	var idle=Fish.start(54)
	Fish.tick(idle,900,false)
	check(idle.result=="" and idle.elapsed>899.99 and idle.score==0 and Fish.valid(idle),"no timeout even after long idle")
	for kind in ["normal","quick","snap","feint"]:
		var a=Fish.start(21)
		a.merge({"phase":"turn","step":10,"kind":kind,"turn_time":Fish.TURNS[kind][0],"elapsed":9.0,"chain":9.0,"best":9.0,"score":12.0},true)
		a.left=a.turn_time
		var b=a.duplicate()
		Fish.tick(a,a.left-.001,true)
		check(not a.result and a.phase=="turn" and a.score>12 and Fish.combo(a)==3,"still earning just before gaze")
		Fish.tick(a,.001,false)
		Fish.tick(b,b.left,true)
		if kind=="feint":
			check(a.phase=="suspect" and Fish.chance(a)==55 and a.chain==0 and a.feints==1 and a.checks==0,"feint, early release")
			check(b.phase=="suspect" and b.feints==1 and b.chain>9 and Fish.combo(b)==3 and not b.result,"call the bluff")
			Fish.tick(b,.99,true)
			check(Fish.chance(b)==55 and b.chain>10 and Fish.valid(b),"feint preserves risk and combo")
			for step in [2,13]:
				a.step=step
				for repeat in 2:
					a.merge({"phase":"turn","kind":"feint","turn_time":.5,"left":.5},true)
					Fish.tick(a,.5,false)
					check(Fish.open_phase(a.phase) and a.step==step and a.left==1.0,"repeated feints preserve low and full risk")
			Fish.tick(a,1.0,false)
			check(a.phase=="turn" and Fish.chance(a)==100,"guaranteed next roll at full risk")
		else:
			check(a.phase=="watch" and a.step==0 and Fish.chance(a)==0 and a.left>=1.2 and a.left<=2.0 and not a.result,"release one millisecond early")
			check(b.result=="caught" and b.phase=="watch" and b.snap_caught==(kind=="snap") and b.left>=1.2,"caught as soon as gaze lands")
			var c=a.duplicate()
			var points=c.score
			Fish.tick(c,0,true)
			check(c.result=="caught" and c.score==points,"same frame press caught")
			Fish.tick(a,a.left,false)
			Fish.tick(a,1.99,true)
			check(a.phase=="away" and Fish.chance(a)==0 and a.score>points,"two safe seconds after inspection")
	var a=Fish.start(6)
	a.score=99.99
	Fish.tick(a,1,true)
	check(a.result=="win" and a.score==100 and a.elapsed<.1,"finish as soon as full")
	for n in 9:
		a.chain=float(n)
		check(Fish.combo(a)==[1.,1.,1.4,1.4,1.8,1.8,2.4,2.4,3.][n],"combo")
	a=Fish.start(6)
	for step in 9:
		a.step=0
		Fish.tick(a,1.0,true)
	check(absf(a.score-16.2*Fish.RATE)<.001 and Fish.combo(a)==3.0,"score integrates each tier")
	var points=a.score
	Fish.tick(a,0,false)
	check(a.score==points and Fish.combo(a)==1,"release preserves points and resets streak")

func scoring():
	check(is_equal_approx(Fish.RATE*65.0,.84*100.0),"65 old points of effort fill the same 100-point gauge")
	for step in Fish.ODDS.size():
		var a=Fish.start(13)
		a.step=step
		a.chain=8.0
		var rate=.84*100.0/65.0*3.0*(1.0+Fish.ODDS[step]/100.0)
		check(is_equal_approx(Fish.points_per_second(a),rate),"gauge bonus stacks with combo")
		Fish.tick(a,.25,true)
		check(is_equal_approx(a.score,rate*.25),"visible rate matches actual score")
		Fish.tick(a,.25,false)
		check(is_equal_approx(a.score,rate*.25),"no bonus while working")

	# Cross a combo boundary and a gauge change in one frame.
	var a=Fish.start(13)
	a.chain=1.95
	a.step=1
	a.left=.1
	Fish.tick(a,.2,true)
	var expected=Fish.RATE*(.05+.05*1.4+.1*1.4*1.02)
	check(is_equal_approx(a.score,expected),"apply each bonus only for its own interval")
	a.merge({"phase":"turn","step":11,"kind":"feint","turn_time":.6,"left":.05,"chain":8.0},true)
	var before=a.score
	Fish.tick(a,.2,true)
	check(is_equal_approx(a.score-before,.2*Fish.RATE*3.0*1.7),"bonus continuous across a feint")
	a.merge({"phase":"turn","kind":"normal","turn_time":.7,"left":.1},true)
	Fish.tick(a,.1,false)
	Fish.tick(a,a.left,false)
	check(is_equal_approx(Fish.points_per_second(a),Fish.RATE),"inspection resets bonus")
	a.score=65.0
	Fish.tick(a,.1,true)
	check(not a.result and a.score>65.0,"65 displayed points do not end the game")
	a.score=99.8
	a.step=13
	a.chain=8.0
	var elapsed=a.elapsed
	Fish.tick(a,.5,true)
	check(a.result=="win" and a.score==100.0 and is_equal_approx(a.elapsed-elapsed,.2/(6.0*Fish.RATE)),"finish at 100 without overshooting")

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
	var legacy=old.duplicate(true)
	for k in ["kind","turn_time","feints"]: legacy.pilot.shift.erase(k)
	legacy.pilot.shift.merge({"phase":"watch","left":3.6,"step":10},true)
	var upgraded=Yunfan.new()
	check(upgraded.load_state(legacy) and upgraded.s.pilot.shift.step==0 and upgraded.s.pilot.shift.left==2.0,"upgrade 0.8.0 inspection")
	legacy.pilot.shift.merge({"phase":"turn","left":1.33,"exposure":.1},true)
	check(upgraded.load_state(legacy) and upgraded.s.pilot.shift.kind=="normal" and upgraded.s.pilot.shift.left==.9,"upgrade 0.8.2 turn")
	var bluff=old.duplicate(true)
	bluff.pilot.shift.merge({"phase":"turn","step":11,"kind":"feint","turn_time":.8,"left":.17,"elapsed":18.,"chain":17.,"best":17.},true)
	check(upgraded.load_state(bluff) and upgraded.s.pilot.shift==bluff.pilot.shift,"preserve pending feint and long combo")
	Fish.tick(upgraded.s.pilot.shift,.17,true)
	check(upgraded.s.pilot.shift.feints==1 and upgraded.s.pilot.shift.chain>17 and Fish.chance(upgraded.s.pilot.shift)==70,"saved feint cannot reroll")
	var snap=bluff.duplicate(true)
	snap.pilot.shift.merge({"kind":"snap","turn_time":.2},true)
	check(upgraded.load_state(snap) and upgraded.s.pilot.shift==snap.pilot.shift,"preserve pending snap")
	Fish.tick(upgraded.s.pilot.shift,.17,true)
	check(upgraded.s.pilot.shift.result=="caught" and upgraded.s.pilot.shift.snap_caught,"resumed snap has no extra grace")
	bluff.pilot.shift.step=0
	check(upgraded.load_state(bluff),"resume 0.9.0 turn with already cleared gauge")
	bluff.pilot.shift.kind="quick"
	check(not Yunfan.new().load_state(bluff),"reject corrupt turn duration")
	check(not r.finish_fish(),"cannot finish twice while running")
	var invalid=old.duplicate(true)
	invalid.pilot.shift.step=15
	check(not Yunfan.new().load_state(invalid),"reject invalid probability index")
	invalid=old.duplicate(true)
	invalid.pilot.shift.result="win"
	check(not Yunfan.new().load_state(invalid),"reject completed round")
	var b=saved.s.pilot.shift
	while not a.result:
		var hold=Fish.open_phase(a.phase)
		var delta=a.left
		Fish.tick(a,delta,hold)
		Fish.tick(b,delta,hold)
	check(a==b and a.result=="win","random state persists")
	var receipt=r.finish_fish()
	check(receipt.units==1 and receipt.due==730 and s.hour==11 and s.attended and s.done==1,"salary and delivery")
	check(s.journal[0].ends_with("功能开发"),"journal records the development task")
	check(not r.begin_fish() and not r.finish_fish() and r.gross()==730,"once per day and no double pay")
	check(r.begin_shift("regular"),"can keep working")
	check(s.pilot.shift.name=="处理工单","distinct ticket shift")
	var old_tickets=s.duplicate(true)
	old_tickets.pilot.shift.name="开发功能"
	check(upgraded.load_state(old_tickets) and upgraded.s.pilot.shift.name=="处理工单","resume previous ticket shift under new title")
	r=worker()
	s=r.s
	s.office.bonds[0][0]=2
	var rep=s.rep
	r.begin_fish()
	Fish.tick(s.pilot.shift,60,true)
	receipt=r.finish_fish()
	check(s.journal[0].ends_with("功能开发未通过检查，本次未交付。"),"failed development recorded without delivery")
	check(s.hour==11 and not s.attended and s.rep==rep-8 and r.trust(0)==1 and r.gross()==0 and not receipt.dismissed,"caught consequences")
	r=worker()
	r.s.rep=8
	r.begin_fish()
	Fish.tick(r.s.pilot.shift,60,true)
	check(r.finish_fish().dismissed and r.s.firm==-1 and r.s.zone!="office","dismissal")
	r=worker()
	r.s.pilot.base=100
	r.s.hour=18
	check(r.begin_fish(),"two hours before closing")
	Fish.tick(r.s.pilot.shift,1500,false)
	check(not r.finish_fish() and r.s.hour==18 and not r.s.attended and r.gross()==0,"no hidden timeout")
	check(Yunfan.new().load_state(r.s),"reload after more than 60 checks")
	r.s.pilot.shift.score=99.99
	while r.s.pilot.shift.phase!="away": Fish.tick(r.s.pilot.shift,r.s.pilot.shift.left,false)
	Fish.tick(r.s.pilot.shift,.1,true)
	check(r.finish_fish().units==1 and r.s.hour==20,"success after long idle")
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
	g.fish_round.merge({"phase":"turn","kind":"quick","turn_time":.4,"left":.1,"step":0},true)
	g.update_fish(.1)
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
	scoring()
	career()
	integration()
	await process_frame
	print("FISHING CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
