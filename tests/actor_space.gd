extends SceneTree

const Space=preload("res://scripts/actor_space.gd")
const Yunfan=preload("res://scripts/yunfan.gd")
const City=preload("res://scripts/data/city.gd")
var game
var checks=0
var failures=0

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<10: printerr("CONTACT FAIL ",label)

func office():
	game.preview_office()
	game.show_panel("")
	game.s.speed=0
	game.pointer=Vector2(-500,-500)

func movement(dt:float):
	office()
	for w in game.run.crowd.walkers:
		w.wait=4.0
		w.speed=0.0
		var feet=w.feet
		game.s.pos=Vector2(feet.x,680)
		for i in ceili(1.0/dt): game.indoor_tick(dt,Vector2.UP,false)
		var stopped=game.s.pos
		check(is_equal_approx(stopped.y,feet.y+Space.CONTACT_DEPTH) and not game.walking,"stop in front of resting coworker")
		for i in ceili(2.0/dt): game.indoor_tick(dt,Vector2.UP,true)
		check(game.s.pos==stopped and w.feet==feet and not game.walking,"holding forward stays still")
		game.indoor_tick(dt,Vector2.DOWN,false)
		check(game.s.pos.y>stopped.y,"free to move away")
	for dir in [-1,1]:
		for sprint in [true,false]:
			game.s.pos=game.allowed(Vector2(100 if dir>0 else 1436,545))
			var smooth=true
			for i in ceili(10.0/dt):
				var before=game.s.pos
				game.indoor_tick(dt,Vector2(dir,-1),sprint)
				var p=game.s.pos
				smooth=smooth and p.is_equal_approx(game.allowed(p)) and (p.x-before.x)*dir>=0
				smooth=smooth and before.distance_to(p)<=dt*(490 if sprint else 310)+.002
				if p.x==(1436 if dir>0 else 100): break
			check(smooth and game.s.pos.x==(1436 if dir>0 else 100),"slide both ways within speed limit "+str(dt))

func navigation(dt:float):
	for from in game.OFFICE:
		for i in game.OFFICE.size():
			game.arrived=-1
			game.s.pos=game.allowed(from[3])
			game.walk_to(i)
			for j in ceili(7.0/dt):
				game.indoor_tick(dt,Vector2.ZERO,false)
				if not game.auto_walk: break
			check(game.arrived==i and game.nearby()==i and absf(game.s.pos.x-game.OFFICE[i][3].x)<.1,"reach "+game.OFFICE[i][0])
			game.arrived=-1
	for x in [881,882,971,977,978,1061]:
		var point=Vector2(x,545)
		game.path_to(point)
		for j in ceili(5.0/dt):
			game.indoor_tick(dt,Vector2.ZERO,false)
			if not game.auto_walk: break
		check(not game.auto_walk and absf(game.s.pos.x-point.x)<.1 and game.s.pos.is_equal_approx(game.allowed(game.s.pos)) and game.arrived==-1,"ground target near contact")
	game.walk_to(0)
	game.indoor_tick(dt,Vector2.LEFT,false)
	check(not game.auto_walk and game.arrived==-1,"manual input cancels navigation")

func lanes():
	for district in City.WIDTH.size():
		var previous=[]
		var valid=true
		for frame in 1201:
			var time=frame/60.0
			for j in 4:
				var cycle=time*(.26+.033*j)+j*2.1+district
				var p=Space.street_walker(City.WIDTH[district],City.FEET[district],j,cycle)
				if not frame: previous.append(p)
				valid=valid and p.y==previous[j].y and City.FEET[district]-p.y>=Space.PASS_DEPTH
				valid=valid and p.distance_to(previous[j])<1.6
				previous[j]=p
		check(valid,"street walkers keep their lanes")

