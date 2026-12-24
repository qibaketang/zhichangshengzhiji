extends SceneTree
const Retail=preload("res://scripts/data/retail.gd")
const Room=preload("res://scripts/data/store_room.gd")
const City=preload("res://scripts/data/city.gd")
const Pilot=preload("res://scripts/yunfan.gd")
var checks=0
var failed=0
var game

func verify(ok,label):
	checks+=1
	if ok: return
	failed+=1
	if failed<20: printerr("STORE FAIL ",label)

func fresh(shop:int):
	var r=Pilot.new(19)
	r.begin()
	r.s.speed=0
	City.doorstep(r.s,shop)
	verify(r.enter_store(shop),"enter %d"%shop)
	return r

func product_cycle():
	var seen={}
	for shop in City.SHOPS:
		var r=fresh(shop)
		var s=r.s
		verify(not r.enter_store(shop) and not Retail.pick(s,0),"door not a shelf")
		var available=0
		for shelf in 6:
			for id in Retail.goods(s,shelf):
				seen[id]=true
				available+=1
				var a=Retail.ITEMS[id]
				var cost=Retail.price(s,id)
				verify(cost>0 and (cost<a[1] if shop==City.SUPERMARKET else cost<=a[1]),"price")
				s.money=cost
				s.pilot.base=0
				s.energy=30
				s.mood=45
				s.pilot.health=40
				s.hour=9
				s.minute=0.0
				var food_spent=s.pilot.food_cost
				s.pos=Room.spot(s,shelf)
				verify(Retail.pick(s,id) and not Retail.checkout(r) and not Retail.use_item(r,id),"shelf access")
				s.pos=Room.spot(s,Room.TILL)
				verify(not Retail.pick(s,id),"no picking at register")
				var copy=Pilot.new()
				verify(copy.load_state(s) and copy.s==s,"basket and store survive reload")
				s.money-=1
				verify(not Retail.checkout(r) and s.retail.basket.has(id) and not s.retail.bag,"short by 1")
				s.money+=1
				verify(Retail.checkout(r) and s.money==0 and not Retail.checkout(r),"atomic payment")
				verify(s.pilot.food_cost==food_spent+(0 if shelf==4 else cost),"expense attribution")
				verify(copy.load_state(s) and copy.s==s,"bag reload")
				var prev=r.now_minute()
				verify(Retail.use_item(r,id) and r.now_minute()==prev+a[6] and not Retail.use_item(r,id),"single use and duration")
				verify(r.hunger()==a[2] and s.energy==30+a[3] and s.mood==45+a[4] and s.pilot.health==40+a[5],"effects")
		verify(available==(30 if shop==11 else 20),"catalogue size")
	verify(seen.size()==Retail.ITEMS.size(),"all items reachable")

func guards():
	var r=fresh(City.STORE)
	var s=r.s
	s.pos=Room.spot(s,0)
	verify(not Retail.pick(s,21) and not Retail.pick(s,25) and not Retail.pick(s,-1),"unknown and wrong rack")
	for i in Retail.CAPACITY: verify(Retail.pick(s,0),"fill basket")
	verify(not Retail.pick(s,0),"basket limit")
	s.pos=Room.spot(s,Room.TILL)
	s.retail.bag[4]=1
	verify(not Retail.checkout(r) and s.money==286,"backpack limit")
	Retail.remove_one(s.retail.basket,0)
	verify(Retail.checkout(r) and s.retail.bag[0]==11,"remove one to fit")
	s.money=1
	s.pilot.base=0
	verify(not r.eat(3),"use remaining food first")
	s.hour=23
	s.minute=56
	verify(not Retail.use_item(r,0) and s.retail.bag[0]==11,"no consumption past close")
	var broken=s.duplicate(true)
	broken.retail.bag[4]=20
	verify(not Pilot.new().load_state(broken),"invalid quantities")
	broken=s.duplicate(true)
	broken.retail.basket={25:1}
	verify(not Pilot.new().load_state(broken),"invalid stock")
	r.leave_store()
	var legacy=s.duplicate(true)
	legacy.erase("retail")
	var copy=Pilot.new()
	verify(copy.load_state(legacy) and not copy.s.retail.bag and not legacy.has("retail"),"0.11.0 save migration")
	verify(not Retail.checkout(r) and not Retail.pick(s,3),"no remote shopping")
	r=fresh(City.SUPERMARKET)
	r.s.pos=Room.spot(r.s,5)
	Retail.pick(r.s,25)
	r.s.retail.bag[3]=1
	r.settle()
	verify(r.s.zone!="store" and not r.s.retail.basket and r.s.retail.bag.get(3)==1,"only paid items persist overnight")

func move_to(index:int):
	game.activate("go"+str(index))
	for j in 400:
		if not game.auto_walk: break
		game._process(.025)
		for r in Room.BLOCKS:
			if r.has_point(game.s.pos):
				verify(false,"crossed fixture")
				return
	verify(not game.auto_walk and game.s.pos.distance_to(Room.spot(game.s,index))<.1,"arrive at %d"%index)

func paths():
	for shop in City.SHOPS:
		game.run=fresh(shop)
		game.s=game.run.s
		game.show_panel("")
		var interactions=Room.rear(game.s)+Room.FRONT
		for origin in interactions+[Room.EXIT]:
			for target in interactions:
				game.s.pos=Room.spot(game.s,origin)
				move_to(target)
				verify(game.panel==("till" if target==Room.TILL else "shelf") and game.nearby()==target,"interaction %d to %d"%[origin,target])
				game.activate("close")
		for r in Room.BLOCKS:
			game.s.pos=Vector2(r.get_center().x,631)
			game.store_tick(.25,Vector2.UP,true)
			verify(game.s.pos.y>=r.end.y,"manual movement cannot pass counter")
		move_to(0)
		game.activate("pick_0")
		game.activate("close")
		game.walk_to(Room.EXIT)
		for j in 200:
			if game.auto_walk: game._process(.025)
		verify(game.panel=="leave_shop","unpaid exit warning")
		game.activate("put_back")
		verify(City.at_place(game.s,shop) and not game.s.retail.basket and not game.s.retail.bag and game.s.money==286,"unpaid goods returned")

func disk_roundtrip():
	game.run=fresh(City.STORE)
	game.s=game.run.s
	var path="user://retail-test-%d.save"%Time.get_ticks_usec()
	game.save_path=path
	game.started=true
	game.testing=false
	game.s.pos=Room.spot(game.s,0)
	Retail.pick(game.s,2)
	game.persist()
	var r=Pilot.new()
	verify(r.load_state(game.read_file(path).state) and r.s==game.s,"on-disk cart")
	game.s.pos=Room.spot(game.s,Room.TILL)
	Retail.checkout(game.run)
	game.persist()
	verify(r.load_state(game.read_file(path).state) and r.s==game.s and not Retail.checkout(r),"on-disk payment")
	game.testing=true
	for suffix in ["",".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func _initialize():
	Engine.set_meta("test_run",true)
	start.call_deferred()

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	product_cycle()
	guards()
	paths()
	disk_roundtrip()
	print("RETAIL CHECKS ",checks," FAILURES ",failed)
	quit(1 if failed else 0)
