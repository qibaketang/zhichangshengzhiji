extends "res://scripts/office_ui.gd"

var pilot_save="user://yunfan_pilot.save"
var pilot_old={}
var candidate
var pilot_error=false
var pilot_backup=false
var shown_order=-1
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
	txt("J 今日任务   ·   M 地图   ·   F 部门动态   ·   B 查账",x+6,y+390,22,BLUE)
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

func agenda_panel():
	var goal=run.next_step()
	dialog("今日任务   /   第 %d 天     "%s.day+run.time_label(),"flag",654,948)
	var x=dialog_x+31
	box(x,top,886,126,NAVY,true)
	icon("flag",x+43,top+40,3)
	txt(goal.title,x+83,top+40,31,GOLD,0,760)
	txt(goal.detail,x+26,top+90,23,LIGHT,0,831)
	var duty=s.firm>=0 and not run.weekend() and not s.handover
	var titles=["工位打卡","赚取底薪","完成今日指标"]
	var lines=["11 点前到岗","应发 +%d 元"%int(run.salary()/5.0),"奖金 +%d 元"%run.bonus_today()]
	var done=[s.clocked,s.attended,s.paid]
	if not duty:
		titles=["本期应发","今日外快","今晚应付"]
		lines=["¥ "+money(run.accrued()),"¥ "+money(s.pilot.today_extra),"¥ "+money(run.schedule()[0].cost)]
		done=[false,false,false]
	for i in 3:
		var l=x+300*i
		box(l,top+144,286,112,Color("ceeee1") if done[i] else LIGHT)
		icon("star" if done[i] else ["case","coin","flag"][i],l+36,top+180,2)
		txt(titles[i],l+67,top+180,23,GREEN if done[i] else INK)
		var tag="已完成" if done[i] else lines[i]
		if duty and i==2: tag="%d / %d    "%[s.done,run.target()]+tag
		txt(tag,l+143,top+223,21,GREEN if done[i] else BLUE,1,258)
	var risk=run.pressure()
	txt("手头 ¥ "+money(s.money)+("    待发 ¥ "+money(run.accrued()) if duty else "    ·    周末" if run.weekend() else ""),x+4,top+295,23)
	if goal.id in ["bank","finance"] and not duty:
		txt("账单从现金中扣除",x+877,top+295,22,BLUE,2)
	else:
		txt(risk.label,x+877,top+295,23,RED if risk.level else GREEN,2)
	var career="重新入职后可以继续争取晋升。"
	if s.firm>=0:
		if s.level>=run.final_level(): career="最高职级已达成，下一步积攒资产，实现财务自由。"
		else:
			var g=run.targets()
			career="下一级 · %s    达标 %d/%d 天    绩效 %d/%d    专业 %d/%d    口碑 %d/%d"%[run.next_role(),s.wages,(s.level+1)*3,s.xp,g[0],s.skill,g[1],s.rep,g[2]]
	txt(career,x+4,top+341,21,BLUE,0,879)
	rule(top+376)
	var hint=""
	if run.hunger()<20:
		hint=run.supply_hint()+"   ·   按 M 查看位置" if goal.id!="supply" else "工位的打卡和交付进度会保留。"
	elif goal.id=="commute":
		var mins=City.quote(s,City.FIRM).walk
		if mins==0: hint="已到公司门口，进门后前往工位。"
		else: hint="现在出发，%s约 %d 分钟，预计 %s 到公司门口。"%["骑行" if City.biking(s) else "步行",mins,arrival_text(mins)]
	elif s.pilot.health<45: hint="健康低于 45，睡眠少恢复 25 体力。滨海公园有社区门诊。"
	elif s.energy<30 or s.mood<35: hint="公司茶水间可免费休息，海边球场也可以歇脚。"
	elif not run.request_block(): hint="午前可按 F 看晨会急单，验收奖金直接到手。"
	elif s.deadline: hint=run.project_brief()+"   ·   项目奖金 ¥ "+money(s.bonus)
	elif not duty: hint="按 O 查看今日机会，外快和月薪分开结算。"
	else: hint="每晚 20 点前完成指标可拿到当天的达标奖金。"
	txt(hint,768,top+418,22,BLUE,1,878)
	primary("follow_step",goal.button+"     Enter",top+465,"flag")

