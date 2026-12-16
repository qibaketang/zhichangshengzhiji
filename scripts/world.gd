extends "res://scripts/ui.gd"

const STUDIO=preload("res://assets/studio.png")
const BACKGROUNDS = {"harbor":preload("res://assets/harbor.png"),"town":preload("res://assets/town.png"),"office":preload("res://assets/office.png"),"home":preload("res://assets/home.png")}
# Name, icon, sign center, landing spot and clickable scenery.
const TOWN=[
	["云帆科技","chart",Vector2(301,319),Vector2(301,511),Rect2(119,136,355,315)],
	["星火创意","star",Vector2(758,319),Vector2(758,511),Rect2(555,122,411,333)],
	["远湾资本","coin",Vector2(1244,319),Vector2(1244,511),Rect2(1040,105,391,358)],
	["咖啡馆","cup",Vector2(147,513),Vector2(304,561),Rect2(38,540,241,192)],
	["我的公寓","home",Vector2(1394,513),Vector2(1231,559),Rect2(1293,481,243,270)],
	["海湾街","pin",Vector2(768,727),Vector2(768,687),Rect2(647,699,242,72)]]
const HARBOR=[
	["海边球场","heart",Vector2(201,342),Vector2(201,556),Rect2(24,207,348,304)],
	["跑单站","bolt",Vector2(568,342),Vector2(568,556),Rect2(389,214,345,290)],
	["夜市摊位","coin",Vector2(941,342),Vector2(941,556),Rect2(761,224,365,291)],
	["潮汐书屋","book",Vector2(1340,342),Vector2(1340,556),Rect2(1142,201,373,315)],
	["回到广场","pin",Vector2(768,727),Vector2(768,687),Rect2(647,699,242,72)]]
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
var auto_walk=false
var walking=false
var facing_up=false
var facing_left=false
var walk_clock=0.0
var arrived=-1
var fade=0.0
func spots() -> Array:
	match s.zone:
		"harbor":return HARBOR
		"office":return OFFICE
		"home":return HOME
	return TOWN
func allowed(p:Vector2) -> Vector2:
	if s.zone=="town":
		p.y=clampf(p.y,487,731)
		var gap=clampf((p.y-560)*3,0,223)
		p.x=clampf(p.x,243+gap,1292-gap)
		if p.y>652: p.x=clampf(p.x,534,1000)
	else:
		p.x=clampf(p.x,100,1436)
		p.y=clampf(p.y,545,691)
	return p
func path_to(point:Vector2,spot=-1):
	auto_walk=true
	target_pos=allowed(point)
	dest=spot
func walk_to(i:int):
	if i<0 or i>=spots().size(): return
	path_to(spots()[i][3],i)
func nearby():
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
	var sprite=px.person(hero_id() if idx==0 else idx,back,footstep,fmod(t+idx,4.25)>4.08,s.level if idx==0 else 0)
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

