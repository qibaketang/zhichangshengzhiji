extends SceneTree
const City=preload("res://scripts/data/city.gd")
const Career=preload("res://scripts/career.gd")
var game
var checks=0
var failed=0

func check(ok,what):
	checks+=1
	if not ok:
		printerr("STREET FAIL ",what)
		failed+=1

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func fresh(stop:int):
	game.run=Career.new(30)
	game.s=game.run.s
	game.s.speed=0
	City.doorstep(game.s,stop)
	game.show_panel("")

func follow():
	for j in 1300:
		if not game.auto_walk: return
		game._process(1.0/60)
	check(false,"navigation timeout")

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.started=true
	var doors=["","cafe","offer","offer","offer","court","delivery","market","books"]
	for a in City.STOPS.size():
		for b in City.STOPS.size():
			fresh(a)
			var q=City.quote(game.s,b)
			var start=game.s.money
			game.open_map(b)
			game.activate("walk_route")
			follow()
			var tag="%d to %d"%[a,b]
			check(game.panel==doors[b],"walk interaction "+tag)
			check(City.distance(game.s,b)<0.02,"walk position "+tag)
			check(game.s.money==start,"free walk "+tag)
			check(absf((game.s.hour-8)*60+game.s.minute-q.walk)<0.03,"walking clock "+tag)
			if not q.ride_ok: continue
			fresh(a)
			game.open_map(b)
			game.activate("ride_route")
			check(game.panel=="bus","ride "+tag)
			var state=game.s.duplicate(true)
			game.activate("ride_route")
			game.activate("arrive")
			check(City.distance(game.s,b)<0.02 and game.panel==doors[b],"ride destination "+tag)
			check(game.s.money==start-q.fare and game.s.minute==q.ride,"charged once "+tag)
			var restored=Career.new()
			check(restored.load_state(state) and restored.s.money==start-q.fare and City.distance(restored.s,b)<0.02,"ride saved "+tag)
	fresh(0)
	for i in 3:
		game.s.pos.x=City.WIDTH[i]-City.MARGIN-2
		game.street_tick(0.03,1,false)
		check(game.s.zone==City.ZONES[i+1] and game.s.pos.x<80,"manual east")
		game.street_tick(0.04,-1,false)
		check(game.s.zone==City.ZONES[i] and game.street_camera()==City.WIDTH[i]-1536,"manual west")
		game.street_tick(0.05,1,true)
	fresh(0)
	game.s.pos.x=City.MARGIN
	game.street_tick(0.05,-1,true)
	check(game.s.pos.x==City.MARGIN and game.s.zone=="lane","west city limit")
	fresh(8)
	game.s.pos.x=City.WIDTH[3]-City.MARGIN
	game.street_tick(0.05,1,true)
	check(game.s.pos.x==City.WIDTH[3]-City.MARGIN and game.s.zone=="harbor","east city limit")
	fresh(0)
	game.open_map(8)
	game.activate("walk_route")
	for tick in 220: game._process(1.0/60)
	check(game.auto_walk and game.street_camera()>0,"panning")
	var before=game.s.pos.x
	game.street_tick(0.05,-1,false)
	check(not game.auto_walk and game.s.pos.x<before,"cancel with manual control")
	var saved=game.s.duplicate(true)
	var loaded=Career.new()
	check(loaded.load_state(saved) and loaded.s.pos==game.s.pos and loaded.s.zone==game.s.zone,"save mid street")
	for i in 4:
		fresh(City.LOCAL[i][0])
		game.activate("station")
		follow()
		check(game.panel=="map" and City.at_station(game.s),"station map")
		var q=City.quote(game.s,0)
		check(q.fare==1+ceili(q.walk/10.0),"station discount")
	fresh(0)
	game.s.money=0
	game.open_map(8)
	var old=game.s.duplicate(true)
	game.activate("ride_route")
	check(old==game.s and game.panel=="map","no funds")
	game.s.money=1500
	game.s.hour=21
	game.s.minute=59
	old=game.s.duplicate(true)
	game.activate("ride_route")
	game.activate("walk_route")
	check(old==game.s and game.panel=="map","too late")
	fresh(0)
	game.selected=1
	game.chosen_job="dev"
	game.sign_offer()
	check(game.s.zone=="lane" and game.panel=="map" and game.destination==3,"remote signature")
	game.activate("ride_route")
	game.activate("arrive")
	check(game.s.zone=="office","enter employer")
	game.enter_place(3)
	check(game.s.zone=="town" and game.street_near()==1,"office exit")
	game.enter_place(1)
	game.run.resign()
	check(game.s.zone=="town" and game.street_near()==1,"resign exits office")
	fresh(1)
	game.s.hour=21
	game.s.minute=59.8
	game.walk_street(6)
	game._process(0.1)
	check(game.panel=="sleep" and not game.auto_walk and game.s.hour==22 and game.s.zone=="lane","night interrupts walk")
	for location in [["town",304,561,1],["town",1231,559,0],["town",1244,511,4],["harbor",570,556,6],["harbor",941,556,7]]:
		var data=Career.new().s
		data.version=4
		data.zone=location[0]
		data.pos=Vector2(location[1],location[2])
		var upgraded=Career.new()
		check(upgraded.load_state(data) and upgraded.s.version==6 and City.distance(upgraded.s,location[3])<1 and data.version==4,"old district")
	print("STREET CHECKS ",checks," FAILURES ",failed)
	quit(1 if failed else 0)
