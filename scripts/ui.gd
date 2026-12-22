extends Control

const Yunfan=preload("res://scripts/yunfan.gd")
const Career = preload("res://scripts/career.gd")
const Pixels = preload("res://scripts/pixels.gd")
const FONT = preload("res://assets/fusion.ttf")
const INK = Color("24223c")
const NAVY = Color("29304e")
const BLUE = Color("475f86")
const PAPER = Color("fff2ce")
const LIGHT = Color("fffbe9")
const GOLD = Color("ffca50")
const GREEN = Color("198374")
const MUTE = Color("756880")
const RED = Color("b84044")
const SHADOW = Color("16153577")
const EDGE = Color("b67551")
const CYAN = Color("72dfeb")
var px = Pixels.new()
var run = Career.new()
var s:Dictionary
var hits=[]
var pointer=Vector2(-500,-500)
var panel=""
var selected=-1
var focus=-1
var clock=0.0
var toast=""
var toast_time=0.0
var music=true
var sound=true
var saved_ok=true
var prev_panel=""
var dialog_x=0
var dialog_w=0
var top=0
var preview=false
var history_page=0
var last_points=-1
var reward_time=0.0
var reward_amount=0
var timer=0.0
var code_choices=[]
var code_goal=0
var code_score=0
var code_miss=0
var work_elapsed=0.0
var ticket=""
var reply=""
func pilot() -> bool: return run is Yunfan

func hero_id() -> int: return 4 if s.gender else 0

