extends "res://scripts/office_ui.gd"

var pilot_save="user://yunfan_pilot.save"
var pilot_old={}
var candidate
var pilot_error=false
var pilot_backup=false
var piece_flash=0.0
var piece_right=true
var shift_save=0.0

const PIECES=[
	["接口","数据","页面","服务","终端"],
	["咖啡","牛奶","椰浆","红茶","冰块"],
	["饭团","煎蛋","海苔","芝士","火腿"]]
const TINTS=[Color("80dcf8"),Color("fbc264"),Color("ff9382"),Color("7de2ad"),Color("cfaff9")]

func pilot_start_panel():
	dialog("云帆科技     /     生存试点","case",706,990,false)
	var x=dialog_x+35
	var y=top
	box(x,y,920,165,NAVY,true)
	slab(x+22,y+21,120,120,Color("82d4e0"))
	var hero=px.person(0,false,0,fmod(clock,4.0)>3.85)
	draw_texture_rect_region(hero,Rect2(x+23,y+23,118,118),Rect2(0,0,26,26))
	txt("试用期第一天",x+175,y+43,34,GOLD)
	txt("工资要等到第 7 天。房东说，第 4 天就得交租。",x+175,y+92,25,LIGHT)
	txt("研发实习生   ·   月薪 ¥ 3,650   ·   11 点前打卡",x+175,y+132,21,CYAN)
	for j in 3:
		var l=x+310*j
		box(l,y+188,300,107,LIGHT)
		icon(["coin","home","book"][j],l+39,y+240,3)
		txt(["开局现金","第 4 天房租","创业负债"][j],l+78,y+219,21,BLUE)
		txt(["¥ 720","¥ 1,250","¥ 22,000"][j],l+78,y+262,31,GREEN if j==0 else RED)
	txt("第 2 天还 600 元，吃饭另付。欠租只宽限两天，等不到发薪。",x+6,y+340,24)
	txt("按 L 吃饭   ·   F 部门动态   ·   B 查账   ·   1 倍速每小时 45 秒",x+6,y+390,22,BLUE)
	rule(y+429)
	if pilot_error:
		txt("试点存档无法读取，已停止写入，请保留原档。",768,y+476,24,RED,1)
		primary("pilot_back","返回",y+515)
		return
	var saved=candidate!=null
	var text="独立进度，标准旅程和另外两家公司不受影响。"
	if saved:
		text="上次进度    %s    第 %d 天    现金 ¥ %s"%[candidate.s.player,candidate.s.day,money(candidate.s.money)]
	txt(text,768,y+465,22,GREEN,1)
	button("pilot_back","返回",x,y+511,169,65)
	button("pilot_create","另开试点" if saved else "自定义角色",x+185,y+511,285,65)
	button("pilot_resume" if saved else "pilot_quick","继续上次试点" if saved else "普通难度  ·  第一天",x+486,y+511,434,65,GOLD,"flag")

func food_panel():
	dialog("晴湾食堂    /    "+run.time_label(),"cup",755,920)
	var x=dialog_x+30
	txt("现金 ¥ %s    体力 %d    饱腹 %d    健康 %d"%[money(s.money),s.energy,run.hunger(),s.pilot.health],x,top+12,25)
	txt("每 9 分钟消耗 1 饱腹。空腹无法开工，睡前饱腹低于 10 会伤身。",x,top+55,22,BLUE,0,850)
	for i in 5:
		var a=Yunfan.MEALS[i]
		var why=run.meal_reason(i)
		var hint="饱腹 +%d    体力 +%d    心情 +%d    健康 +%d"%[a[2],a[3],a[4],a[5]]
		if why: hint=why+"    /    "+hint
		row("eat_"+str(i),a[0]+"    ¥ %d    ·    %d 分钟"%[a[1],a[6]],hint,top+97+90*i,["cup","bolt","star","heart","heart"][i],GOLD if i==1 else LIGHT,why!="")
	txt("健康低于 45，睡眠少恢复 25 体力。体力低于 15 时熬夜会伤身。",768,top+569,21,BLUE,1)
	button("bike","通勤目标  ·  电动车",x,top+598,405,49,PAPER,"bus")
	button("close","继续今天",x+423,top+598,435,49,GOLD)

