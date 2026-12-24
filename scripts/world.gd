extends "res://scripts/street.gd"

const Room=preload("res://scripts/data/store_room.gd")
const Retail=preload("res://scripts/data/retail.gd")
var shop_path=[]
const ActorSpace=preload("res://scripts/actor_space.gd")
const STUDIO=preload("res://assets/studio.png")
const BACKGROUNDS={"office":preload("res://assets/office.png"),"home":preload("res://assets/home.png")}
const OFFICE=[
	["我的工位","case",Vector2(251,365),Vector2(251,570),Rect2(93,238,368,238)],
	["会议桌","chart",Vector2(767,365),Vector2(767,570),Rect2(564,188,402,300)],
	["茶水间","cup",Vector2(1268,365),Vector2(1268,570),Rect2(1060,205,451,295)],
	["回到街区","pin",Vector2(765,725),Vector2(765,688),Rect2(624,697,255,90)]]
const LODGING=preload("res://assets/neighborhood/room.png")
const HOME=[
	["书桌","book",Vector2(274,365),Vector2(274,576),Rect2(69,175,398,316)],
	["生活区","cup",Vector2(768,365),Vector2(768,576),Rect2(525,224,480,273)],
	["睡觉","moon",Vector2(1345,365),Vector2(1345,576),Rect2(1100,213,430,283)],
	["回到街区","pin",Vector2(765,725),Vector2(765,688),Rect2(624,697,255,90)]]
var dest=-1
var target_pos=Vector2.ZERO
func spots() -> Array:
	if City.street(s): return City.locations(s,City.district(s))
	return OFFICE if s.zone=="office" else HOME
func allowed(p:Vector2) -> Vector2:
	return run.crowd.constrain(p)
func path_to(point:Vector2,spot=-1):
	if s.zone=="store":
		shop_path=Room.route(s.pos,point)
		auto_walk=not shop_path.is_empty()
		dest=spot
		return
	if City.street(s):
		street_target(City.district(s),point.x+street_camera())
		return
	auto_walk=true
	target_pos=point.clamp(ActorSpace.ROOM_MIN,ActorSpace.ROOM_MAX)
	dest=spot
func walk_to(i:int):
	if s.zone=="store":
		if i in Room.FRONT or i in Room.rear(s) or i==Room.EXIT: path_to(Room.spot(s,i),i)
		return
	if i<0 or i>=spots().size(): return
	if City.street(s): walk_street(spots()[i])
	else: path_to(spots()[i][3],i)
func nearby():
	if s.zone=="store": return Room.nearby(s)
	if City.street(s): return street_near()
	var best=97.0
	var result=-1
	for i in spots().size():
		# Use the same reachable point as click-to-walk. A colleague in
		# front of the meeting table can otherwise make E select the exit.
		var d=s.pos.distance_to(allowed(spots()[i][3]))
		if d<best:
			best=d
			result=i
	return result
func tick(dt):
	var axis=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if City.street(s):
		street_tick(dt,axis.x,Input.is_key_pressed(KEY_SHIFT))
		return
	indoor_tick(dt,axis,Input.is_key_pressed(KEY_SHIFT))

func store_tick(dt:float,axis:Vector2,running:bool):
	run.advance(dt)
	var old=s.pos
	if not axis.is_zero_approx():
		auto_walk=false
		var slices=maxi(1,ceili(dt*60))
		for j in slices: s.pos=Room.slide(s.pos,axis.normalized()*(530 if running else 335)*dt/slices)
	elif auto_walk and shop_path:
		s.pos=s.pos.move_toward(shop_path[0],615*dt)
		if s.pos.is_equal_approx(shop_path[0]):
			shop_path.pop_front()
			if not shop_path:
				auto_walk=false
				arrived=dest
	walking=not old.is_equal_approx(s.pos)
	if walking:
		walk_clock+=dt
		if old.x!=s.pos.x: facing_left=s.pos.x<old.x
		facing_up=s.pos.y<old.y
	elif panel=="": facing_up=false

func indoor_tick(dt:float,axis:Vector2,running:bool):
	if s.zone=="store":
		store_tick(dt,axis,running)
		return
	run.advance(dt)
	if not axis.is_zero_approx(): auto_walk=false
	run.sync_staff()
	var old=s.pos
	var speed=490 if running or auto_walk else 310
	# Substep both sides of a contact together even on a slow frame.
	while dt>.000001:
		var slice=minf(dt,1.0/60.0)
		dt-=slice
		var distance=slice*speed
		var goal=allowed(target_pos) if auto_walk else s.pos+axis.normalized()*distance
		var step=s.pos.move_toward(goal,distance)-s.pos
		s.pos=run.crowd.move_player(s.pos,step)
		if auto_walk and s.pos.distance_to(goal)<.1:
			s.pos=goal
			auto_walk=false
			arrived=dest
		run.crowd.advance(slice,s.pos,pointer)
	walking=not old.is_equal_approx(s.pos)
	if walking:
		walk_clock+=old.distance_to(s.pos)/speed
		if not is_equal_approx(s.pos.x,old.x): facing_left=s.pos.x<old.x
		facing_up=s.pos.y<old.y-0.2
	else: facing_up=false

