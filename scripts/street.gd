extends "res://scripts/ui.gd"

const City=preload("res://scripts/data/city.gd")
const DAY=[
	preload("res://assets/streets/lane.png"),preload("res://assets/streets/business.png"),
	preload("res://assets/streets/park.png"),preload("res://assets/streets/harbor.png")]
const DUSK=[
	preload("res://assets/streets/lane_dusk.png"),preload("res://assets/streets/business_dusk.png"),
	preload("res://assets/streets/park_dusk.png"),preload("res://assets/streets/night.png")]
var auto_walk=false
var walking=false
var facing_up=false
var facing_left=false
var walk_clock=0.0
var arrived=-1
var fade=0.0
const STATION_ID=99
const STATION=-2
var route_stop=-1
var route_end=0.0
var finish_time=0.0
var destination=0
var boarding=false
var ride_from=0
var bus_clock=0.0
var bus_cost=0
var bus_minutes=0
var bus_east=true

func street_camera() -> float:
	return roundf(clampf(s.pos.x-768,0,City.WIDTH[City.district(s)]-1536))

func street_near() -> int:
	var stops=City.LOCAL[City.district(s)]
	for i in stops.size():
		if absf(s.pos.x-City.STOPS[stops[i]][3])<=110: return i
	return -1

func street_target(index:int,x:float,stop:int=-1):
	auto_walk=true
	route_stop=stop
	route_end=City.along(index,clampf(x,City.MARGIN,City.WIDTH[index]-City.MARGIN))
	if stop>=0: finish_time=s.hour*60+s.minute+City.quote(s,stop).walk

func walk_street(stop:int):
	var place=City.STOPS[stop]
	street_target(place[2],place[3],stop)

func next_street(dir:int):
	var i=City.district(s)+dir
	if i in range(City.ZONES.size()):
		street_target(i,175 if dir>0 else City.WIDTH[i]-175)

# One continuous distance axis across the four local coordinate systems.
# A road boundary consumes no time or money and doesn't discard the remaining step.
func street_tick(dt:float,axis:float,running:bool):
	if axis!=0:
		auto_walk=false
		route_stop=-1
	var i=City.district(s)
	var at=City.along(i,s.pos.x)
	var bike=City.biking(s)
	var new_x=at+axis*dt*((980 if running else 680) if bike else (560 if running else 333))
	if auto_walk: new_x=move_toward(at,route_end,dt*(1100 if bike else 640))
	var last=City.WIDTH.size()-1
	var limit=City.along(last,City.WIDTH[last]-City.MARGIN)
	new_x=clampf(new_x,0,limit)
	var traveled=absf(new_x-at)
	walking=traveled>0.001
	if walking:
		facing_left=new_x<at
		facing_up=false
		walk_clock+=traveled/324.0
		var local_x=new_x-City.along(i,0)
		if local_x>City.WIDTH[i]-City.MARGIN and i<last:
			local_x-=City.WIDTH[i]-2*City.MARGIN
			i+=1
		elif local_x<City.MARGIN and i>0:
			i-=1
			local_x+=City.WIDTH[i]-2*City.MARGIN
		if s.zone!=City.ZONES[i]:
			fade=0.21
			s.zone=City.ZONES[i]
			hits.clear()
		s.pos=Vector2(local_x,City.FEET[i])
		run.spend_minutes(traveled/City.PER_MINUTE/(2 if bike else 1))
	else: run.advance(dt)
	if auto_walk and absf(new_x-route_end)<0.01:
		auto_walk=false
		if route_stop==STATION: arrived=STATION_ID
		elif route_stop>=0:
			# Match the rounded-up minute on the ticket, even at low frame rates.
			run.spend_minutes(maxf(0,finish_time-s.hour*60-s.minute))
			arrived=City.LOCAL[i].find(route_stop)
		route_stop=-1

func street_art(index:int,rect:Rect2):
	var mix=clampf((s.hour+s.minute/60.0-17.0)/1.25,0,1)
	if mix<1: draw_texture_rect(DAY[index],rect,false)
	if mix>0: draw_texture_rect(DUSK[index],rect,false,Color(1,1,1,mix))