func grocery_panel():
	var store=City.STORE+City.district(s)
	dialog(City.STOPS[store][0]+"    /    "+run.time_label(),"cup",654,904)
	var x=dialog_x+31
	txt("现金 ¥ "+money(s.money),x,top+12,24,INK)
	txt("饱腹 %d     健康 %d"%[run.hunger(),s.pilot.health],x+839,top+12,23,BLUE,2)
	rule(top+49)
	txt("即买即食，已计入用餐时间。",x,top+86,22,BLUE)
	for i in 4:
		var a=Yunfan.MEALS[i]
		var why=run.meal_reason(i)
		var after=mini(100,run.hunger_at(run.now_minute()+a[6])+a[2])
		var hint="饱腹 %d → %d    体力 %+d    心情 %+d    健康 %+d"%[run.hunger(),after,mini(100-s.energy,a[3]),mini(100-s.mood,a[4]),mini(100-s.pilot.health,a[5])]
		var price="¥ %d"%a[1] if a[1] else "免费"
		var recommended=3 if s.money<8 else 1
		row("eat_"+str(i),a[0]+"    "+price+"    ·    %d 分钟"%a[6],why if why else hint,top+125+94*i,["cup","bolt","star","heart"][i],GOLD if i==recommended else LIGHT,why!="")
	txt("饱腹达到 65，处理工单省 4 体力。低于 20，多耗 9 体力。",768,top+509,21,BLUE,1,840)

func clinic_panel():
	dialog("滨海公园    /    社区门诊","heart",390,800)
	var a=Yunfan.MEALS[4]
	var why=run.meal_reason(4)
	txt("现金 ¥ %s     健康 %d / 100"%[money(s.money),s.pilot.health],768,top+21,26,INK,1)
	txt("健康低于 45，睡眠少恢复 25 体力。每天可看诊一次。",768,top+82,22,BLUE,1)
	row("eat_4","门诊治疗   ¥ %d   ·   %d 分钟"%[a[1],a[6]],why if why else "健康 %d → %d"%[s.pilot.health,mini(100,s.pilot.health+a[5])],top+147,"heart",GOLD,why!="")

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
	button("bag","返回背包",x,y+315,250,64)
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
	shown_order=a.round
	var lane=a.lane
	var change=run.exercise()=="change"
	var label=["发布台","咖啡吧","夜市档口"][lane]
	dialog(label+"   /   "+a.name,["case","cup","coin"][lane],774,1088,false)
	var x=dialog_x+34
	var y=top
	var n=run.ticket_count()
	var due=run.shift_start()+a.duration
	button("shift_pause","退出  Esc",x+862,y-83,157,47,GOLD)
	txt("完成 %d / %d"%[a.good,n],x,y+12,23,BLUE)
	meter(x+145,y,421,23,a.good,n,CYAN)
	txt("占用 %d 小时    %02d:%02d 收工"%[int(a.duration/60.0),int(due/60.0),due%60],x+1018,y+11,23,GREEN,2)
	box(x,y+56,1020,248,NAVY,true)
	var items=[Yunfan.RELEASES,Yunfan.DRINKS,Yunfan.SNACKS][lane]
	var subject=items[(s.pilot.work_no+a.round+s.seed)%items.size()]
	if change: subject="收银找零    /    实收 100 元"
	txt("%02d    "%(a.round+1)+subject,x+29,y+96,27,GOLD,0,680)
	var status="选找零金额" if change else "第 %d / %d 步"%[a.pick+1,a.order.size()]
	if piece_flash>0 and piece_right and a.pick==0: status="上一单完成！"
	txt(status,x+987,y+96,23,CYAN,2)
	if change:
		txt("每份 %d 元，顾客要 %d 份。应该找回多少钱？"%[a.price,1+int(a.round/2.0)%4],768,y+189,32,LIGHT,1)
	else:
		for j in a.order.size():
			var i=a.order[j]
			var cx=768+(j-(a.order.size()-1)/2.0)*183
			var done=j<a.pick
			var here=j==a.pick
			slab(cx-74,y+127,148,112,GREEN if done else (GOLD if here else BLUE),6)
			slab(cx-70,y+131,140,104,Color("246258") if done else Color("363c5d"),4)
			shift_piece(lane,i,cx,y+168)
			txt("%d   "%(i+1)+PIECES[lane][i],cx,y+214,22,GOLD if here else LIGHT,1)
			if j<a.order.size()-1: txt(">",cx+92,y+187,24,GOLD if done else LIGHT,1)
	var clue="选出应找的金额，算错可以重试。" if change else "按上方顺序点下方卡片，或按对应数字键 1 至 5"
	var error=piece_flash>0 and not piece_right
	if error:
		clue="金额不对，再算一次。" if change else "这一步需要「%s」，按 %d 继续，已完成步骤保留。"%[PIECES[lane][a.order[a.pick]],a.order[a.pick]+1]
	txt(clue,768,y+271,22,Color("ffb4b1") if error else LIGHT,1)
	for i in 5:
		var l=x+i*207
		var hov=hit("piece"+str(i),l,y+325,190,128)
		var dy=-4 if hov else 0
		box(l,y+325+dy,190,128,TINTS[i],hov)
		txt(i+1,l+24,y+349+dy,21,INK,1)
		if change:
			var sum_due=run.change_due()+[0,5,-4,8,-9][posmod(i-run.anomaly(),5)]
			txt("¥ "+str(sum_due),l+95,y+397+dy,33,INK,1)
		else:
			shift_piece(lane,i,l+95,y+374+dy)
			txt(PIECES[lane][i],l+95,y+425+dy,24,INK,1)
	var reward="完成 2 单可收工，做满另奖 %d 元。"%run.order_reward(n)
	if run.career_shift():
		reward="完成 2 单可收工，做满额外绩效 +%d（含心情 %+d），完成 %d 单专业 +1。"%[run.order_reward(n),run.morale_bonus(),ceili(n*.75)]
	elif lane==2: reward="进货 %d 份，每份卖 %d 元。做满可供应 %d 份，销量还看客流。"%[a.count,a.price,mini(a.count,8+int(a.duration/15.0)*4)]
	txt(reward,768,y+494,22,BLUE,1,1010)
	rule(y+527)
	button("shift_pause","暂停与退出",x,y+550,244,61,LIGHT)
	button("shift_exit","保存班次，回标题",x+260,y+550,328,61,LIGHT,"note")
	var action="再完成 %d 单可收工"%(2-a.good)
	if a.good>=2:
		var detail="绩效 +%d" if run.career_shift() else "奖励 +%d 元"
		action="收工   "+("按客流结算" if lane==2 else detail%run.order_reward(a.good))+"   Enter"
	button("shift_finish",action,x+605,y+550,414,61,GOLD,"flag",a.good<2)
	txt("不计时，做完立即换单。提前收工也会消耗整班时间和体力。",768,y+643,20,MUTE,1)

