extends "res://scripts/neighborhood_ui.gd"

const FELT=Color("206557")
const MILK=Color("ffeac3")
const REEL_COLORS=["e84a53","f7a42c","aa79f6","ffce45","69dfc1"]
const POTS=[392,768,1144]
const FLAVOR_TINT=["91d667","ffb045","5acbfa","f55f8b"]

func draw_activity():
	var g=s.venue_game
	if not g: return
	var k=g.key
	if k!="collect": fill(0,0,1536,864,Color("10122a74"))
	var a=Venue.RULES[k]
	box(42,26,1452,87,NAVY,true)
	icon(City.STOPS[City.GARDEN+host][1],86,69,3)
	txt(a[1],138,68,32,GOLD)
	txt(City.STOPS[City.GARDEN+host][0]+"   /   "+run.time_label(),745,68,23,LIGHT,1)
	txt("¥ "+money(s.money),1234,68,26,CYAN,2)
	var leave="早退" if k in ["mix","cook"] else "离开"
	if not g.done:
		if k in ["scratch","slots","collect"]:
			txt("Esc  结算" if k=="collect" else "Esc  开奖",1371,67,23,LIGHT,1)
		else: button("exit_game",leave+"  Esc",1264,42,206,56)
	match k:
		"cards": draw_cards(g)
		"chess": draw_board(g)
		"pool": draw_pool(g)
		"slots": draw_machine(g)
		"scratch": draw_lottery(g)
		"cook": draw_cook(g)
		"mix": draw_mix(g)
		"collect": draw_park(g)
		"walk":
			var entry=Venue.PARK_EVENTS[g.story]
			if not g.done:
				draw_speech(5+s.gender,s.player+"  ·  心声",entry[0],"海边偶遇")
				button("park_0","1  "+entry[1]+"   ·   "+Venue.park_hint(g,0),118,746,626,57,GOLD)
				button("park_1","2  "+entry[2]+"   ·   "+Venue.park_hint(g,1),764,746,632,57)
		"meal":
			box(525,169,486,355,Color("a45a42"))
			draw_bowl(767,327,1,2)
		"listen":
			draw_circle(Vector2(760,342),189,INK)
			for i in 16: draw_arc(Vector2(760,342),76+6*i,0,TAU,72,Color("354260"),2)
			draw_circle(Vector2(760,342),67,Color("e9786f"))
			draw_circle(Vector2(760,342),9,LIGHT)
			icon("star",760+39*cos(clock*3),342+39*sin(clock*3),2.5)
	if g.done:
		hits.clear()
		if k in ["chess","pool"] and Input.is_key_pressed(KEY_TAB): return
		box(69,607,1398,225,NAVY,true)
		var net=g.pay-g.cost
		var title="本次结算"
		if g.has("outcome"): title={1:"赢了！",2:"平局",-1:"惜败"}.get(g.outcome,title)
		elif k in ["cook","mix"]: title=("全单合格！" if g.score==5 else "收工结账")
		elif k in ["scratch","slots"]: title="中奖啦！" if net>0 else ("收回票钱" if net==0 else "本次结果")
		elif k=="collect": title="已回收 %d / 6 件"%g.pay
		txt(title,108,651,28,GOLD)
		txt("现金 %+d   ·   心情 %+d   ·   用时 %d 分钟"%[net,g.mood,a[2]],1407,651,24,CYAN,2)
		paragraph(g.info,111,710,1285,25,LIGHT)
		button("exit_game",("继续   " if s.hour>=24 else ["回到公园","回到球房","回到吧台","回到饭店","回到柜台"][host])+"   Enter",1074,752,345,58,GOLD)
		var changes=[]
		if s.energy!=g.before[0]: changes.append("体力 %+d"%(s.energy-g.before[0]))
		if s.friends[host]!=g.before[1]: changes.append("交情 %+d"%(s.friends[host]-g.before[1]))
		if pilot() and run.hunger()!=g.before[2]: changes.append("饱腹 %+d"%(run.hunger()-g.before[2]))
		if k in ["chess","pool"]: changes.append("按住 Tab 看终局")
		txt("    ·    ".join(changes),110,785,22,CYAN,0,903)