func street_effects(i:int,scroll:float):
	if i==0 or i==1:
		for j in 36:
			var x=fmod(j*333.3+clock*27+sin(j+clock*1.5)*27,City.WIDTH[i])-scroll
			var y=fmod(j*147.7+clock*(34+j%10),442)+207
			if x<0 or x>1536: continue
			fill(x,y,7,4,Color("ffc0db"))
			fill(x+4,y-3,4,5,Color("fff1eb"))
	else:
		for j in 42:
			var x=928+fmod(j*331,1327)-scroll
			var y=(337 if i==2 else 358)+j*17%72
			var k=maxf(0,sin(clock*2.4+j))
			fill(x-k*8,y,16*k,3,Color(1,1,0.85,k))
			fill(x,y-3*k,2,7*k,Color(1,1,1,k))
		if i==3:
			for j in 9:
				var age=fmod(clock+j*0.63,3.0)
				fill(258-scroll+(j%3)*46+age*15,456-age*43,12+age*2,10,Color(1,0.92,0.8,0.12*(3-age)))
	if i in [0,2,3]:
		for j in 4:
			var x=fmod(clock*40+j*63+1030,City.WIDTH[i])-scroll
			var y=133+j*11+sin(clock*2+j)*9
			for k in 4:
				var h=roundf(sin(clock*5+j)*k*1.4)
				fill(x-4*k-4,y-h,4,3,LIGHT)
				fill(x+4*k,y-h,4,3,LIGHT)

func sign_board(stop:int,local:int,scroll:float,near:int):
	var p=City.STOPS[stop]
	var x=p[3]-scroll
	var w=84+p[0].length()*24
	var y=390 if p[2]!=0 else 406
	var on=panel==""
	var hover=on and hit("go"+str(local),p[4]-scroll,213,p[5]-p[4],City.FEET[p[2]]-265)
	if x<w/2-20 or x>1556-w/2: return
	if on and hit("go"+str(local),x-w/2,y-28,w,60): hover=true
	var active=hover or near==local or (auto_walk and stop==route_stop)
	var work=s.firm>=0 and stop==s.firm+City.FIRM
	if active: y-=4
	box(x-w/2,y-27,w,54,GOLD if active else NAVY,work or active)
	icon(p[1],x-w/2+31,y,2)
	txt(p[0],x+18,y,24,INK if active else LIGHT,1)
	icon("arrow",x,y+36,1.5)
	if work: icon("star",x+w/2-4,y-27,2)

func bus_stop(i:int,scroll:float):
	var x=City.BUS_POLE[i]-scroll
	var y=City.FEET[i]-47
	if x< -90 or x>1626: return
	var hover=panel=="" and hit("station",x-60,y-189,120,193)
	slab(x-30,y-4,60,12,Color("29204566"),4)
	fill(x-8,y-158,16,159,INK)
	fill(x-4,y-158,7,157,Color("7394b3"))
	fill(x-18,y-10,36,13,INK)
	box(x-40,y-126,80,87,PAPER,false,2)
	for k in 4:
		fill(x-24,y-116+k*18,6,18,GREEN)
		fill(x-26,y-116+k*18,10,10,RED if k==i else BLUE)
		fill(x-9,y-116+k*18,34,4,BLUE)
		fill(x-9,y-109+k*18,25,3,Color("91a7bc"))
	box(x-58,y-188,116,59,GOLD if hover else NAVY,hover,3)
	icon("bus",x,y-158,3)
	if hover or City.at_station(s):
		slab(x-113,y-235,226,39,NAVY)
		txt("快线站  ·  省 2 元",x,y-215,20,GOLD,1,203)

func street_controls(i:int,near:int,scroll:float):
	var west=scroll<3 and i>0
	var east=scroll>=City.WIDTH[i]-1539 and i<3
	if west: button("west","<  "+City.NAMES[i-1],19,486,162,51,PAPER)
	if east: button("east",City.NAMES[i+1]+"  >",1355,486,162,51,PAPER)
	var hint="A / D 左右走     Shift 跑步     M 地图"
	if auto_walk and route_stop>=0:
		hint="前往 "+City.STOPS[route_stop][0]+"   ·   还要 %d 分钟"%City.quote(s,route_stop).walk
	elif City.at_station(s): hint="E  在站乘车    ·    票价减 2 元"
	elif near>=0: hint="E  进入 "+City.STOPS[City.LOCAL[i][near]][0]+"    ·    M  地图"
	elif s.pos.x<95 and i==0: hint="已到西端，向右走前往商务街"
	elif s.pos.x>City.WIDTH[i]-95 and i==3: hint="已到东端，向左走返回滨海公园"
	var hover=hit("map",455,742,550,53)
	box(455,742,550,53,NAVY,hover)
	txt(City.NAMES[i],482,768,23,GOLD)
	var line=614
	fill(line,766,358,5,BLUE)
	for j in City.LOCAL[i]:
		var x=line+roundf(358.0*City.STOPS[j][3]/City.WIDTH[i])
		slab(x-6,762,13,13,LIGHT,3)
	var px_x=line+roundf(358.0*s.pos.x/City.WIDTH[i])
	icon("pin",px_x,766,2)
	slab(486,802,484,40,Color("161730e6"))
	txt(hint,728,821,21,LIGHT,1,465)
	if near>=0 or City.at_station(s): hit("interact",486,802,484,40)

