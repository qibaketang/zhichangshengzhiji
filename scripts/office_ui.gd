extends "res://scripts/tech_ui.gd"

var office_demo=false
var conversation=""
var office_reply=""
const PORTRAITS=[Color("8bbfea"),Color("9ee2c4"),Color("ffae8f")]

func portrait(i:int,x:float,y:float,size:float):
	var colour=PORTRAITS[i]
	slab(x-3,y-3,size+6,size+6,INK,6)
	slab(x,y,size,size,colour,4)
	fill(x,y+size*0.65,size,size*0.24,colour.darkened(0.12))
	fill(x+size*0.05,y+size*0.15,size*0.25,5,LIGHT)
	fill(x+size*0.13,y+size*0.09,5,size*0.18,LIGHT)
	var face=px.person(Career.Team.FACES[i],false,0,fmod(clock+i,4.25)>4.08,s.firm)
	draw_texture_rect_region(face,Rect2(x+2,y+2,size-4,size-4),Rect2(0,0,26,26))

func trust_marks(i:int,x:float,y:float):
	for j in 4:
		slab(x+30*j,y,25,12,INK,2)
		fill(x+30*j+2,y+2,21,8,GOLD if j<run.trust(i) else Color("615f79"))

func staff_panel():
	dialog(run.firm()[0]+"   /   部门动态","case",745,1040)
	var x=dialog_x+30
	var y=top
	txt(run.title()+"   ·   "+s.player,x,y+13,26,INK,0,395)
	txt("%s    体力 %d    口碑 %d    现金 ¥ %s"%[run.time_label(),s.energy,s.rep,money(s.money)],x+978,y+13,23,BLUE,2)
	for i in 3:
		var l=x+i*332
		var hov=hit("talk_"+str(i),l,y+51,315,179)
		box(l,y+51,315,179,NAVY,hov)
		portrait(i,l+19,y+70,92)
		txt(run.coworker(i),l+132,y+82,27,LIGHT)
		txt(Career.Team.JOBS[i]+"   /   "+Career.Team.STAFF[s.firm][i][1],l+132,y+117,18,PORTRAITS[i],0,165)
		trust_marks(i,l+132,y+144)
		txt(["汇报进度   ·   争取推荐","请吃便当   ·   项目支援","业务切磋   ·   客户引荐"][i],l+158,y+196,21,GOLD if hov else LIGHT,1)
	var tip=run.promise_text()
	if not tip or (s.office.kind and tip.begins_with(s.office.name)): tip="点击同事交流，每天限一人。金色格代表信任，满 4 格。"
	txt(tip,768,y+260,22,BLUE,1,955)
	var why=run.request_block()
	var label="紧急委托   /   "+run.request_name()
	var sub="今天中午前决定是否接单，奖金最高 ¥ "+money(run.bid("invest" if s.level>=2 else "solo").cash)
	if s.deadline:
		label=run.project_name()+"    ·    "+run.project_brief()
		sub="完成可得 ¥ %s    逾期口碑 -%d"%[money(s.bonus),s.penalty]
	elif why:
		label="晨会急单"
		sub=why
	row("project" if s.deadline else "brief",label,sub,y+297,"note",GOLD,not s.deadline and why!="")
	why=run.office_block("news")
	row("talk_news",run.headline()[1] if not why else "午间风波",why if why else run.headline()[2],y+390,"flag",LIGHT,why!="")
	why=run.office_block("late")
	row("talk_late","临时加班    /    留下还是准点走",why if why else "客户临时改需求。两小时赚 %d 元，或留出自己的晚上。"%run.office_pay(360),y+483,"moon",LIGHT,why!="")
	var blocked=run.office_block("desk")
	var perk="安排下属" if run.manages() else ("专家决策" if run.expert() else "独立工位")
	button("talk_desk",blocked if blocked else perk,x,y+580,466,52,PAPER,"case",blocked!="")
	button("to_work","去工位打卡" if not s.clocked else "今日交付   %d / %d"%[s.done,run.target()],x+485,y+580,493,52,GOLD,"chart")