func actor(pos:Vector2,idx:int,walk:bool,left:bool,back:bool,zoom:float,t:float):
	var phase=int(t*9)%4 if walk else 0
	var footstep=[0,1,0,-1][phase]
	var h=37*zoom
	var w=26*zoom
	var lift=zoom if phase%2 or (idx==0 and not walk and fmod(t,2.4)>1.6) else 0
	draw_set_transform(pos.round(),0,Vector2(-1,1) if left else Vector2.ONE)
	slab(-w*0.46,-7,w*0.92,13,Color("392b464f"),4)
	slab(-w*0.26,-5,w*0.52,8,Color("35263e66"),3)
	var sprite=px.person(hero_id() if idx==0 else idx,back,footstep,fmod(t+idx,4.25)>4.08,s.level if idx==0 else (s.firm if s.zone=="office" else 0),walk and (City.street(s) or (idx!=0 and not back)))
	draw_texture_rect(sprite,Rect2(-w*0.5,-h+zoom*2-lift,w,h),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# Original side-on scooter on a four-pixel grid. Keep the hero's current uniform.
func scooter(pos:Vector2):
	draw_set_transform(pos.round(),0,Vector2(-1,1) if facing_left else Vector2.ONE)
	slab(-83,-9,166,14,Color("29203970"),6)
	for x in [-49,50]:
		slab(x-22,-43,44,44,INK,11)
		slab(x-14,-35,28,28,Color("8992b9"),7)
		slab(x-9,-30,18,18,LIGHT,5)
		fill(x-5,-26,10,10,INK)
		if int(walk_clock*10)%2: fill(x-3,-32,6,7,BLUE)
	slab(-80,-59,84,34,INK,8)
	slab(-76,-55,76,26,GOLD,6)
	fill(-78,-50,13,10,RED)
	fill(-61,-43,51,6,Color("e58b39"))
	slab(-59,-72,66,17,INK,5)
	slab(-6,-33,52,14,INK,4)
	fill(-4,-30,47,6,CYAN)
	slab(30,-78,26,58,INK,5)
	slab(35,-72,16,46,GOLD,4)
	slab(36,-48,41,14,INK,5)
	fill(41,-44,31,6,GOLD)
	fill(30,-94,9,29,INK)
	slab(11,-94,48,11,INK,4)
	slab(41,-92,22,18,INK,4)
	fill(48,-88,11,10,LIGHT)
	var hero=px.person(hero_id(),false,0,fmod(clock,4.0)>3.8,s.level,true)
	var lift=2 if int(walk_clock*12)%2 else 0
	draw_texture_rect_region(hero,Rect2(-69,-161-lift,91,94),Rect2(0,0,26,27))
	slab(-25,-77,43,21,INK,5)
	fill(-21,-73,34,11,BLUE)
	slab(1,-69,18,36,INK,4)
	fill(6,-67,8,29,BLUE)
	slab(2,-42,27,12,INK,3)
	slab(-16,-102,42,15,INK,3)
	fill(-14,-98,30,7,LIGHT)
	fill(17,-99,9,9,Color("ffcc99"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func panorama():
	var i=City.district(s)
	var scroll=street_camera()
	var width=City.WIDTH[i]
	street_art(i,Rect2(-scroll,City.TOP[i],width,width/3.0))
	street_effects(i,scroll)
	for stop in City.locations(s,i):
		if stop>=City.GARDEN: venue_front(stop,scroll)
		elif stop>=City.STORE: shopfront(stop,scroll)
	bus_stop(i,scroll)
	var near=street_near()
	for j in 4:
		var cycle=clock*(0.26+0.033*j)+j*2.1+i
		var feet=ActorSpace.street_walker(width,City.FEET[i],j,cycle)
		feet.x-=scroll
		if feet.x< -70 or feet.x>1606: continue
		actor(feet,1+(i+j)%3,absf(cos(cycle))>0.16,cos(cycle)<0,false,2.62,clock*0.76+j)
	var recipient=run.delivery_stop()
	if recipient>=0 and City.STOPS[recipient][2]==i:
		var dx=City.STOPS[recipient][3]-scroll+114
		if dx>=0 and dx<=1536:
			actor(Vector2(dx,City.FEET[i]-17),1+recipient%3,false,true,false,3.22,clock+0.54)
			icon("note",dx,City.FEET[i]-162,2)
	var hero=s.pos-Vector2(scroll,0)
	var riding=City.biking(s) and walking
	if riding: scooter(hero)
	else: actor(hero,0,walking,facing_left,false,3.75,walk_clock if walking else clock)
	if run.scene_index()==2: rain_layer(scroll)
	icon("arrow",hero.x,hero.y-(181 if riding else 156)+roundf(4*sin(clock*4)),2)
	if auto_walk and route_stop<0:
		var x=route_end-City.along(i,0)-scroll
		if x>10 and x<1526: draw_arc(Vector2(x,hero.y),12,0,TAU,10,LIGHT,3)
	for j in City.locations(s,i).size():
		sign_board(City.locations(s,i)[j],j,scroll,near)
	if not panel: street_controls(i,near,scroll)

func scenery():
	if City.street(s):
		panorama()
		return
	draw_texture_rect(STUDIO if s.zone=="office" and run.studio() else (LODGING if s.zone=="home" and not run.under_contract() and not run.old_rent() else BACKGROUNDS[s.zone]),Rect2(0,0,1536,864),false)
	if s.zone=="office" and s.hour>=17: fill(0,0,1536,864,Color("fb773132"))
	if s.zone=="home" and s.hour<16: fill(0,0,1536,864,Color("fff7d11a"))
	var colleagues=run.crowd.walkers
	for i in range(colleagues.size()-1,-1,-1):
		var person=colleagues[i]
		var face=1+i-ActorSpace.STAFF_COUNT if person.assistant else Career.Team.FACES[i]
		var moving=person.speed>5
		actor(person.feet,face,moving,person.left,person.assistant,2.4 if person.assistant else 3.1,person.stride if moving else clock+i)
	if panel=="working":
		actor(Vector2(251,545),0,false,false,true,4.15,clock)
		for i in 3: icon("star",217+i*34,391-abs(sin(clock*6+i))*30,1.8)
	else:
		if colleagues:
			# A floating arrow would cover the face of the person behind us.
			var foot=s.pos.round()
			slab(foot.x-49,foot.y-9,98,19,INK,7)
			slab(foot.x-47,foot.y-7,94,15,GOLD,6)
			slab(foot.x-41,foot.y-4,82,9,Color("83593c"),4)
		elif s.pos.y-164>410:
			icon("arrow",s.pos.x,s.pos.y-164+round(4*sin(clock*4)),2)
		actor(s.pos,0,walking,facing_left,facing_up,4.15,walk_clock if walking else clock)
	if auto_walk and dest<0:
		draw_arc(target_pos,12,0,TAU,10,LIGHT,3)
	for i in spots().size():
		var place=spots()[i]
		var rect=place[4]
		var hov=panel=="" and hit("go"+str(i),rect.position.x,rect.position.y,rect.size.x,rect.size.y)
		var x=place[2].x
		var y=place[2].y
		var title=place[0]
		if s.zone=="office" and i==0 and s.level>0: title=run.title()+"工位"
		var w=80+title.length()*24
		if panel=="" and hit("go"+str(i),x-w/2,y-27,w,62): hov=true
		var active=hov or (auto_walk and dest==i)
		if active: y-=5
		box(x-w/2,y-27,w,54,GOLD if active else NAVY,active)
		icon(place[1],x-w/2+30,y,2)
		txt(title,x+17,y-1,24,INK if active else LIGHT,1)
		if i<spots().size()-1:
			icon("arrow",x,y+35,1.5)
	if panel=="":
		for i in mini(ActorSpace.STAFF_COUNT,colleagues.size()):
			var rect=colleagues[i].click_rect()
			var x=rect.get_center().x
			var label_y=rect.position.y
			var hov=hit("talk_"+str(i),rect.position.x,label_y,rect.size.x,rect.size.y)
			var alert=(i==0 and (not run.request_block() or not run.office_block("late"))) or (not run.office_block("news") and run.headline()[0]==i)
			slab(x-63,label_y,126,32,INK,4)
			txt(run.coworker(i)+(" !" if alert else ""),x,label_y+16,21,GOLD if alert or hov else LIGHT,1)
		controls()
func controls():
	var near=nearby()
	var hint="WASD 移动   E 互动   H 指南"
	if near>=0: hint="按 E 互动   ·   "+spots()[near][0]
	elif auto_walk and dest>=0: hint="前往  "+spots()[dest][0]
	var w=FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+44
	slab(768-w/2,793,w,44,Color("1f213bec"),6)
	txt(hint,768,814,21,LIGHT,1)
	if near>=0: hit("interact",768-w/2,793,w,44)