func fill(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func slab(x,y,w,h,c,n=5):
	fill(x+n,y,w-2*n,h,c)
	fill(x,y+n,n,h-2*n,c)
	fill(x+w-n,y+n,n,h-2*n,c)
func box(x,y,w,h,c=PAPER,bright=false,depth=5):
	slab(x+1,y+depth,w,h,SHADOW,8)
	slab(x,y,w,h,INK,7)
	slab(x+3,y+3,w-6,h-6,GOLD if bright else (BLUE if c==NAVY else EDGE),5)
	slab(x+5,y+5,w-10,h-12,c,3)
	fill(x+9,y+5,w-18,2,Color("ffffff40") if c==NAVY else Color("ffffffa0"))
func txt(t,x,y,size=24,c=INK,align=0,maxw=0):
	t=str(t)
	var w=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if maxw>0 and w>maxw:
		size=maxi(14,int(size*maxw/w))
		w=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var base=(FONT.get_ascent(size)-FONT.get_descent(size))*0.5
	draw_string(FONT,Vector2(round(x-align*w*0.5),round(y+base)),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func paragraph(t,x,y,width,sz=24,c=INK):
	var line=""
	for ch in t:
		if ch=="\n" or FONT.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
			txt(line,x,y,sz,c)
			y+=sz+10
			line=""
		if ch!="\n": line+=ch
	txt(line,x,y,sz,c)
func icon(id,x,y,scale_px=3):
	var tex=px.icon(id)
	var span=tex.get_size()*scale_px
	draw_texture_rect(tex,Rect2((Vector2(x,y)-span/2).round(),span),false)
func meter(x,y,w,h,value,cap,col):
	slab(x,y,w,h,INK,3)
	fill(x+3,y+3,w-6,h-6,Color("51435c"))
	var span=round((w-6)*clampf(float(value)/cap,0,1))
	if span>0:
		fill(x+3,y+3,span,h-6,col)
		fill(x+3,y+3,span,3,Color("ffffff70"))
	for i in range(1,10):
		fill(x+round((w-6)*i/10.0)+2,y+3,2,h-6,Color("201d393e"))
func hit(id,x,y,w,h):
	var rect=Rect2(x,y,w,h)
	hits.append([id,rect])
	return rect.has_point(pointer) or (focus>=0 and hits.size()-1==focus)
func button(id,title,x,y,w,h=56,color=LIGHT,ico="",disabled=false):
	var active=not disabled and hit(id,x,y,w,h)
	var dy=-3 if active else 0
	var c=Color("dfd5bd") if disabled else (Color("ffdc78") if active else color)
	box(x,y+dy,w,h,c,active,4)
	var shift=0
	if ico!="":
		icon(ico,x+32,y+dy+h/2,2)
		shift=36
	txt(title,x+(w+shift)/2,y+dy+h/2-1,24,MUTE if disabled else INK,1,w-22-shift)
func row(id,title,sub,y,icolor="",color=LIGHT,disabled=false):
	var x=dialog_x+28
	var w=dialog_w-56
	var on=not disabled and hit(id,x,y,w,78)
	if on: y-=2
	box(x,y,w,78,Color("e7dbc6") if disabled else (Color("ffe6a1") if on else color),on,4)
	var start=x+22
	if icolor!="":
		icon(icolor,x+40,y+39,3)
		start+=54
	txt(title,start,y+25,24,MUTE if disabled else INK,0,x+w-56-start)
	txt(sub,start,y+53,21,RED if disabled else BLUE,0,x+w-56-start)
	txt(">",x+w-30,y+37,28,EDGE,1)
func dialog(title,ico,h=490,w=696,close=true):
	fill(0,0,1536,864,Color("10152f9c"))
	hits.clear()
	dialog_x=(1536-w)/2
	dialog_w=w
	var x=dialog_x
	var y=(864-h)/2
	top=y+98
	box(x,y,w,h,PAPER,false,9)
	slab(x+5,y+5,w-10,68,NAVY,4)
	fill(x+5,y+67,w-10,6,INK)
	fill(x+5,y+73,w-10,3,GOLD)
	icon(ico,x+42,y+38,3)
	txt(title,x+79,y+37,30,LIGHT,0,w-155)
	if close: button("close","×",x+w-65,y+13,50,46,GOLD)
func primary(id,label,y,ico=""):
	button(id,label,dialog_x+28,y,dialog_w-56,60,GOLD,ico)
func duo(left,a,right,b,y):
	button(left,a,dialog_x+28,y,(dialog_w-70)/2,58)
	button(right,b,775,y,(dialog_w-70)/2,58,GOLD)
func rule(y):
	fill(dialog_x+30,y,dialog_w-60,2,Color("deba91"))

func hud():
	var on=panel==""
	var hover=on and hit("profile",22,22,404,112)
	box(22,22,404,112,PAPER,hover)
	slab(34,34,86,86,INK,5)
	slab(37,37,80,80,Color("89d6e4"),4)
	fill(38,91,78,22,Color("58accc"))
	var hero=px.person(hero_id(),false,0,fmod(clock,5.0)>4.84,s.level)
	draw_texture_rect_region(hero,Rect2(38,38,78,78),Rect2(0,0,26,26))
	txt(s.player,134,51,24,INK,0,107)
	txt(run.title(),134,91,20,BLUE,0,116)
	for i in 2:
		var v=s.energy if i==0 else s.mood
		var y=56+i*40
		icon("bolt" if i==0 else "heart",269,y,2)
		meter(290,y-10,87,20,v,100,Color("43cf93") if i==0 else Color("fd7175"))
		txt(v,410,y,20,RED if v<(30+i*5 if pilot() else 21) else INK,2)
	box(544,22,448,64)
	icon("sun" if s.hour<18 else "moon",580,54,2)
	txt(run.date_label(),611,54,23,INK,0,154)
	txt(Career.DAYS[run.weekday()],801,54,24,GREEN if run.weekend() else BLUE,1)
	fill(848,36,3,36,Color("d3a677"))
	txt(run.shift_clock() if pilot() and s.pilot.shift else run.time_label(),921,54,30,INK,1)
	if on:
		for i in 4:
			var n=[0,1,2,4][i]
			button("speed"+str(n),["暂停","1×","2×","4×"][i],606+i*83,93,76,44,GOLD if n==s.speed else PAPER)
	hover=on and hit("bank",1154,22,275,112)
	box(1154,22,275,112,PAPER,hover)
	for i in 2:
		var y=54+i*46
		icon("coin" if not i else "book",1187,y,2)
		txt("现金" if not i else "欠款",1215,y,22,INK if not i else RED)
		txt("¥ "+money(s.money if not i else run.outstanding()),1407,y,25,INK if not i else RED,2,137)
	hover=on and hit("settings",1444,22,70,68)
	box(1444,22,70,68,GOLD if hover else PAPER)
	icon("gear",1479,55,3)
	if not on: return
	button("today","今日机会  O",22,150,201,53,GOLD,"flag")
	button("map","乘车  M",236,150,167,53,PAPER,"bus")
	var risk=run.pressure()
	var warn=hit("bank",1154,150,275,53)
	box(1154,150,275,53,[GREEN,Color("aa611d"),RED,Color("94214d")][risk.level],warn)
	txt(risk.label,1291,176,22,LIGHT,1,255)
	if pilot():
		var low=run.hunger()<20 or s.pilot.health<45 or s.energy<30 or s.mood<35
		var open=hit("food",22,218,381,54)
		box(22,218,381,54,RED if low else NAVY,open)
		icon("cup",50,245,2)
		var state="吃饭休息" if not low else ("饿了" if run.hunger()<20 else ("疲劳" if s.energy<30 else ("低落" if s.mood<35 else "看诊")))
		txt("饱腹 %d   健康 %d   %s L"%[run.hunger(),s.pilot.health,state],79,245,22,LIGHT,0,309)
		if s.pilot.courier:
			var stop=run.delivery_stop()
			var d=s.pilot.courier
			var near=Career.City.street(s) and Career.City.distance(s,stop)<=110
			var time=d.end-run.now_minute()
			var prompt="点此签收" if near else "导航"
			button("dropoff" if near else "waybill","配送 · "+Career.City.STOPS[stop][0]+"    %d 分钟   "%time+prompt,22,286,419,55,GOLD)
	if preview:
		slab(22,217,183,39,NAVY,3)
		txt("体验中 · 不存档",114,236,20,GOLD,1)
	if s.contract:
		var alert=hit("today",553,225,430,46)
		var start=13 if run.escrow() else 19
		var due_today=s.contract.due<=s.day
		var late=due_today and (s.hour>start or (s.hour==start and int(s.minute)>0))
		var due_text=("今天" if due_today else "明天")+"最晚 %d:00 开工"%start
		if late: due_text="已超时，今晚结算"
		box(553,225,430,46,RED if due_today else NAVY,alert)
		txt(("垫款 ¥ %s"%money(run.escrow()) if run.escrow() else "委托尾款 ¥ %d"%s.contract.balance)+"   ·   "+due_text,768,248,22,LIGHT,1,406)
	if run.offer_active():
		var active=hit("jobs",1132,677,377,55)
		box(1132,677,377,55,GOLD if active else NAVY,true)
		icon("case",1161,704,2)
		txt("猎头直邀  ·  第 %d 天截止"%s.headhunt.until,1346,704,22,INK if active else GOLD,1,301)
	if s.zone=="office":
		var label="部门动态"
		var ready=true
		if not run.request_block(): label="急单邀约"
		elif not run.office_block("late"): label="加班邀请"
		elif not run.office_block("news"): label=run.headline()[1]
		else: ready=false
		button("staff",label+"   F",555,150,426,56,GOLD if ready else PAPER,"case")
	if s.level or s.office.kind:
		var track=hit("project",22,673,379,54)
		box(22,673,379,54,GOLD if track else PAPER,track)
		icon("note",52,700,2)
		txt(run.project_brief(),79,700,22,RED if s.deadline==s.day else INK,0,278)
		txt("P",375,700,22,BLUE,1)
	var task_name="第一个月 · 找到工作" if not s.dismissed else "重新出发 · 再次求职"
	var hint="查看招聘，或用手机接单"
	if s.firm>=0:
		task_name=run.firm()[0]+" · "+run.title()
		if run.weekend(): hint="周末休息 · 进修或做兼职"
		elif s.handover: hint="交接完毕 · 下个工作日到岗"
		elif not s.clocked: hint="去工位打卡   ·   11:00 前" if s.hour<11 else ("迟到 · 仍可前往打卡" if run.fits(2,20) else "今日下班 · 休息或接单")
		elif not run.review_block(): hint="已达标，去会议桌申请晋升"
		elif run.contest(): hint="交付赛 %d / %d   奖金 400 元"%[s.done,run.target()+1]
		elif s.paid: hint="今日达标 · 应发 %d 元"%run.accrued()
		else: hint="今日交付  %d / %d    20:00 前"%[s.done,run.target()]
	if run.overdue():
		task_name="逾期 %d 元 · 第 %d 天截止"%[run.overdue(),s.deadline_cash]
		hint="已失去住所 · 补缴可恢复" if run.homeless() else "打开银行，补缴账单"
	if pilot():
		var guide=run.next_step()
		task_name="任务  J    "+guide.title
		hint=guide.button+"   ·   "+("已达标" if s.paid else ("交付 %d/%d"%[s.done,run.target()] if run.due() else "自由时间"))
	hover=hit("mission",22,740,392,101)
	box(22,740,392,101,NAVY,hover or pilot())
	icon("flag",64,790,3)
	txt(task_name,101,771,24,GOLD,0,277)
	txt(hint,101,809,22,LIGHT,0,286)
	txt(">",389,790,24,GOLD,1)
	for i in 5:
		var x=1042+i*96
		var id=["phone","bag","profile","map","sleep"][i]
		var active=hit(id,x,750,86,91)
		var y=746 if active else 750
		box(x,y,86,91,GOLD if active or i==0 else PAPER,active)
		icon(["phone","case","note","pin","moon"][i],x+43,y+31,3)
		txt(["手机","背包","人物","地图","睡觉"][i],x+43,y+67,20,INK,1)
		if i==2 and s.points>0: icon("star",x+78,y+7,2)
func money(n):
	var v=str(abs(n))
	var result=""
	for i in v.length():
		if i and (v.length()-i)%3==0: result+=","
		result+=v[i]
	return ("-" if n<0 else "")+result

func toast_draw():
	if reward_time>0 and panel=="":
		box(1125,218,304,55,NAVY,true)
		icon("star",1156,245,2)
		txt("成长奖励   能力点 +%d"%reward_amount,1191,245,22,GOLD)
	if toast_time>0 and panel=="":
		var w=clampf(FONT.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+64,300,680)
		var y=279 if s.zone=="office" else 153
		box(768-w/2,y,w,57,NAVY,true)
		txt(toast,768,y+27,24,LIGHT,1,w-30)