func brief_panel():
	var due=run.next_workday()
	dialog("晨会   /   "+run.request_name(),"note",730,952)
	var x=dialog_x+34
	var y=top
	portrait(0,x+6,y+6,122)
	txt(run.coworker(0)+"    ·    "+Career.Team.JOBS[0],x+160,y+18,24,BLUE)
	txt("“客户等不了。第 %d 天晚上八点前，谁能交？”"%due,x+160,y+65,28,INK,0,710)
	txt("常规交付或复盘 +1 点，答对攻坚 +2 点。每月限接一次。",x+160,y+110,22,GREEN,0,696)
	rule(y+158)
	for i in 3:
		var kind=["solo","pair","invest"][i]
		var terms=run.bid(kind)
		var title=["我独自负责","和"+run.coworker(1)+"平分","押上半月薪，做升级版"][i]
		var desc="目标 %d 点    逾期口碑 -%d    "%[terms.goal,terms.penalty]
		var why=run.request_block()
		if i==2:
			desc+="保证金 %s 元，失败不退"%money(terms.bond)
			if s.level<2: why="升到第 3 级后开放"
			elif s.money<terms.bond: why="保证金 %s 元，现金不足"%money(terms.bond)
		else: desc+=["绩效 +55，负责人信任 +1","绩效 +24，搭档接单时信任 +1"][i]
		row("bid_"+kind,title+"    /    净赚 ¥ "+money(terms.cash),why if why else desc,y+184+i*93,["star","heart","coin"][i],GOLD if i==0 else LIGHT,why!="")
	var bill=run.schedule()[0]
	var tip="手头 ¥ %s    今晚扣 ¥ %s    已有欠款 ¥ %s"%[money(s.money),money(bill.cost),money(run.overdue())]
	if office_demo and s.day==3: tip="手头 ¥ %s    明晚交租 ¥ %s    工资第 7 天才到账"%[money(s.money),money(run.plan()[3])]
	txt(tip,768,y+494,23,RED,1)
	duo("bid_skip","婉拒，今天不接","staff","先看看组里都有谁",y+545)

func talk_panel():
	var scene=run.office_scene(conversation)
	var i=scene[0]
	var desk=conversation=="desk"
	var title="工作安排" if desk else ("单独交流" if conversation in ["0","1","2"] else "部门消息")
	dialog(title+"   /   "+scene[1],"flag",628,888)
	var x=dialog_x+34
	var y=top
	box(x,y,820,172,NAVY)
	portrait(i,x+21,y+21,128)
	txt(run.coworker(i),x+178,y+34,27,GOLD)
	txt(Career.Team.JOBS[i]+"    /    信任 "+str(run.trust(i))+" 格",x+780,y+35,21,PORTRAITS[i],2)
	paragraph(scene[2],x+178,y+86,607,24,LIGHT)
	for j in 2:
		var a=scene[3][j]
		var why=run.office_cost(conversation,a[0])
		var effect=a[2]
		if a[0]=="stay" and not s.deadline: effect=effect.replace("，项目 +2 点","")
		row("decide"+str(j),a[1]+("    /    "+why if why else ""),effect,y+199+j*95,["star","heart"][j],LIGHT,why!="")
	txt("%s     体力 %d    口碑 %d    绩效 %d    现金 ¥ %s"%[run.time_label(),s.energy,s.rep,s.xp,money(s.money)],768,y+414,22,BLUE,1)
	primary("staff","返回部门动态",y+450)

func office_summary():
	dialog("急单验收通过" if run.note.begins_with("项目验收") else office_reply,"star",402,856,false)
	txt(run.note,768,top+32,25,GREEN,1,773)
	var line=run.promise_text()
	if s.deadline and not s.office.follow: line=run.project_brief()+"   /   ¥ "+money(s.bonus)
	elif not s.office.follow: line="现金 ¥ %s    体力 %d    心情 %d    绩效 %d    口碑 %d"%[money(s.money),s.energy,s.mood,s.xp,s.rep]
	txt(line,768,top+93,22,BLUE,1,781)
	rule(top+135)
	duo("staff","部门动态","to_work" if not s.paid else "close","继续交付" if not s.paid else "回办公室",top+174)
	txt("办公室按 F 查看部门动态，也可以直接点击同事。",768,top+264,20,MUTE,1)