func draw_cards(g:Dictionary):
	box(185,136,1166,536,Color("753e36"))
	box(200,151,1136,506,FELT,true)
	for j in 2:
		var y=194+211*j
		var hand=g.hands[1-j]
		var hide=j==0 and not g.done
		txt(["乔一川","我"][j],263,y+44,27,LIGHT)
		txt("？ 点" if hide else "%d 点"%Table.total(hand),263,y+104,33,GOLD)
		var stride=mini(144,floori(716.0/maxi(hand.size()-1,1)))
		for a in hand.size():
			var x=427+stride*a
			if hide and a==1:
				box(x,y,124,177,Color("574d86"),true)
				for m in 4:
					for n in 6: icon("star",x+23+m*26,y+23+n*26,1)
				continue
			box(x,y,124,177,LIGHT)
			var suit=floori(hand[a]/13.0)
			var hue=RED if suit in [1,3] else INK
			txt(Table.RANKS[hand[a]%13],x+15,y+29,30,hue)
			txt(Table.RANKS[hand[a]%13],x+62,y+84,53,hue,1)
			txt(Table.SUITS[suit],x+62,y+144,22,hue,1)
	if not g.done:
		txt("J、Q、K 算 10，A 算 1 或 11。超过 21 点就输。",768,614,23,LIGHT,1)
		button("hit","1   再来一张",326,716,428,79,GOLD)
		button("stand","2   停牌",782,716,428,79)

func draw_board(g:Dictionary):
	box(258,143,664,664,Color("905032"))
	box(269,154,642,642,Color("edb870"),true)
	for i in Table.N:
		fill(295,180+i*59,592,2,Color("784832"))
		fill(295+i*59,180,2,592,Color("784832"))
	for i in [24,30,60,90,96]: draw_circle(Vector2(296+(i%11)*59,181+floori(i/11.0)*59),5,Color("583424"))
	for k in Table.N*Table.N:
		var x=296+k%11*59
		var y=181+floori(k/11.0)*59
		var v=g.grid[k]
		if not v:
			if not g.done and hit("stone_"+str(k),x-29,y-29,59,59):
				draw_circle(Vector2(x,y),24,Color("14142687"))
			continue
		if k==g.last and not g.done and stone_reply>0:
			if stone_reply>.115: continue
			y-=roundi(30*pow(stone_reply/.115,2))
		draw_circle(Vector2(x+1,y+4),26,Color("341c2777"))
		draw_circle(Vector2(x,y),25,INK if v==1 else Color("c7cedc"))
		draw_circle(Vector2(x,y-2),23,Color("222332") if v==1 else LIGHT)
		draw_circle(Vector2(x-8,y-10),6,Color("595468") if v==1 else Color.WHITE)
		if k==g.last: draw_circle(Vector2(x,y),6,RED)
	box(962,218,368,356,NAVY,true)
	txt("五子连珠",1146,265,30,GOLD,1)
	txt("你执黑先手",1146,323,26,LIGHT,1)
	txt("红点是乔一川的落子",1146,377,22,CYAN,1)
	txt("横、竖、斜都算",1146,426,22,CYAN,1)
	txt("第 %d 手"%g.moves,1146,514,33,LIGHT,1)
	if g.done and Input.is_key_pressed(KEY_TAB): return

func ball(x,y,r,hue):
	draw_circle(Vector2(x+3,y+6),r,Color("0f172968"))
	draw_circle(Vector2(x,y),r,INK)
	draw_circle(Vector2(x,y-1),r-2,hue)
	draw_circle(Vector2(x-r*.27,y-r*.42),r*.22,Color("ffffffbb"))