func bike_panel():
	dialog("通勤目标   /   第一辆电动车","bus",525,796)
	var x=dialog_x+34
	var y=top
	box(x,y,728,151,NAVY)
	for i in [0,1]:
		var at=x+67+106*i
		draw_circle(Vector2(at,y+104),29,INK)
		draw_circle(Vector2(at,y+104),19,PAPER)
		draw_circle(Vector2(at,y+104),11,BLUE)
	slab(x+45,y+62,80,36,GOLD)
	slab(x+53,y+48,63,18,INK)
	fill(x+110,y+87,49,12,CYAN)
	fill(x+152,y+28,16,70,CYAN)
	fill(x+127,y+26,37,10,GOLD)
	fill(x+160,y+44,17,17,LIGHT)
	txt("¥ "+money(Yunfan.BIKE_PRICE),x+242,y+50,35,GOLD)
	txt("街上移动更快，骑行耗时减半，免车费。",x+242,y+104,22,LIGHT,0,470)
	txt("手头 ¥ "+money(s.money)+"   ·   "+run.pressure().label,x,y+199,24)
	meter(x,y+241,728,24,s.money,Yunfan.BIKE_PRICE,CYAN)
	var owned=s.pilot.bike
	var gap=Yunfan.BIKE_PRICE-s.money
	var label="已拥有" if owned else ("还差 "+money(gap)+" 元" if gap>0 else "确认购买")
	button("food","返回",x,y+315,250,64)
	button("buy_bike",label,x+270,y+315,455,64,GOLD,"coin",owned or gap>0)

func shift_piece(lane:int,i:int,x:float,y:float):
	var shade=TINTS[i]
	if lane==0:
		slab(x-32,y-26,64,52,INK,5)
		fill(x-27,y-21,54,42,shade)
		for j in 3:
			fill(x-19,y-12+j*10,12+((i+j)%3)*10,5,INK)
		fill(x+10,y+8,10,5,LIGHT)
	elif lane==1:
		slab(x-20,y-20,40,49,INK)
		fill(x-15,y-16,30,40,[Color("97604b"),LIGHT,Color("99dfaa"),Color("d88549"),CYAN][i])
		fill(x-12,y-10,6,24,Color("ffffff88"))
		fill(x-25,y-22,50,8,INK)
		fill(x+8,y-34,7,14,INK)
	else:
		slab(x-31,y-21,62,45,INK,8)
		slab(x-26,y-16,52,34,[LIGHT,GOLD,Color("4b9775"),Color("ffb53a"),Color("f48982")][i],6)
		for j in 4: fill(x-16+10*j,y-10+(j%2)*11,6,6,Color("271d4155"))
		if i==1: slab(x-10,y-11,22,22,Color("ed752c"))