func shift_pause_panel():
	var a=s.pilot.shift
	dialog("暂停   /   "+a.name,"case",490,806,false)
	txt("已完成 %d / %d 单    ·    本班 %d 小时"%[a.good,run.ticket_count(),int(a.duration/60.0)],768,top+18,28,INK,1)
	txt("放弃后返回现场，清空本班进度，不消耗时间和体力，也没有收入。",768,top+77,21,BLUE,1,740)
	if a.good>=2: duo("shift_resume","继续操作  Esc","shift_finish","按整班耗时结算",top+136)
	else: primary("shift_resume","继续操作  Esc",top+136)
	button("shift_abandon","放弃本班，返回现场",dialog_x+28,top+213,750,60,Color("ffd2bc"))
	button("shift_exit","保存班次，回标题",dialog_x+28,top+290,750,60,LIGHT,"note")

func payout_panel():
	var r=run.receipt
	dialog("收工了   /   "+r.title,"star",599,908,false)
	var x=dialog_x+31
	box(x,top,846,135,NAVY,true)
	for i in 3:
		var l=x+141+i*282
		var change=[r.net,r.due,r.xp][i]
		txt(["手头现金","待发工资","本次绩效"][i],l,top+36,23,LIGHT,1)
		txt("%+d"%change,l,top+88,35,GOLD if i==0 else CYAN,1)
	txt("完成 %d / %d 单    ·    交付 %+d    ·    "%[r.good,r.total,r.units]+run.pressure().label,768,top+173,24,INK,1,820)
	txt("体力 %+d     心情 %+d     饱腹 %+d     心情对工单的加成 %+d"%[r.energy,r.mood,r.food,r.morale],768,top+221,22,BLUE,1,828)
	paragraph(r.line,x+12,top+279,818,22,BLUE)
	if s.pending>=0 or s.unread or s.result or s.hour>=22: primary("next","继续    /    "+run.time_label(),top+397,"flag")
	else: duo("next","返回现场","mission","下一步 · "+run.next_step().title,top+397)

func pilot_guide():
	dialog("云帆科技   /   入职手册","book",668,896)
	var lines=[
		["任务","J 查看任务。11 点前打卡，每天交付 3 份。按 M 找地点，公交站乘车。"],
		["上班","工单按顺序点，完成 2 单可收工，Esc 可退出。功能开发每天一次。"],
		["生活","便利店即买即食，茶水间休息，滨海公园看诊。电动车在背包中购买。"],
		["外快","每天选一种。夜市亲自备餐，跑单要去指定地点签收。"],
		["账单","2 日还款，4 日交租，6 日再还，7 日发薪。逾期宽限两天。"],
		["周转","按 B 查账，每月在预支和短借中二选一。"],
		["晋升","F 找同事，C 看条件，升到第 3 级且达标 5 天可批量工作。"],
		["存档","云帆试点单独存档。按 Esc 可保存回标题。"]]
	for i in lines.size():
		txt(lines[i][0],dialog_x+40,top+20+i*56,23,GREEN)
		txt(lines[i][1],dialog_x+133,top+20+i*56,22,INK,0,725)
	primary("close","记住了",top+472)