func arrival_text(minutes:int) -> String:
	var at=s.hour*60+int(s.minute)+minutes
	return "%02d:%02d"%[int(at/60.0),at%60]

func city_map():
	dialog("晴湾市    /    街区地图","pin",756,1356)
	var here=City.district(s)
	var x=dialog_x+29
	var y=top+58
	var q=City.quote(s,destination)
	var dest=City.STOPS[destination]
	txt("所在街区   "+City.NAMES[here]+"     "+run.time_label(),x+4,top+15,25)
	txt("现金 ¥ "+money(s.money),x+1293,top+15,25,GREEN,2)
	for i in 4:
		var dx=x+328*i
		box(dx,y,313,369,NAVY,i==here)
		street_art(i,Rect2(dx+8,y+8,297,99))
		txt(City.NAMES[i],dx+17,y+136,24,LIGHT)
		if i==here: txt("所在位置",dx+295,y+136,20,GOLD,2)
		fill(dx+7,y+171,299,5,BLUE)
		if i!=0: fill(dx-22,y+171,29,5,INK)
		for j in City.LOCAL[i]:
			var p=City.STOPS[j]
			var sx=dx+16+roundf(281.0*p[3]/City.WIDTH[i])
			slab(sx-6,y+167,13,13,GOLD if j==destination else LIGHT,2)
			var label=p[0]+("  ·  任职" if s.firm>=0 and j==s.firm+City.FIRM else "")
			button("stop_"+str(j),label,dx+12,y+195+City.LOCAL[i].find(j)*56,289,47,GOLD if j==destination else PAPER,p[1])
		if i==here:
			var sx=dx+16+roundf(281.0*City.road_x(s)/City.WIDTH[i])
			icon("pin",sx,y+171,2)
	var info=dest[6]
	if boarding: info="已签约，选择通勤方式前往公司"
	elif destination==City.HOME and run.homeless(): info="欠租中，补缴后才能回家"
	elif not q.near and not q.walk_ok: info="步行来不及，22:00 收工"
	elif s.money<q.fare and q.ride<q.walk: info="余额不足以乘车，可以免费步行"
	txt(dest[0]+"   /   "+info,x+4,top+471,24,INK,0,897)
	txt("在站上车，本次车费已减 2 元" if City.at_station(s) else "到沿街快线站乘车可省 2 元",x+1291,top+471,21,BLUE,2)
	rule(top+504)
	var foot="步行  %d 分钟     %s 到达   ·   免费"%[q.walk,arrival_text(q.walk)] if not q.near else "就在附近   ·   直接进入"
	var ride="城区快线  %d 分钟     %s 到达   ·   ¥ %d"%[q.ride,arrival_text(q.ride),q.fare] if q.walk>q.ride else "距离很近，步行更快"
	if City.biking(s):
		foot=foot.replace("步行","骑行")
		ride=ride.replace("步行","骑行")
	button("walk_route",foot,x,top+538,640,74,Color("b1eadc"),"pin",not q.walk_ok)
	button("ride_route",ride,x+658,top+538,640,74,GOLD,"bus",not q.ride_ok)

func bus_panel():
	hits.clear()
	fill(0,0,1536,864,Color("0b103b95"))
	box(279,267,978,309,NAVY,true)
	var p=clampf(bus_clock/1.15,0,1)
	txt("晴湾快线    /    "+City.NAMES[ride_from]+"   >   "+City.STOPS[destination][0],768,318,31,LIGHT,1)
	fill(343,439,850,7,BLUE)
	for i in 4:
		var x=343+i*283
		slab(x-10,433,21,21,GOLD if i in [ride_from,City.STOPS[destination][2]] else LIGHT,4)
		txt(City.NAMES[i],x,474,20,LIGHT,1)
	var start=343+ride_from*283
	var end=343+City.STOPS[destination][2]*283
	if start==end:
		start+=-97 if bus_east else 97
		end+=97 if bus_east else -97
	var bx=lerpf(start,end,smoothstep(0,1,p))
	draw_set_transform(Vector2(bx,405),0,Vector2(1 if bus_east else -1,1))
	icon("bus",0,0,5)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	txt("已付 %d 元    ·    行程 %d 分钟    ·    %s 到达"%[bus_cost,bus_minutes,run.time_label()],768,529,24,GOLD,1)
	hit("arrive",0,0,1536,864)
