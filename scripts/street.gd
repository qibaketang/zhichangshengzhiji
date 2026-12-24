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
var signed_route=false
var ride_to=0
var ride_from=0
var bus_clock=0.0
var bus_cost=0
var bus_minutes=0
var bus_east=true

func street_camera() -> float:
	return roundf(clampf(s.pos.x-768,0,City.WIDTH[City.district(s)]-1536))

func street_near() -> int:
	var stops=City.locations(s,City.district(s))
	for i in stops.size():
		if absf(s.pos.x-City.STOPS[stops[i]][3])<=110: return i
	return -1

func street_target(index:int,x:float,stop:int=-1):
	auto_walk=true
	route_stop=stop
	route_end=City.along(index,clampf(x,City.MARGIN,City.WIDTH[index]-City.MARGIN))
	if stop>=0: finish_time=s.hour*60+s.minute+City.quote(s,stop).walk
	elif stop==STATION: finish_time=s.hour*60+s.minute+City.station_walk(s).walk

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
		if route_stop==STATION or route_stop>=0:
			run.spend_minutes(maxf(0,finish_time-s.hour*60-s.minute))
			arrived=STATION_ID if route_stop==STATION else City.locations(s,i).find(route_stop)
		route_stop=-1

func street_art(index:int,rect:Rect2):
	var mix=clampf((s.hour+s.minute/60.0-17.0)/1.25,0,1)
	if mix<1: draw_texture_rect(DAY[index],rect,false)
	if mix>0: draw_texture_rect(DUSK[index],rect,false,Color(1,1,1,mix))

func street_effects(i:int,scroll:float):
	if run.scene_index()==2: return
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

# Visible feedback for the same showers that affect the station and evening sales.
func rain_layer(scroll:float):
	fill(0,0,1536,864,Color("25346657"))
	for j in 138:
		var x=roundf(fposmod(j*271.5-scroll*.72-clock*(117+j%13),1550))
		var y=roundf(fmod(j*137.17+clock*(608+j%17*13),864))
		var c=Color("cdf4ff8c") if j%4==0 else Color("dbeaff53")
		fill(x,y,2,8,c)
		fill(x-2,y+8,2,7,c)
	for j in 26:
		var age=fmod(clock*1.9+j*.61,1.0)
		var x=roundf(fposmod(41+j*167.5-scroll,1536))
		var y=roundf(648+fmod(j*47.0,102))
		var span=roundf(age*18)
		var c=Color(0.72,0.86,1.0,0.59*(1-age))
		fill(x-span,y,span*2,2,c)
		if j%2: fill(x-span/2,y+4,span,2,c)

# Ground lines come from the surrounding facade sills, independently of the walking lane.
const SHOP_BASE=[642,569,619,605]

func market_front(x:float,night:bool):
	draw_set_transform(Vector2(round(x),605),0,Vector2(3,3))
	slab(-92,-4,188,9,Color("1e234a65"),3)
	fill(-87,-95,174,94,INK)
	fill(-84,-93,168,90,Color("ffdda0"))
	for j in 18:
		fill(-84,-92+j*5,168,1,Color("d79865"))
	for k in [-1,1]:
		var side=30 if k>0 else -80
		fill(side,-58,51,52,INK)
		fill(side+2,-56,47,47,Color("cea668") if night else Color("516181"))
		for j in 4:
			var y=-10-j*11
			fill(side+3,y,45,1,Color("f8c974"))
			for m in 7:
				var shade=[GOLD,Color("ef715e"),LIGHT,Color("84b66c"),CYAN][(j*2+m/2)%5]
				var xx=side+4+m*6
				fill(xx,y-7,5,7,shade)
				fill(xx+1,y-6,3,2,LIGHT)
				fill(xx,y-2,5,2,Color("73345259"))
		fill(side+24,-57,2,48,INK)
		for m in 25: fill(side+3+m,-22-m,3,6,Color("ccffff48"))
		fill(side,-10,51,2,Color("cb4f39"))
	fill(-25,-63,50,63,INK)
	for j in 2:
		var left=-23+j*24
		fill(left,-60,22,58,Color("327481"))
		fill(left+2,-57,18,45,Color("ffb868") if night else Color("94d9db"))
		for k in 14: fill(left+2+k,-29-k,4,7,Color("fff4d96f"))
		fill(left,-25,22,3,LIGHT)
		fill(left+16-j*12,-35,2,11,INK)
	fill(-26,-2,52,3,Color("696380"))
	fill(-88,-98,176,26,INK)
	fill(-86,-96,172,22,Color("ba3938"))
	fill(-86,-96,172,2,Color("ff9573"))
	for k in 14:
		var xx=-91+k*13
		fill(xx,-73,13,15,INK)
		slab(xx,-72,13,13,LIGHT if k%2 else Color("f87b45"),1)
		fill(xx,-64,13,5,Color("67304144"))
	for k in [-1,1]:
		for j in 5:
			fill((42+j*8)*k,-87,4,4,GOLD)
		for j in 2:
			var xx=31+j*24 if k==1 else -80+j*24
			fill(xx,-18,24,18,INK)
			fill(xx+1,-17,22,15,Color("b56d41"))
			for n in 2: fill(xx+2,-13+n*6,20,2,Color("f0bc66"))
			for n in 8:
				var fx=xx+1+n%4*5
				var fy=-22+n/4*4
				slab(fx,fy,6,5,Color("c1db4f") if j==0 else Color("ff6b36"),1)
				fill(fx+2,fy,2,1,LIGHT)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	txt("海 湾 超 市",x,350,32,LIGHT,1)

