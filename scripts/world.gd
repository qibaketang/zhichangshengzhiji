extends "res://scripts/street.gd"

const STUDIO=preload("res://assets/studio.png")
const BACKGROUNDS={"office":preload("res://assets/office.png"),"home":preload("res://assets/home.png")}
const OFFICE=[
	["我的工位","case",Vector2(251,365),Vector2(251,570),Rect2(93,238,368,238)],
	["会议桌","chart",Vector2(767,365),Vector2(767,570),Rect2(564,188,402,300)],
	["茶水间","cup",Vector2(1268,365),Vector2(1268,570),Rect2(1060,205,451,295)],
	["回到街区","pin",Vector2(765,725),Vector2(765,688),Rect2(624,697,255,90)]]
const HOME=[
	["书桌","book",Vector2(274,365),Vector2(274,576),Rect2(69,175,398,316)],
	["客厅","cup",Vector2(768,365),Vector2(768,576),Rect2(525,224,480,273)],
	["睡觉","moon",Vector2(1345,365),Vector2(1345,576),Rect2(1100,213,430,283)],
	["回到街区","pin",Vector2(765,725),Vector2(765,688),Rect2(624,697,255,90)]]
var dest=-1
var target_pos=Vector2.ZERO
func spots() -> Array:
	if City.street(s): return City.LOCAL[City.district(s)]
	return OFFICE if s.zone=="office" else HOME
func allowed(p:Vector2) -> Vector2:
	return p.clamp(Vector2(100,545),Vector2(1436,691))
func path_to(point:Vector2,spot=-1):
	if City.street(s):
		street_target(City.district(s),point.x+street_camera())
		return
	auto_walk=true
	target_pos=allowed(point)
	dest=spot
func walk_to(i:int):
	if i<0 or i>=spots().size(): return
	if City.street(s): walk_street(spots()[i])
	else: path_to(spots()[i][3],i)
func nearby():
	if City.street(s): return street_near()
	var best=97.0
	var result=-1
	for i in spots().size():
		var d=s.pos.distance_to(spots()[i][3])
		if d<best:
			best=d
			result=i
	return result
func tick(dt):
	var axis=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if City.street(s):
		street_tick(dt,axis.x,Input.is_key_pressed(KEY_SHIFT))
		return
	run.advance(dt)
	if axis.length()>0: auto_walk=false
	var old=s.pos
	var distance=dt*(490 if Input.is_key_pressed(KEY_SHIFT) or auto_walk else 310)
	if auto_walk:
		s.pos=allowed(s.pos.move_toward(target_pos,distance))
		if s.pos.distance_to(target_pos)<1 or old==s.pos:
			auto_walk=false
			arrived=dest
	else:
		s.pos=allowed(s.pos+axis.normalized()*distance)
	walking=old!=s.pos
	if walking:
		walk_clock+=dt
		facing_left=s.pos.x<old.x
		facing_up=s.pos.y<old.y-0.2
	else: facing_up=false

