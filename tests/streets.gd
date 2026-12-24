extends SceneTree
const City=preload("res://scripts/data/city.gd")
const Yunfan=preload("res://scripts/yunfan.gd")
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
	var stops=range(City.STORE)+range(City.GARDEN,City.TICKET+1)
	for a in stops:
		for b in stops:
			fresh(a)
			var q=City.quote(game.s,b)
			var start=game.s.money
			game.open_map(b)
			game.activate("walk_route")
			follow()
			var tag="%d to %d"%[a,b]
			check(game.panel==("venue" if b>=City.GARDEN else doors[b]),"walk interaction "+tag)
			check(City.distance(game.s,b)<0.02,"walk position "+tag)
			check(game.s.money==start,"free walk "+tag)
			check(absf((game.s.hour-8)*60+game.s.minute-q.walk)<0.03,"walking clock "+tag)
			fresh(a)
			game.open_map(b)
			var untouched=game.s.duplicate(true)
			game.activate("ride_"+str(City.STOPS[b][2]))
			check(game.panel=="map" and game.s==untouched,"no door to door transit "+tag)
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
		for j in 4:
			fresh(City.LOCAL[i][0])
			var approach=City.station_walk(game.s)
			var funds=game.s.money
			game.open_map(0)
			game.activate("station")
			follow()
			check(game.panel=="station" and City.at_station(game.s) and game.s.minute==approach.walk,"walk to station")
			var q=City.bus_quote(game.s,j)
			game.activate("ride_"+str(j))
			if i==j:
				check(game.panel=="station" and funds==game.s.money,"same station rejected")
				continue
			check(game.panel=="bus" and q.fare==2*absi(j-i) and q.minutes==6*absi(j-i),"hop price")
			var state=game.s.duplicate(true)
			game.activate("ride_"+str(j))
			game.activate("arrive")
			game.activate("arrive")
			check(game.panel=="" and City.district(game.s)==j and City.at_station(game.s) and game.street_near()==-1,"street after ride")
			check(game.s.money==funds-q.fare and game.s.minute==approach.walk+q.minutes,"charged once")
			var restored=Career.new()
			check(restored.load_state(state) and restored.s==game.s and City.at_station(restored.s),"fare and landing saved together")
	fresh(0)
	game.s.money=0
	City.arrive_station(game.s,0)
	game.activate("interact")
	var old=game.s.duplicate(true)
	game.activate("ride_3")
	check(old==game.s and game.panel=="station","no funds")
	game.s.money=1500
	game.s.hour=21
	game.s.minute=59
	old=game.s.duplicate(true)
	game.activate("ride_1")
	check(old==game.s and game.panel=="station","too late for bus")
	game.s.hour=23
	old=game.s.duplicate(true)
	game.open_map(8)
	game.activate("walk_route")
	check(old==game.s and game.panel=="map","too late for walk")
	fresh(0)
	game.selected=1
	game.chosen_job="dev"
	game.sign_offer()
	check(game.s.zone=="lane" and game.panel=="map" and game.destination==3,"remote signature")
	game.activate("station")
	follow()
	game.activate("ride_1")
	game.activate("arrive")
	check(City.at_station(game.s) and not game.auto_walk and game.panel=="","no automatic entry")
	game.walk_to(1)
	follow()
	check(game.s.zone=="office","walk to employer")
	game.enter_place(3)
	check(game.s.zone=="town" and game.street_near()==1,"office exit")
	game.enter_place(1)
	game.run.resign()
	check(game.s.zone=="town" and game.street_near()==1,"resign exits office")
	fresh(1)
	game.s.hour=23
	game.s.minute=59.8
	game.walk_street(6)
	game._process(0.1)
	check(game.panel=="sleep" and not game.auto_walk and game.s.hour==24 and game.s.zone=="lane","night interrupts walk")
	for location in [["town",304,561,1],["town",1231,559,0],["town",1244,511,4],["harbor",570,556,6],["harbor",941,556,7]]:
		var data=Career.new().s
		data.version=4
		data.zone=location[0]
		data.pos=Vector2(location[1],location[2])
		var upgraded=Career.new()
		check(upgraded.load_state(data) and upgraded.s.version==8 and City.distance(upgraded.s,location[3])<1 and data.version==4,"old district")
	for i in 4:
		game.run=Yunfan.new(8)
		game.run.begin()
		game.s=game.run.s
		game.s.speed=0
		game.s.pilot.base=0
		game.s.day=6
		game.s.hour=11
		game.s.minute=4.0
		game.s.money=1
		game.s.pilot.health=72
		game.s.period.rent=1250
		game.s.prepaid=600
		game.s.base_pay=3070
		City.arrive_station(game.s,i)
		game.show_panel("")
		game.activate("mission")
		game.activate("follow_step")
		check(game.panel=="finance" and game.s.money==1,"preview advance without taking it")
		game.activate("close")
		game.activate("eat_3")
		check(not game.run.hunger(),"no remote food")
		game.activate("map")
		var shop=[9,10,11,11][i]
		check(game.destination==shop,"nearest store")
		game.activate("walk_route")
		follow()
		check(game.panel=="" and game.s.zone=="store" and game.s.retail.shop==shop,"arrive on foot")
		game.activate("go6")
		follow()
		check(game.panel=="till","walk to cashier")
		game.activate("eat_3")
		check(game.panel=="" and game.run.hunger()==52 and game.s.money==1,"emergency meal")
		game.activate("interact")
		game.activate("eat_3")
		check(game.s.pilot.meals==1,"no duplicate emergency meal")
		game.s.money=150
		game.activate("close")
		game.activate("go7")
		follow()
		check(City.at_place(game.s,shop),"leave through same door")
		game.open_map(City.CLINIC)
		game.activate("walk_route")
		follow()
		check(game.panel=="clinic","physical clinic entrance")
		game.activate("eat_4")
		check(game.s.money==55 and game.s.pilot.health==97,"clinic charged at site")
	print("STREET CHECKS ",checks," FAILURES ",failed)
	quit(1 if failed else 0)