func draw_pool(g:Dictionary):
	box(135,147,1266,572,Color("713836"),true)
	box(162,174,1212,518,Color("227568"))
	for i in 21: fill(200+i*56,196,18,3,Color("72ae8d4a"))
	for hole in Table.POCKETS:
		draw_circle(hole,34,Color("d89958"))
		draw_circle(hole,29,Color("17142a"))
	var white=g.balls[0]
	if not g.moving and not g.done:
		hit("aim",Table.L,Table.T,Table.R-Table.L,Table.B-Table.T)
		var dir=(g.aim-white).normalized()
		for n in 65:
			var p=white+dir*(25+n*13)
			if not Rect2(Table.L,Table.T,Table.R-Table.L,Table.B-Table.T).has_point(p): break
			draw_circle(p,2.5,Color("ffffffb2"))
			var stop=false
			for b in range(1,4):
				if p.distance_to(g.balls[b])<35: stop=true
			if stop:
				draw_arc(p,17,0,TAU,32,LIGHT,2)
				break
		draw_line(white-dir*37,white-dir*163,Color("cb8848"),9)
		draw_line(white-dir*37,white-dir*163,Color("f7d690"),4)
		draw_arc(g.aim,13,0,TAU,20,GOLD,2)
	for j in 4:
		if g.balls[j].x>0: ball(g.balls[j].x,g.balls[j].y,17,[LIGHT,GOLD,Color("f85d59"),Color("6ac1fe")][j])
	if g.done: return
	box(135,747,1266,81,NAVY)
	txt("进袋 %d / 3   剩 %d 杆"%[Table.scored(g),6-g.shots],162,785,25,LIGHT)
	txt("白球落袋，已复位" if g.scratch and not g.moving else "点桌面瞄准",580,786,21,CYAN,1)
	for j in 3:
		var power=[28,65,100][j]
		button("power_"+str(power),["轻","中","重"][j],728+j*118,759,105,55,GOLD if g.power==power else PAPER,"",g.moving)
	button("strike","击球   空格",1104,758,277,57,GOLD,"",g.moving)

func fruit(k:int,x:float,y:float):
	var color=Color(REEL_COLORS[k])
	if k==4: icon("star",x,y,7)
	elif k==0:
		draw_line(Vector2(x-24,y+12),Vector2(x+9,y-49),GREEN,7)
		draw_line(Vector2(x+25,y+13),Vector2(x+9,y-49),GREEN,7)
		for i in [-1,1]: ball(x+i*26,y+17,26,color)
	elif k==1:
		ball(x,y+6,46,color)
		slab(x-1,y-48,31,14,GREEN)
	elif k==2:
		for i in 3:
			for j in 3-i: ball(x+(j-1)*34+i*17,y-22+i*31,19,color)
		slab(x-11,y-55,38,13,GREEN)
	else:
		draw_circle(Vector2(x,y+37),13,INK)
		draw_circle(Vector2(x,y-10),35,color)
		slab(x-35,y-7,70,40,color)
		slab(x-48,y+20,96,14,Color("f48931"))

func draw_machine(g:Dictionary):
	box(297,142,942,447,Color("863251"),true,10)
	for i in 17:
		draw_circle(Vector2(343+i*53,175),8,GOLD if (i+floori(clock*6))%2 else LIGHT)
	txt("晴 湾   ★   水 果 机",768,226,38,GOLD,1)
	for i in 3:
		var x=489+i*279
		box(x-124,276,248,226,MILK,true)
		var k=g.reels[i] if g.done or g.elapsed>1.0+i*.45 else floori(g.elapsed*15+i*2)%5
		fruit(k,x,373)
		txt(Venue.FRUIT[k],x,460,23,INK,1)
	txt("两同返 2 元     ·     三同返 15 元",768,548,24,LIGHT,1)
	if not g.done: button("reveal","直接看结果",585,687,365,65,GOLD)

