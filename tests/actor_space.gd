extends SceneTree

const Space=preload("res://scripts/actor_space.gd")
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

func movement(dt:float):
	for feet in Space.COLLEAGUES:
		game.s.pos=Vector2(feet.x,680)
		for i in ceili(1.0/dt): game.indoor_tick(dt,Vector2.UP,false)
		var stopped=game.s.pos
		check(stopped.y==feet.y+Space.CONTACT_DEPTH and not game.walking,"stopped in front of coworker")
		for i in ceili(2.0/dt): game.indoor_tick(dt,Vector2.UP,true)
		check(game.s.pos==stopped and not game.walking,"holding forward stays still")
		game.indoor_tick(dt,Vector2.DOWN,false)
		check(game.s.pos.y>stopped.y,"free to move away")
	for dir in [-1,1]:
		for sprint in [true,false]:
			game.s.pos=game.allowed(Vector2(100 if dir>0 else 1436,545))
			var smooth=true
			for i in ceili(7.0/dt):
				var before=game.s.pos
				game.indoor_tick(dt,Vector2(dir,-1),sprint)
				var p=game.s.pos
				smooth=smooth and p==game.allowed(p) and (p.x-before.x)*dir>=0
				smooth=smooth and before.distance_to(p)<=dt*(490 if sprint else 310)+.002
				if p.x==(1436 if dir>0 else 100): break
			check(smooth and game.s.pos.x==(1436 if dir>0 else 100),"slide both ways within speed limit "+str(dt))

func navigation(dt:float):
	for from in game.OFFICE:
		for i in game.OFFICE.size():
			game.arrived=-1
			game.s.pos=from[3]
			game.walk_to(i)
			for j in ceili(5.0/dt):
				game.indoor_tick(dt,Vector2.ZERO,false)
				if not game.auto_walk: break
			check(game.arrived==i and game.s.pos==game.OFFICE[i][3],"reach "+game.OFFICE[i][0])
			game.arrived=-1
	for x in [881,882,971,977,978,1061]:
		var point=Vector2(x,545)
		game.path_to(point)
		for j in ceili(5.0/dt):
			game.indoor_tick(dt,Vector2.ZERO,false)
			if not game.auto_walk: break
		check(not game.auto_walk and game.s.pos==game.allowed(point) and game.arrived==-1,"ground target near contact")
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
	for j in 3:
		var valid=true
		for frame in 1201:
			var p=Space.teammate(j,frame/60.0)
			valid=valid and Space.ROOM_MIN.y-p.y>=Space.PASS_DEPTH
			for feet in Space.COLLEAGUES: valid=valid and absf(feet.x-p.x)>90.0
		check(valid,"team keeps clear of stationary coworkers")

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.preview_office()
	game.show_panel("")
	game.s.speed=0
	var old=game.s.duplicate(true)
	old.pos=Vector2(1436,545)
	check(game.run.load_state(old),"restore a position inside the old contact area")
	game.s=game.run.s
	var restored=game.s.pos
	check(restored==game.allowed(old.pos) and old.pos==Vector2(1436,545),"correct overlap before first frame")
	game.indoor_tick(1.0/60,Vector2.ZERO,false)
	check(game.s.pos==restored,"no correction on the next frame")
	for dt in [.12,1.0/30,1.0/60,1.0/144]:
		movement(dt)
		navigation(dt)
	lanes()
	var p=Vector2(971,545)
	game.s.day=6
	check(game.allowed(p)==p,"empty office at weekend")
	game.s.day=3
	game.s.hour=20
	check(game.allowed(p)==p,"empty office after closing")
	game.s.hour=9
	game.s.zone="home"
	check(game.allowed(p)==p,"no invisible obstacles at home")
	game.queue_free()
	await process_frame
	print("CONTACT CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