func scenery():
	draw_texture_rect(STUDIO if s.zone=="office" and run.studio() else BACKGROUNDS[s.zone],Rect2(0,0,1536,864),false)
	if s.zone=="town":
		for i in 31:
			var x=fmod(i*631.5,1536)
			var y=86+fmod(i*151.7,41)
			if x>1180 or (x>209 and x<377): continue
			var k=maxf(0,sin(clock*2.6+i*5))
			fill(x-6*k,y,12*k,2,Color(1,1,1,k))
			fill(x,y-4*k,2,8*k,Color(1,1,1,k))
		for i in 3:
			var x=fmod(680+i*41+clock*36,1800)-150
			var y=45+i*11+sin(clock*1.7+i)*7
			for j in 4:
				var a=round(j*sin(clock*4+i))
				fill(x-4*j-4,y-a,4,3,LIGHT)
				fill(x+4*j,y-a,4,3,LIGHT)
		var k=clampf((s.hour-15)/4.0,0,1)
		if k>0:
			fill(0,0,1536,864,Color(0.94,0.36,0.12,0.22*k))
		if s.hour>=18:
			fill(0,0,1536,864,Color(0.09,0.09,0.39,0.18+0.085*(s.hour-18)))
			for p in [Vector2(188,497),Vector2(325,539),Vector2(1166,539),Vector2(1272,495),Vector2(411,670),Vector2(1150,670)]:
				for r in 6: draw_circle(p,7+r*6,Color("ffcb4514"))
				slab(p.x-6,p.y-6,12,14,Color("fff8be"),3)
		var actors=[[s.pos,0,walking,facing_left,facing_up,3.35,walk_clock if walking else clock]]
		for i in 3:
			var cycle=fmod(clock*(0.38 if i!=1 else 0.28)+[4.5,0.52,2.7][i],TAU)
			var span=[397,295,412][i]
			var p=Vector2(768+sin(cycle)*span,[543,639,527][i])
			if i==1: p.x=782+sin(cycle)*202
			var margin=maxf(0.0,1.0-p.distance_to(s.pos)/100.0)
			p.y-=margin*50
			actors.append([p,i+1,abs(cos(cycle))>0.16,cos(cycle)<0,false,2.55,clock*0.78+i])
		actors.sort_custom(func(a,b): return a[0].y<b[0].y)
		for a in actors: actor.callv(a)
		for i in 29:
			var y=fmod(i*231.8+clock*(22+i%7),610)+172
			var x=fmod(i*192.6+clock*17+sin(clock*1.4+i*3)*24,1536)
			if x<510 or x>1000:
				fill(x,y,7,4,Color("ff91b7"))
				fill(x+3,y-2,6,4,Color("ffe0e3"))
	elif s.zone=="harbor":
		for i in 34:
			var sparkle=clampf(sin(i+clock*1.8),0,1)
			fill(42+i*44,118+i%7*9,5+sparkle*9,3,Color(1,0.81,0.46,0.6*sparkle))
		for i in 8:
			var phase=fmod(i*0.72+clock,4.0)
			fill(900+i%3*17+phase*9,308-phase*25,8+phase*2,8,Color(1,0.9,0.8,0.10*(4-phase)))
		for i in 3:
			var t=clock*0.48+i*2.1
			actor(Vector2(245+495*i+180*sin(t),496+i*14),i+1,absf(cos(t))>0.15,cos(t)<0,false,2.65,clock+i)
		actor(s.pos,0,walking,facing_left,facing_up,3.6,walk_clock if walking else clock)
	else:
		if s.zone=="office" and s.hour>=17: fill(0,0,1536,864,Color("fb773132"))
		if s.zone=="home" and s.hour<16: fill(0,0,1536,864,Color("fff7d11a"))
		if s.zone=="office" and not run.weekend() and s.hour<20:
			var wave=sin(clock*0.54)
			var occupied=[s.pos.x] if s.pos.y<638 else []
			var bx=coworker_x((1092 if s.hour in [12,13] else 705)+wave*134,occupied)
			actor(Vector2(bx,517),2,abs(wave)<0.93,cos(clock*0.54)<0,false,3.0,clock)
			if s.hour<18: actor(Vector2(coworker_x(1317 if s.hour<14 else 988,occupied),534),3,false,true,s.hour>=14,3.15,clock*0.85)
			if run.team_size()>0 and s.hour<18:
				for j in mini(3,int(run.team_size()/2.0)):
					var dx=coworker_x(414+j*256+sin(clock+j)*34,occupied)
					actor(Vector2(dx,549),1+j,true,false,true,2.45,clock+j)
			if panel=="" and s.level>0 and fmod(clock,13.0)<4.0:
				var greeting="辛苦了，"+run.title()+"！"
				if run.team_size(): greeting=run.title()+"，任务已分配！"
				elif run.expert(): greeting="能请您指导架构吗？"
				slab(bx-144,403,288,40,INK)
				txt(greeting,bx,423,20,LIGHT,1,266)
		if panel=="working":
			actor(Vector2(251,545),0,false,false,true,4.15,clock)
			for i in 3: icon("star",217+i*34,391-abs(sin(clock*6+i))*30,1.8)
		else: actor(s.pos,0,walking,facing_left,facing_up,4.15,walk_clock if walking else clock)
	var ay=s.pos.y-(164 if s.zone=="home" or s.zone=="office" else 135)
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
		var job=s.zone=="town" and s.firm==i
		if active: y-=5
		box(x-w/2,y-27,w,54,GOLD if active else NAVY,active or job)
		icon(place[1],x-w/2+30,y,2)
		txt(title,x+17,y-1,24,INK if active else LIGHT,1)
		if job: icon("star",x+w/2-5,y-24,2)
		if i<spots().size()-1:
			icon("arrow",x,y+35,1.5)
	if panel=="": controls()
func controls():
	var near=nearby()
	var hint="WASD 移动   E 互动   H 指南"
	if near>=0: hint="按 E 互动   ·   "+spots()[near][0]
	elif auto_walk and dest>=0: hint="前往  "+spots()[dest][0]
	var w=FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+44
	slab(768-w/2,793,w,44,Color("1f213bec"),6)
	txt(hint,768,814,21,LIGHT,1)
	if near>=0: hit("interact",768-w/2,793,w,44)