func roam(dt:float,team:bool):
	office()
	var crowd=game.run.crowd
	var initial=crowd.walkers[0].feet
	if team:
		game.s.track="lead"
		game.s.level=6
		game.run.sync_staff()
		check(crowd.walkers.size()==6 and crowd.walkers[0].feet==initial,"team joins without moving coworkers")
	var hero=game.s.pos
	var valid=true
	var paused=false
	var previous=crowd.walkers.map(func(w): return w.feet)
	game.pointer=crowd.walkers[0].click_rect().get_center()
	for frame in ceili(20.0/dt):
		game.indoor_tick(dt,Vector2.ZERO,false)
		valid=valid and game.s.pos==hero and hero.is_equal_approx(game.allowed(hero))
		for i in crowd.walkers.size():
			var w=crowd.walkers[i]
			valid=valid and previous[i].distance_to(w.feet)<=dt*102+.003
			valid=valid and absf(w.click_rect().get_center().x-w.feet.x)<=.501
			for j in i:
				var other=crowd.walkers[j]
				valid=valid and absf(w.feet.x-other.feet.x)>=Space.clearance(w,other)-.001
			if w.wait>0 and w.stride>0: paused=true
			previous[i]=w.feet
	check(valid and paused,"no jumps, overlap or pushing the idle player "+str(dt))
	for w in crowd.walkers:
		check(w.stride>1.0,"each walker moves even with parked mouse "+str(dt))
	if team:
		game.s.hour=18
		var manager=crowd.walkers[0]
		game.run.sync_staff()
		check(crowd.walkers.size()==3 and crowd.walkers[0]==manager,"only team leaves at 18")

func meet_player():
	var crowd=Space.new()
	var w=Space.Walker.new(Vector2(400,550),0,false)
	crowd.walkers.append(w)
	w.goal=Vector2(1000,550)
	w.pace=90
	var hero=Vector2(650,560)
	var stopped=false
	var valid=true
	for i in 360:
		var old=w.feet
		crowd.advance(1.0/60,hero,Vector2.ZERO)
		valid=valid and old.distance_to(w.feet)<1.701 and crowd.constrain(hero)==hero
		if w.wait>0 and w.feet.x>480: stopped=true
		if stopped and w.feet.x<450: break
	check(valid and stopped and w.feet.x<450,"walk up, yield, then walk away without snapping")

func schedules():
	office()
	var old=game.s.duplicate(true)
	old.pos=Vector2(971,545)
	check(game.run.load_state(old),"restore position in old contact area")
	game.s=game.run.s
	game.run.sync_staff()
	check(game.s.pos==old.pos and game.allowed(old.pos)==old.pos,"spawn around saved player")
	game.indoor_tick(1.0/60,Vector2.ZERO,false)
	check(game.s.pos==old.pos,"no correction on the next frame")
	game.s.day=6
	game.run.sync_staff()
	check(game.run.crowd.walkers.is_empty(),"empty office at weekend")
	game.s.day=3
	game.s.hour=20
	game.run.sync_staff()
	check(game.run.crowd.walkers.is_empty(),"empty office after closing")
	game.s.hour=9
	game.run.sync_staff()
	game.s.zone="home"
	game.run.sync_staff()
	check(game.run.crowd.walkers.is_empty(),"no invisible obstacles at home")
	var pilot=Yunfan.new(44)
	pilot.begin()
	pilot.s.zone="office"
	pilot.s.pos=old.pos
	pilot.sync_staff()
	for i in 300: pilot.crowd.advance(1.0/60,old.pos,Vector2.ZERO)
	check(pilot.crowd.walkers.size()==3 and pilot.crowd.walkers.all(func(w): return w.stride>0),"pilot uses roaming coworkers")

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	schedules()
	meet_player()
	for dt in [.12,1.0/30,1.0/60,1.0/144]:
		movement(dt)
		navigation(dt)
		roam(dt,false)
		roam(dt,true)
	lanes()
	game.queue_free()
	await process_frame
	print("CONTACT CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