func shift_panel():
	var a=s.pilot.shift
	var lane=a.lane
	var complete=a.pick>=a.order.size()
	var wrong=a.pick>a.order.size()
	var kind=run.exercise()
	var label=["发布台","咖啡吧","夜市档口"][lane]
	dialog(label+"   /   "+a.name+"     "+run.shift_clock(),["case","cup","coin"][lane],774,1088,false)
	var x=dialog_x+34
	var y=top
	var n=run.ticket_count()
	var due=run.now_minute()+a.duration
	txt("本班进度",x,y+12,22,BLUE)
	meter(x+114,y,530,23,a.elapsed,a.duration,CYAN)
	txt("%02d:%02d 收工    已完成 %d / %d"%[int(due/60.0),due%60,a.good,n],x+1018,y+11,23,GREEN,2)
	box(x,y+56,1020,248,NAVY,true)
	var items=[Yunfan.RELEASES,Yunfan.DRINKS,Yunfan.SNACKS][lane]
	var subject=items[(s.pilot.work_no+a.round+s.seed)%items.size()]
	if kind=="debug": subject+="    /    排查错位"
	elif kind=="change": subject="收银找零    /    实收 100 元"
	txt("%02d    "%(a.round+1)+subject,x+29,y+96,28,GOLD)
	txt("已暂停" if not a.speed else (("已错过本单" if wrong else "已完成，准备下一单") if complete else "下一单还剩 %.1f 秒"%((15.0-fmod(a.elapsed,15.0))*0.75/a.speed)),x+987,y+96,23,CYAN,2)
	if kind=="change":
		txt("每份 %d 元，顾客要 %d 份。应该找回多少钱？"%[a.price,1+int(a.round/2.0)%4],768,y+189,32,LIGHT,1)
	var steps=5 if kind=="debug" else (0 if kind=="change" else a.order.size())
	for j in steps:
		var i=j if kind=="debug" else a.order[j]
		var cx=768+(j-(steps-1)/2.0)*183
		var done=j<a.pick and not wrong
		var here=j==a.pick and kind=="sequence"
		slab(cx-74,y+135,148,112,GREEN if done else (GOLD if here else BLUE),6)
		slab(cx-70,y+139,140,104,Color("246258") if done else Color("363c5d"),4)
		shift_piece(lane,i,cx,y+178)
		txt(PIECES[lane][i],cx,y+221,21,GOLD if here else LIGHT,1)
		if j<steps-1: txt(">",cx+92,y+191,24,GOLD if done else LIGHT,1)
	var clue=["按上方顺序连接模块","按配方依次加入原料","按订单顺序放入配料"][lane]+"    ·    点击下方卡片或按 1 至 5"
	if kind=="debug": clue="对照上方标准，选出下方唯一错误的模块。只有一次机会。"
	elif kind=="change": clue="选择下方正确的找零金额。只有一次机会。"
	if wrong: clue="本单未通过，金色数字对应正确选项  "+str(run.anomaly()+1)
	elif piece_flash>0 and not piece_right: clue="顺序不对，当前这单从头重试。"
	txt(clue,768,y+271,22,Color("ffb4b1") if piece_flash>0 and not piece_right else LIGHT,1)
	for i in 5:
		var l=x+i*207
		var hov=not complete and hit("piece"+str(i),l,y+325,190,128)
		var dy=-4 if hov else 0
		var k=(i+1+a.round%4)%5 if kind=="debug" and run.anomaly()==i else i
		box(l,y+325+dy,190,128,TINTS[k],hov or (complete and kind!="sequence" and i==run.anomaly()))
		txt(i+1,l+24,y+349+dy,21,INK,1)
		if kind=="change":
			var sum_due=run.change_due()+[0,5,-4,8,-9][posmod(i-run.anomaly(),5)]
			txt("¥ "+str(sum_due),l+95,y+397+dy,33,INK,1)
		else:
			shift_piece(lane,k,l+95,y+374+dy)
			txt(PIECES[lane][k],l+95,y+425+dy,24,INK,1)
	var reward="每单绩效 +2，最多 14。完成 75% 额外获得专业 +1，基础工作自动推进。"
	if a.key=="regular": reward="本班至少完成 2 单才计交付。每单额外绩效 +2，完成 %d 单专业 +1。"%ceili(n*0.75)
	if lane==2: reward="进货 %d 份，每份卖 %d 元。基础可卖 8 份，每单再备 4 份，受客流限制。"%[a.count,a.price]
	elif a.key=="late": reward="加班固定收入 125 元，完成订单还可拿操作奖励。"
	elif a.key in ["side","freelance","rush","consult","finish"]: reward="每单额外 +3 元，最多 36 元。班次结束后与报酬一起到账。"
	txt(reward,768,y+494,22,BLUE,1,1010)
	rule(y+527)
	txt("班次速度",x+6,y+581,22)
	for i in 4:
		var speed=[0,1,2,4][i]
		button("pace"+str(speed),["暂停","1×","2×","4×"][i],x+125+i*115,y+552,102,60,GOLD if a.speed==speed else LIGHT)
	button("shift_exit","保存班次，回标题",x+649,y+552,368,60,LIGHT,"note")
	txt("每 15 个游戏分钟来一单。按空格暂停或继续。",768,y+643,20,MUTE,1)

func payout_panel():
	var r=run.receipt
	dialog("收工了   /   "+r.title,"star",544,886,false)
	var x=dialog_x+31
	box(x,top,824,135,NAVY,true)
	for i in 3:
		var l=x+138+i*274
		var change=[r.net,r.due,r.xp][i]
		txt(["手头现金","待发工资","本次绩效"][i],l,top+36,23,LIGHT,1)
		txt("%+d"%change,l,top+88,35,GOLD if i==0 else CYAN,1)
	txt("完成 %d / %d 单    ·    现金 ¥ %s    ·    "%[r.good,r.total,money(s.money)]+run.pressure().label,768,top+182,24,INK,1,800)
	paragraph(r.line,x+15,top+242,790,22,BLUE)
	primary("next","继续    /    "+run.time_label(),top+342,"flag")

func pilot_guide():
	dialog("云帆科技   /   入职手册","book",668,896)
	var lines=[
		["通勤","按 M 去云帆科技，11 点前打卡，每天交付 3 份。"],
		["上班","功能开发每天一次，完成后计入交付。处理工单每班至少完成 2 单。"],
		["生活","按 L 吃饭或看诊。低饱腹工作更累，睡前注意健康。"],
		["外快","每天选一种。夜市亲自备餐，跑单要去指定地点签收。"],
		["账单","2 日还款，4 日交租，6 日再还，7 日发薪。逾期宽限两天。"],
		["周转","按 B 查账，每月在预支和短借中二选一。"],
		["晋升","F 找同事，C 看条件，升到第 3 级且达标 5 天可批量工作。"],
		["存档","云帆试点单独存档。按 Esc 可保存回标题。"]]
	for i in lines.size():
		txt(lines[i][0],dialog_x+40,top+20+i*56,23,GREEN)
		txt(lines[i][1],dialog_x+133,top+20+i*56,22,INK,0,725)
	primary("close","记住了",top+472)