func shopfront(stop:int,scroll:float):
	var place=City.STOPS[stop]
	var x=place[3]-scroll
	if x< -290 or x>1826: return
	if stop==City.SUPERMARKET:
		market_front(x,s.hour>=18)
		return
	var clinic=stop==City.CLINIC
	var tint=Color("5196bf") if clinic else [Color("229c89"),Color("2364a1"),Color("429c72"),Color("cf573f")][place[2]]
	var night=s.hour>=18
	var scale_px=2.65 if place[2]==1 else 3.0
	draw_set_transform(Vector2(round(x),SHOP_BASE[place[2]]),0,Vector2(scale_px,scale_px))
	# Pavement shadow, tiled sill, lit shop window and an inset entrance.
	slab(-52,-4,111,10,Color("281e4259"),3)
	slab(-46,-3,96,6,Color("30193286"),2)
	for j in 7:
		fill(43+j,-71+j,2,70-j,INK)
		fill(43+j,-69+j,1,66-j,Color("915b52"))
		fill(43+j,-66+j,1,2,tint)
	for j in 6: fill(45,-42+j*7,5,1,Color("52384a"))
	fill(-45,-70,90,70,INK)
	fill(-43,-68,86,66,Color("e7b683"))
	fill(-42,-66,84,60,Color("fff1c4"))
	for j in 9:
		fill(-43,-46+j*5,86,1,Color("ad6d504f"))
		fill(-43,-45+j*5,86,1,Color("fffdeb80"))
	fill(-43,-5,86,3,Color("704554"))
	fill(-39,-57,49,47,INK)
	fill(-37,-54,45,42,Color("ffd28a") if night else Color("466583"))
	if clinic:
		fill(-36,-53,43,34,Color("98c7ce"))
		for j in 7: fill(-36,-52+4*j,43,1,Color("d3f2de"))
		fill(-25,-47,22,22,LIGHT)
		fill(-18,-44,8,16,tint)
		fill(-22,-40,16,8,tint)
	else:
		for j in 3:
			var y=-16-11*j
			fill(-37,y,45,2,Color("ffda94"))
			for k in 6:
				var h=5+((k*2+j)%4)
				var c=[Color("ed7554"),GOLD,Color("8acabb"),Color("a48cd5"),Color("ebe5b8")][(k+j*3)%5]
				fill(-35+k*7,y-h,5,h,c)
				fill(-34+k*7,y-h,3,1,LIGHT)
				fill(-35+k*7,y-4,5,2,Color("ffffdc"))
				fill(-31+k*7,y-h,1,h,Color("47234966"))
				fill(-35+k*7,y,4,1,LIGHT)
		for j in 15:
			fill(-36+j,-27-j,3,6,Color("b4efff44"))
			fill(-9+j,-29-j,1,4,Color("b4efff40"))
		fill(-37,-54,45,9,Color("241b3941"))
		if night: fill(-38,-44,47,34,Color("ffc65129"))
	fill(-16,-55,2,43,INK)
	fill(-39,-10,49,2,tint)
	fill(-39,-10,49,1,LIGHT)
	fill(-40,-8,51,1,Color("614555"))
	fill(13,-57,26,55,INK)
	fill(15,-55,22,51,Color("306079"))
	fill(17,-51,18,33,Color("efb668") if night else Color("75a7b4"))
	for j in 10: fill(17+j,-34-j,2,6,Color("ddfcfd62"))
	fill(17,-50,18,2,Color("34618b"))
	fill(32,-49,2,26,Color("c0f4ff80"))
	fill(18,-22,16,2,tint)
	fill(16,-31,2,9,GOLD)
	fill(20,-13,12,6,tint)
	fill(11,-3,31,3,Color("ae8273"))
	fill(10,0,33,2,INK)
	fill(-48,-74,96,13,INK)
	fill(-46,-72,92,9,tint)
	fill(-46,-72,92,2,Color("ffffff8e"))
	fill(-42,-68,83,2,LIGHT)
	fill(-46,-65,92,2,Color("12284369"))
	for j in 3: fill(-16+j*11,-70,6,4,INK)
	for j in 3: fill(-15+j*11,-70,4,3,GOLD if night else LIGHT)
	# Canvas awning and scalloped valance.
	for k in 12:
		var px_x=-48+k*8
		var c=tint if k%2==0 else LIGHT
		fill(px_x,-63,8,13,INK)
		fill(px_x,-62,8,8,c)
		slab(px_x,-55,8,5,c,1)
		fill(px_x+1,-53,6,3,Color("3b24503d"))
		fill(px_x,-62,1,9,Color("413f603d"))
		fill(px_x+1,-61,6,2,Color("ffffff45"))
		fill(px_x,-55,8,1,Color("21203c46"))
		fill(px_x+1,-50,6,1,INK)
	fill(-43,-49,86,3,Color("42254155"))
	fill(-48,-5,17,5,INK)
	fill(-47,-15,15,12,Color("bf6c46"))
	fill(-48,-16,17,4,Color("ed9961"))
	fill(-45,-11,3,7,Color("f7af59"))
	fill(-35,-12,3,9,Color("9b4941"))
	for j in 11:
		var px_x=-51+(j*7)%16
		var py=-21-(j*3)%8
		slab(px_x,py,6,8,Color("7dbc51") if j%2 else Color("236658"),2)
		fill(px_x+1,py+1,3,2,Color("d4ed75"))
	if night:
		fill(-45,-48,89,45,Color("2b1c6e2b"))
		fill(-38,-48,47,2,Color("fff0ac"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func sign_board(stop:int,local:int,scroll:float,near:int):
	var p=City.STOPS[stop]
	var x=p[3]-scroll
	var w=84+p[0].length()*24
	var y=390 if p[2]!=0 else 406
	if stop>=City.STORE: y=SHOP_BASE[p[2]]-(349 if stop==City.SUPERMARKET else (244 if p[2]==1 else 266))
	if stop>=City.GARDEN: y=SHOP_BASE[p[2]]-DOOR_H[stop-City.GARDEN]-42
	var on=panel==""
	var hit_top=y-28 if stop>=City.STORE else 213
	var hover=on and hit("go"+str(local),p[4]-scroll,hit_top,p[5]-p[4],City.FEET[p[2]]-hit_top-52)
	if x<w/2-20 or x>1556-w/2: return
	if stop==City.SUPERMARKET:
		if on and (hover or near==local): icon("arrow",x,y+29,2)
		return
	if on and hit("go"+str(local),x-w/2,y-28,w,60): hover=true
	var receiver=stop==run.delivery_stop()
	var active=hover or near==local or (auto_walk and stop==route_stop) or receiver
	var work=s.firm>=0 and stop==s.firm+City.FIRM
	if active: y-=4
	box(x-w/2,y-27,w,54,GOLD if active else NAVY,work or active)
	icon(p[1],x-w/2+31,y,2)
	txt(p[0],x+18,y,24,INK if active else LIGHT,1)
	icon("arrow",x,y+36,1.5)
	if work: icon("star",x+w/2-4,y-27,2)
	if receiver:
		var label=Career.Courier.PARCELS[stop][1]+" · 待签收"
		slab(x-112,y-81,224,45,GREEN,5)
		txt(label,x,y-60,21,LIGHT,1,210)
	elif stop==run.activity_stop("rush") and not run.activity_block(run.activity("relief")):
		var label="招工  ·  "+run.activity("rush").name
		var light=on and hit("act_rush",x-121,y-82,242,45)
		slab(x-121,y-82,242,45,GOLD if light else GREEN,5)
		txt(label,x,y-60,21,INK if light else LIGHT,1,226)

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
	var active=hover or City.at_station(s) or route_stop==STATION
	slab(x-86,y-232,172,39,GOLD if active else NAVY)
	txt(City.NAMES[i]+"站",x,y-213,21,INK if active else LIGHT,1,162)
	if panel=="": hit("station",x-86,y-232,172,43)

func street_controls(i:int,near:int,scroll:float):
	var west=scroll<3 and i>0
	var east=scroll>=City.WIDTH[i]-1539 and i<3
	if west: button("west","<  "+City.NAMES[i-1],19,486,162,51,PAPER)
	if east: button("east",City.NAMES[i+1]+"  >",1355,486,162,51,PAPER)
	var hint="A / D 左右走     Shift 跑步"
	if auto_walk and route_stop>=0:
		hint="前往 "+City.STOPS[route_stop][0]+"   ·   "+arrival_text(City.quote(s,route_stop).walk)+" 到达"
	elif auto_walk and route_stop==STATION: hint="前往 "+City.NAMES[i]+"站"
	elif City.at_station(s): hint="E   查看公交线路"
	elif near>=0:
		var stop=City.locations(s,i)[near]
		hint="E   交给"+Career.Courier.PARCELS[stop][1] if stop==run.delivery_stop() else "E   进入 "+City.STOPS[stop][0]
	elif s.pos.x<95 and i==0: hint="已到西端，向右走前往商务街"
	elif s.pos.x>City.WIDTH[i]-95 and i==3: hint="已到东端，向左走返回滨海公园"
	var can_act=not auto_walk and (near>=0 or City.at_station(s))
	var hover=can_act and hit("interact",501,785,532,53)
	slab(501,785,532,53,NAVY if hover else Color("171933ed"),6)
	txt(City.NAMES[i],522,811,21,GOLD)
	fill(633,797,2,28,BLUE)
	txt(hint,830,811,21,GOLD if hover else LIGHT,1,376)

func arrival_text(minutes:int) -> String:
	var at=s.hour*60+int(s.minute)+minutes
	return "%02d:%02d"%[int(at/60.0),at%60]

func city_map():
	dialog("晴湾市    /    街区地图","pin",756,1356)
	var here=City.district(s)
	var x=dialog_x+29
	var y=top+52
	var q=City.quote(s,destination)
	var dest=City.STOPS[destination]
	var mode="骑行" if City.biking(s) else "步行"
	txt("当前   "+City.NAMES[here]+"     "+run.time_label(),x+4,top+14,24)
	txt("到公交站后可选择下车站点",x+1293,top+14,21,BLUE,2)
	for i in 4:
		var dx=x+328*i
		box(dx,y,313,397,NAVY,i==here)
		street_art(i,Rect2(dx+8,y+8,297,91))
		txt(City.NAMES[i],dx+17,y+124,24,LIGHT)
		if i==here: txt("所在位置",dx+295,y+124,20,GOLD,2)
		fill(dx+7,y+158,299,5,BLUE)
		if i!=0: fill(dx-22,y+158,29,5,INK)
		var entries=City.locations(s,i)
		for j in entries:
			var p=City.STOPS[j]
			var sx=dx+16+roundf(281.0*p[3]/City.WIDTH[i])
			slab(sx-6,y+154,13,13,GOLD if j==destination else LIGHT,2)
			var label=p[0]+("  ·  任职" if s.firm>=0 and j==s.firm+City.FIRM else "")
			if j==run.delivery_stop(): label=p[0]+" · 签收"
			button("stop_"+str(j),label,dx+12,y+175+entries.find(j)*44,289,38,GOLD if j==destination else PAPER,p[1])
		icon("bus",dx+16+roundf(281.0*City.BUS_POLE[i]/City.WIDTH[i]),y+160,1.5)
		if i==here: icon("pin",dx+16+roundf(281.0*City.road_x(s)/City.WIDTH[i]),y+157,2)
	var info=dest[6]
	if destination==run.delivery_stop():
		info="%s等在门口   ·   剩 %d 分钟，签收需 %d 分钟"%[Career.Courier.PARCELS[destination][1],s.courier.end-run.now_minute(),s.courier.sign]
		if run.remaining_trip()>s.courier.end-run.now_minute(): info+="   ·   预计会超时"
	elif signed_route: info="已签约，前往公司报到"
	elif destination==City.HOME and run.homeless(): info="欠租中，补缴后才能回家"
	elif not q.near and not q.walk_ok: info=mode+"时间不足，午夜休息"
	txt(dest[0]+"   /   "+info,x+4,top+485,24,INK,0,1024)
	txt("现金 ¥ "+money(s.money),x+1291,top+485,22,GREEN,2)
	rule(top+515)
	var foot=mode+"至"+dest[0]+"   %d 分钟   %s 到达"%[q.walk,arrival_text(q.walk)]
	if q.near: foot="门口签收" if destination==run.delivery_stop() else "进入"+dest[0]
	var stop=City.station_walk(s)
	var station=mode+"至"+City.NAMES[here]+"站    %d 分钟"%stop.walk
	if stop.near: station="查看本站线路"
	button("walk_route",foot,x,top+544,739,73,GOLD,"pin",not q.walk_ok)
	button("station",station,x+756,top+544,542,73,PAPER,"bus",not stop.walk_ok)

func station_panel():
	var here=City.district(s)
	dialog("晴湾公交    /    "+City.NAMES[here]+"站","bus",624,900)
	var x=dialog_x+32
	txt("请选择下车站",x,top+11,25)
	txt(run.time_label()+"    现金 ¥ "+money(s.money),x+835,top+11,24,GREEN,2)
	box(x,top+51,836,108,NAVY)
	fill(x+97,top+89,642,6,BLUE)
	for i in 4:
		var px_x=x+97+i*214
		if i==here: icon("bus",px_x,top+90,2.2)
		else: slab(px_x-9,top+83,18,18,LIGHT,4)
		txt(City.NAMES[i]+"站",px_x,top+129,21,GOLD if i==here else LIGHT,1)
	var slot=0
	for i in 4:
		if i==here: continue
		var q=City.bus_quote(s,i)
		var places=[]
		for j in City.locations(s,i): places.append(City.STOPS[j][0])
		var title=City.NAMES[i]+"站      ¥ %d    ·    %d 分钟    ·    %s 到站"%[q.fare,q.minutes,arrival_text(q.minutes)]
		if q.reason: title+="    "+q.reason
		row("ride_"+str(i),title,"附近    "+"  /  ".join(places),top+183+slot*90,"bus",LIGHT,q.reason!="")
		slot+=1
	txt("选择站点后扣费上车。下车后需自行前往目的地。",768,top+479,21,BLUE,1)

func bus_panel():
	hits.clear()
	fill(0,0,1536,864,Color("0b103b95"))
	box(279,267,978,309,NAVY,true)
	var p=clampf(bus_clock/1.15,0,1)
	txt("晴湾公交    /    "+City.NAMES[ride_from]+"站   >   "+City.NAMES[ride_to]+"站",768,318,31,LIGHT,1)
	fill(343,439,850,7,BLUE)
	for i in 4:
		var x=343+i*283
		slab(x-10,433,21,21,GOLD if i in [ride_from,ride_to] else LIGHT,4)
		txt(City.NAMES[i],x,474,20,LIGHT,1)
	var start=343+ride_from*283
	var end=343+ride_to*283
	var bx=lerpf(start,end,smoothstep(0,1,p))
	draw_set_transform(Vector2(bx,405),0,Vector2(1 if bus_east else -1,1))
	icon("bus",0,0,5)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	txt("已付 %d 元    ·    行程 %d 分钟    ·    %s 到达"%[bus_cost,bus_minutes,run.time_label()],768,529,24,GOLD,1)
	hit("arrive",0,0,1536,864)
const VENUE_DOORS=[null,
	preload("res://assets/neighborhood/clubs.png"),preload("res://assets/neighborhood/bars.png"),
	preload("res://assets/neighborhood/diners.png"),preload("res://assets/neighborhood/tickets.png")]
const DOOR_H=[175,235,247,216,218]

func venue_front(stop:int,scroll:float):
	var p=City.STOPS[stop]
	var x=p[3]-scroll
	if x< -290 or x>1826: return
	var i=stop-City.GARDEN
	var base=SHOP_BASE[p[2]]
	var w=[320,324,373,314,222][i]
	var h=DOOR_H[i]
	var l=round(x-w*.5)
	if i>0:
		fill(l+5,base-8,w-10,11,Color("15142866"))
		draw_texture_rect(VENUE_DOORS[i],Rect2(l,base-h+2,w,h),false)
		return
	# Open footpath between the two short railings.
	for k in [l+48,l+w-84]:
		fill(k-3,base-6,50,9,Color("15142855"))
		box(k,base-119,36,119,Color("a38a75"))
		slab(k-4,base-125,45,15,LIGHT)
		slab(k+4,base-152,28,28,Color("ffe7a5"))
		slab(k,base-159,36,9,GREEN)
	for k in [l-33,l+w-44]:
		for j in 6:
			fill(k+j*14,base-73+j%2*5,6,70,GREEN)
		fill(k,base-59,80,6,GREEN)
		fill(k,base-17,80,6,GREEN)
	fill(l+77,base-135,w-150,12,GREEN)
	box(x-84,base-158,168,50,Color("317861"))
	txt("听  潮",x,base-133,25,LIGHT,1)