func actor(pos:Vector2,idx:int,walk:bool,left:bool,back:bool,zoom:float,t:float):
	var phase=int(t*9)%4 if walk else 0
	var footstep=[0,1,0,-1][phase]
	var h=37*zoom
	var w=26*zoom
	var lift=zoom if phase%2 or (not walk and fmod(t,2.4)>1.6) else 0
	draw_set_transform(pos.round(),0,Vector2(-1,1) if left else Vector2.ONE)
	slab(-w*0.46,-7,w*0.92,13,Color("392b464f"),4)
	slab(-w*0.26,-5,w*0.52,8,Color("35263e66"),3)
	var sprite=px.person(hero_id() if idx==0 else idx,back,footstep,fmod(t+idx,4.25)>4.08,s.level if idx==0 else (s.firm if s.zone=="office" else 0),City.street(s) and walk)
	draw_texture_rect(sprite,Rect2(-w*0.5,-h+zoom*2-lift,w,h),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func coworker_x(base:float,occupied:Array) -> float:
	var x=base
	for offset in [0,96,-96,192,-192,288,-288,384,-384]:
		x=base+offset
		if x<100 or x>1436: continue
		var clear=true
		for other in occupied:
			if abs(x-other)<90:
				clear=false
				break
		if clear: break
	occupied.append(x)
	return x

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
	bus_stop(i,scroll)
	var near=street_near()
	for j in 4:
		var cycle=clock*(0.26+0.033*j)+j*2.1+i
		var npc_x=width*(0.125+j*0.25)+sin(cycle)*260
		var screen_x=npc_x-scroll
		if screen_x< -70 or screen_x>1606: continue
		var npc_y=City.FEET[i]-29-j%2*9
		var space=absf(npc_x-s.pos.x)
		if space<98: npc_y-=roundf(15*(1-space/98.0))
		actor(Vector2(screen_x,npc_y),1+(i+j)%3,absf(cos(cycle))>0.16,cos(cycle)<0,false,2.62,clock*0.76+j)
	var hero=s.pos-Vector2(scroll,0)
	var riding=City.biking(s) and walking
	if riding: scooter(hero)
	else: actor(hero,0,walking,facing_left,false,3.75,walk_clock if walking else clock)
	icon("arrow",hero.x,hero.y-(181 if riding else 156)+roundf(4*sin(clock*4)),2)
	if auto_walk and route_stop<0:
		var x=route_end-City.along(i,0)-scroll
		if x>10 and x<1526: draw_arc(Vector2(x,hero.y),12,0,TAU,10,LIGHT,3)
	for j in City.LOCAL[i].size():
		sign_board(City.LOCAL[i][j],j,scroll,near)
	if not panel: street_controls(i,near,scroll)

func scenery():
	if City.street(s):
		panorama()
		return
	draw_texture_rect(STUDIO if s.zone=="office" and run.studio() else BACKGROUNDS[s.zone],Rect2(0,0,1536,864),false)
	if s.zone=="office" and s.hour>=17: fill(0,0,1536,864,Color("fb773132"))
	if s.zone=="home" and s.hour<16: fill(0,0,1536,864,Color("fff7d11a"))
	var colleagues=[]
	if s.zone=="office" and not run.weekend() and s.hour<20:
		var occupied=[s.pos.x] if s.pos.y<638 else []
		for i in 3:
			var bx=coworker_x([971,465,1370][i]+sin(clock*0.48+2*i)*16,occupied)
			colleagues.append(bx)
			actor(Vector2(bx,534),Career.Team.FACES[i],false,bx>768,false,3.1,clock+i)
		if run.team_size()>0 and s.hour<18:
			for j in mini(3,int(run.team_size()/2.0)):
				var dx=coworker_x(135+j*490+sin(clock+j)*34,occupied)
				actor(Vector2(dx,516),1+j,true,false,true,2.4,clock+j)
	if panel=="working":
		actor(Vector2(251,545),0,false,false,true,4.15,clock)
		for i in 3: icon("star",217+i*34,391-abs(sin(clock*6+i))*30,1.8)
	else: actor(s.pos,0,walking,facing_left,facing_up,4.15,walk_clock if walking else clock)
	var ay=s.pos.y-164
	if ay>410 and panel!="working": icon("arrow",s.pos.x,ay+round(4*sin(clock*4)),2)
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
		for i in colleagues.size():
			var x=colleagues[i]
			var hov=hit("talk_"+str(i),x-62,420,124,153)
			var alert=(i==0 and (not run.request_block() or not run.office_block("late"))) or (not run.office_block("news") and run.headline()[0]==i)
			slab(x-63,535,126,38,INK,4)
			txt(run.coworker(i)+(" !" if alert else ""),x,553,21,GOLD if alert or hov else LIGHT,1)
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