static func scratch_area(i:int) -> Rect2:
	return Rect2(401+i%3*248,288+floori(i/3.0)*144,238,130)

func draw_lottery(g:Dictionary):
	box(277,145,982,440,Color("aa3044"),true,9)
	txt("海风刮刮乐",332,210,40,MILK)
	txt("幸运号",926,212,28,LIGHT)
	ball(1102,211,47,GOLD)
	txt(g.win,1101,211,39,INK,1)
	for j in 6:
		var rect=scratch_area(j)
		box(rect.position.x,rect.position.y,238,130,LIGHT)
		txt(g.numbers[j],rect.get_center().x,rect.get_center().y,54,RED if g.numbers[j]==g.win else INK,1)
		if not g.done:
			for n in 48:
				if not g.scraped[48*j+n]:
					fill(rect.position.x+3+n%8*29,rect.position.y+2+floori(n/8.0)*21,30,22,Color("a1afc2") if n%3 else Color("b3bfd1"))
	if not g.done:
		box(276,627,982,167,NAVY)
		txt("按住鼠标划过银色区域，找出幸运号",768,669,26,LIGHT,1)
		button("reveal","全部刮开",607,705,322,61,GOLD)

func draw_bowl(x,y,type:int,scale_px:float):
	draw_set_transform(Vector2(x,y),0,Vector2(scale_px,scale_px))
	for j in 10:
		fill(-71+j*4,j*6,142-j*8,7,Color("4b77a1") if j in [2,3,8] else MILK)
	draw_set_transform(Vector2(x,y),0,Vector2(scale_px,scale_px*.46))
	draw_circle(Vector2.ZERO,76,LIGHT)
	draw_circle(Vector2.ZERO,67,Color("bb6737"))
	for j in 5: draw_arc(Vector2(j*15-30,-4),29,0,TAU,13,GOLD,3+type*2)
	draw_circle(Vector2(-21,-20),23,LIGHT)
	draw_circle(Vector2(-21,-20),13,Color("ffa742"))
	for j in 8: fill(13+sin(j*8)*22,-32+j*8,9,10,Color("399550"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_cook(g:Dictionary):
	box(158,141,1220,136,Color("713d34"))
	txt("待下锅",193,185,25,GOLD)
	for i in 5:
		var x=341+i*196
		var t=g.orders[i]
		box(x,160,177,98,PAPER if i>=g.loaded else Color("cfb499"),i==g.loaded)
		txt(Venue.NOODLES[t],x+88,186,26,INK,1)
		txt("%d 拍"%(t+2) if i>=g.loaded else "已下锅",x+88,227,22,BLUE,1)
	txt("工钱 ¥%d"%Venue.wage(g),191,233,22,LIGHT)
	for j in 3:
		var x=POTS[j]
		var t=g.tray[j]
		var v=g.boil[j]
		var goal=t+2
		var done=t>=0 and v==goal
		box(x-175,300,350,301,NAVY,done)
		if t<0:
			txt("空锅",x,354,28,CYAN,1)
			slab(x-79,452,158,63,BLUE)
			slab(x-103,464,206,13,MUTE)
			slab(x-83,442,166,16,LIGHT)
		else:
			txt(Venue.NOODLES[t]+"   %d / %d 拍"%[v,goal],x,350,27,GOLD if done else LIGHT,1)
			draw_bowl(x,459,t,1.0)
			for m in 3:
				var up=fmod(clock*41+m*19,51)
				fill(x-27+m*28+sin(clock*4+m)*4,420-up,5,10,Color(1,1,1,1-up/51))
			meter(x-129,550,258,21,v,goal,GOLD if done else (RED if v>goal else CYAN))
		if not g.done:
			var action="下锅" if t<0 else ("出锅！" if done else ("过火 · 盛出" if v>goal else "夹生 · 盛出"))
			button("pot_"+str(j),action+"   "+str(j+1),x-156,620,312,62,GOLD if done else PAPER,"",t<0 and (g.loaded>=5 or g.beats>=Venue.BEATS))
	if g.done: return
	box(178,705,1180,124,NAVY)
	txt("剩 %d 拍   ·   三口锅同时煮，刚好时点出锅。"%(Venue.BEATS-g.beats) if g.beats<Venue.BEATS else "到点关火。把锅里的面盛出来，按合格份数结账。",213,741,24,LIGHT)
	txt(g.notice+"    已交 %d / 5 碗   合格 %d 碗"%[g.round,g.score],213,791,23,CYAN)
	button("stir","翻勺 +1 拍    空格",934,733,385,69,GOLD,"",g.tray==[-1,-1,-1] or g.beats>=Venue.BEATS)

func draw_mix(g:Dictionary):
	var i=mini(4,g.round)
	var t=g.orders[i]
	box(160,141,1216,444,NAVY,true)
	txt("订单  %d / 5"%(i+1),212,198,26,GOLD)
	txt(Venue.DRINKS[t],212,272,46,LIGHT)
	txt("加入 "+Venue.FLAVORS[t]+"    ·    停在绿色区间",212,337,24,CYAN)
	txt("已合格 %d 杯     工钱 ¥%d"%[g.score,Venue.wage(g)],212,402,27,GOLD)
	txt(g.notice,212,472,23,LIGHT)
	txt("选原料后自动倒入，错过刻度可以等下一次。",212,539,21,CYAN)
	var v=Venue.pour(g) if g.picked>=0 else 0
	var y=535-g.marks[i]*3
	box(987,200,240,349,Color("334b74"))
	if v: fill(996,535-v*3,222,v*3,Color(FLAVOR_TINT[g.picked]))
	fill(979,y-30,256,60,Color("6effa166"))
	fill(979,y-31,256,4,Color("76f797"))
	fill(979,y+29,256,4,Color("76f797"))
	for j in 11: fill(1198,535-j*30,22,3,LIGHT)
	txt("目标 "+str(g.marks[i]),960,y,21,LIGHT,2)
	txt("%d"%v,1280,535-v*3,27,GOLD,1)
	if g.done: return
	for j in 4:
		button("flavor_"+str(j),str(j+1)+"  "+Venue.FLAVORS[j],168+303*j,618,289,75,Color(FLAVOR_TINT[j]),"",g.picked>=0 and j!=g.picked)
	button("stop","停手    空格" if g.picked>=0 else "先选一种原料",458,736,620,78,GOLD,"",g.picked<0)

func draw_park(g:Dictionary):
	for j in g.spots.size():
		if j in g.found: continue
		var p=g.spots[j]
		var x=p[0]
		var y=p[1]
		var hover=not g.done and hit("found_"+str(j),x-40,y-42,80,84)
		fill(x-25,y+21,54,7,Color("26223655"))
		if p[2]==0:
			slab(x-13,y-14,26,38,Color("96e8fd"))
			slab(x-8,y-26,16,16,Color("71c7d9"))
			fill(x-10,y-30,20,7,BLUE)
			fill(x-12,y,24,13,Color("339289"))
			fill(x-6,y-10,5,30,LIGHT)
		elif p[2]==1:
			box(x-25,y-15,50,39,Color("c88045"))
			fill(x-5,y-14,12,37,MILK)
		else:
			for m in 6: fill(x-18+m*6,y+10-m*4,7,6+mini(m,5-m)*6,Color("ad6e37"))
		if hover: draw_arc(Vector2(x,y),38,0,TAU,24,GOLD,4)
	if g.done: return
	box(144,712,1248,113,NAVY,true)
	txt("点选地上的瓶子和纸箱，枯叶不用捡。",185,768,26,LIGHT)
	txt("找到 %d / 6"%Venue.collect_pay(g),965,768,25,GOLD,2)
	button("exit_game","送去回收",1047,735,310,64,GOLD)
