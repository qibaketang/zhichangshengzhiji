extends "res://scripts/life_ui.gd"

const Tracks=Career.Professions
const Circuit=preload("res://scripts/link_board.gd")
var board=Circuit.new()
var board_limit=24
var previous_pay=0
var switched=false

func promotion_panel():
	dialog("晋升路线   /   技术研发","chart",748,1072)
	var x=dialog_x+42
	var c=768
	var y=top-5
	txt("职级",x,y+18,22,BLUE)
	txt("专业路线",c-191,y+18,25,GREEN,1)
	txt("管理路线",c+112,y+18,25,BLUE,1)
	txt("月薪" if run.dev() else "云帆月薪",x+949,y+18,22,BLUE,2)
	for i in 8:
		var cy=y+71+i*49
		var here=run.dev() and i==s.level
		if i==4: fill(x,cy-25,985,3,EDGE)
		if here: slab(x-12,cy-21,1007,43,NAVY)
		elif i%2==0: slab(x-12,cy-21,1007,43,Color("f4ddb3"))
		txt("Lv.%d"%(i+1),x+16,cy,22,GOLD if here else INK)
		if i<4:
			txt(Tracks.COMMON[i],c-38,cy,24,GOLD if here else INK,1)
		else:
			for j in 2:
				var route=["expert","lead"][j]
				var selected_here=s.track==route
				var name=Tracks.PATHS[route][i-4]
				var key=["legend","partner"][j]
				txt(name,c-191+j*303,cy,24,(GOLD if selected_here else LIGHT) if here else (GREEN if selected_here else INK),1)
				if i==7 and key in s.badges: icon("star",c-290+j*303,cy,2)
			if not here: fill(c-37,cy-11,2,22,EDGE)
		var base=Career.FIRMS[s.firm][2]+s.premium if run.dev() else Career.FIRMS[0][2]
		txt("¥ "+money(base+Tracks.INCREASE[i]),x+949,cy,23,GOLD if here else INK,2)
	rule(y+446)
	txt("专业路线  ·  攻坚多交付 1 份，接单和项目奖金更高。",x,y+482,22,GREEN)
	txt("管理路线  ·  自动配置 2 至 12 名下属，每天分担交付。",x,y+522,22,BLUE)
	button("profile","人物",x,y+569,206,57)
	button("skills","技能研修",x+224,y+569,222,57)
	if s.track:
		button("switch_info","申请转线",x+470,y+569,224,57)
	button("mission","去会议桌" if s.zone=="office" else ("前往公司" if s.firm>=0 else "查看招聘"),x+716,y+569,265,57,GOLD,"flag")

func skill_panel():
	dialog("技能研修   /   进度跨公司保留","book",682,932)
	var x=dialog_x+38
	txt("编程靠开发，架构靠攻坚或进修，协作靠复盘。",x,top+10,24)
	txt("现金 ¥ "+money(s.money),x+848,top+10,24,GREEN,2)
	for i in 3:
		var code=Tracks.SKILLS[i]
		var rank=run.skill_rank(code)
		var v=s.skills[code]
		var cap=Tracks.THRESHOLDS[mini(5,rank+1)]
		var y=top+52+i*128
		box(x,y,856,114,LIGHT,false,3)
		icon(["case","chart","flag"][i],x+40,y+36,2)
		txt(Tracks.LABELS[i]+"  Lv.%d"%rank,x+74,y+36,25)
		meter(x+234,y+27,220,19,v,cap,[CYAN,GOLD,Color("76d99c")][i])
		txt("%d / %d"%[v,cap] if rank<5 else "大师",x+574,y+35,21,GREEN,2)
		txt(["开发绩效、远程单报酬和联调辅助提高","提高联调时限，解锁专业路线","提高复盘口碑，解锁管理路线"][i],x+74,y+79,21,BLUE)
		var block=rank>=5 or s.trained or not run.fits(2) or s.energy<12 or s.money<60
		button("train"+str(i),Tracks.COURSES[i] if rank<5 else "已精通",x+607,y+26,222,61,GOLD,"",block)
	var reason="今日已研修" if s.trained else ("剩余时间不足" if not run.fits(2) else ("体力不足" if s.energy<12 else ("现金不足" if s.money<60 else "每天一次")))
	txt(reason+"   ·   2 小时   ¥ 60   体力 -12   熟练度 +10   专业 +2",768,top+456,22,BLUE,1)
	duo("profile","返回人物","roadmap","查看技术路线",top+498)

func profile_panel():
	dialog(s.player+"   /   "+run.title(),"case",699,942)
	var x=dialog_x+41
	var r=dialog_x+898
	txt(run.firm()[0]+"   ·   月薪 ¥ "+money(run.salary()) if s.firm>=0 else "求职中   ·   保留职业技能",x,top+19,26)
	txt("人物 Lv.%d    可用 %d 点"%[s.rank,s.points],r,top+19,23,BLUE,2)
	rule(top+55)
	var cap=s.firm>=0 and s.level==run.final_level()
	var next=run.next_role()
	txt(("下一职级    " if s.firm>=0 and not cap else "")+next,x,top+96,28,GREEN)
	if s.firm>=0:
		txt("职级 %d / %d"%[s.level+1,run.final_level()+1],r,top+96,24,BLUE,2)
	var g=run.targets()
	for i in 3:
		var v=[s.xp,s.skill,s.rep][i]
		var y=top+157+i*51
		txt(["绩效","专业","口碑"][i],x,y)
		meter(x+99,y-11,577,23,v,g[i],[GOLD,CYAN,Color("69dd92")][i])
		txt(str(v) if cap else "%d / %d"%[v,g[i]],r,y,24,GREEN if v>=g[i] else INK,2)
	var info="满足条件后，在工作日去会议桌提交晋升申请。"
	if s.firm<0: info="招聘里可以选择技术研发、品牌设计或投资分析。"
	elif s.trial: info="试用期 · 交付达标一次即可转正。"
	elif cap: info="已达最高职级，可以继续经营。"
	elif run.dev() and s.level>=3:
		var skill="架构或协作" if not s.track else ("架构" if s.track=="expert" else "协作")
		info="晋升还需要"+skill+" Lv.%d，当前架构 Lv.%d、协作 Lv.%d。"%[g[3],run.skill_rank("architecture"),run.skill_rank("team")]
	if pilot() and s.firm==0 and not cap: info+="    达标天数 %d / %d"%[s.wages,(s.level+1)*3]
	txt(info,x,top+321,23,BLUE,0,850)
	var reductions=[]
	if s.rival_win: reductions.append("交付赛胜出 · 绩效门槛 -25%")
	if s.office.referral: reductions.append("负责人推荐 · 绩效门槛 -20")
	if reductions: txt("    /    ".join(reductions),768,top+463,20,GREEN,1)
	box(x,top+359,858,74,NAVY)
	var caption="工作、复盘和进修都会带来成长。"
	if run.team_size(): caption="团队 %d 人   ·   今天还可自动协助 %d 份交付。"%[run.team_size(),run.aid()]
	elif run.expert(): caption="攻坚交付 +1 份   ·   专家接单额外 +%d 元。"%(180*run.expert())
	elif run.dev(): caption="编程 Lv.%d     架构 Lv.%d     协作 Lv.%d"%[run.skill_rank("coding"),run.skill_rank("architecture"),run.skill_rank("team")]
	txt(caption,768,top+400,24,LIGHT,1)
	for i in 4:
		button(["ability","skills","roadmap","mission"][i],["人物加点","技能研修","技术路线","去会议桌" if s.zone=="office" else ("前往公司" if s.firm>=0 else "查看招聘")][i],x+i*217,top+492,204,63,GOLD if i==3 else LIGHT)

func branch_panel():
	dialog("第五级   /   选择发展方向","star",580,952)
	txt("晋升后月薪 ¥ "+money(run.salary()+run.raise_amount())+"   ·   可在满足条件后转线",768,top+17,25,GREEN,1)
	for i in 2:
		var route=["expert","lead"][i]
		var x=dialog_x+36+i*448
		var ready=run.ready_for(route)
		box(x,top+70,432,349,LIGHT,ready)
		icon(["chart","case"][i],x+53,top+116,3)
		txt(["技术专家","技术主管"][i],x+94,top+117,30)
		txt(["专业路线   /   行业传奇","管理路线   /   合伙人"][i],x+32,top+177,23,BLUE)
		txt(["攻坚多交 1 份，接单多赚 180 元","配置 2 人团队，每天帮交 1 份"][i],x+32,top+231,22,INK)
		txt(["需要架构 Lv.1","需要协作 Lv.1"][i],x+32,top+281,23,GREEN if ready else RED)
		button(route if ready else "skills","确认晋升" if ready else "去研修",x+25,top+324,381,66,GOLD if ready else PAPER)

func hiring_panel():
	if pilot():
		dialog("云帆科技   /   岗位记录","case",406,784)
		txt("生存试点仅在云帆科技开放，其他两家公司保留标准规则。",768,top+23,23,INK,1)
		txt("当前职位 · "+run.title() if s.firm==0 else "可以重新投递研发岗位，保留原有技能。",768,top+94,25,GREEN,1)
		duo("pilot_exit","保存并回标题","job0" if s.firm<0 else "resign_info","重新投递" if s.firm<0 else "申请离职",top+171)
		return
	dialog("晴湾招聘   /   "+("研发职位" if dev_jobs else "设计与金融"),"case",697,879)
	var x=dialog_x+30
	button("dev_jobs","技术研发",x,top,397,59,GOLD if dev_jobs else LIGHT,"chart")
	button("other_jobs","其他职位",x+420,top,397,59,LIGHT if dev_jobs else GOLD,"case")
	for i in 3:
		if not dev_jobs and i==0: continue
		var idx=i if dev_jobs else i-1
		var job="dev" if dev_jobs else Career.JOB_IDS[i]
		var f=Career.FIRMS[i]
		var full=Tracks.role(run.candidate_level(job),run.candidate_track(job),job)
		var pay=run.package_pay(i,job)
		var active=run.is_invitation(i,job)
		var current=s.firm==i and job==s.job
		if current: pay=run.salary()
		var tag="    在职" if current else ("    猎头直邀" if active else "")
		var desc="月薪 %d 元   每日 %d 份   "%[pay,f[3]]+Career.Companies.PROFILES[i][2]
		row("job"+str(i),f[0]+"   ·   "+Tracks.JOBS[job][0]+"   /   "+full+tag,desc,top+88+idx*94,["chart","star","coin"][i],GOLD if active else LIGHT,current)
	var tip="工作日每月 5 天。16:00 前面试，首次达标转正。"
	if run.offer_active(): tip=Career.FIRMS[Career.COMPANY_IDS.find(s.headhunt.company)][0]+"猎头直邀 · 免试用，保留职级，第 %d 天 16:00 前有效"%s.headhunt.until
	elif s.firm>=0: tip="签约前保留当前职位。转职后已赚工资、技能和研发履历保留。"
	txt(tip,768,top+408,22,GREEN if run.offer_active() else BLUE,1,804)
	rule(top+451)
	button("sidejob","兼职大厅",x,top+488,252,61)
	button("roadmap","技术路线",x+268,top+488,258,61)
	button("resign_info" if s.firm>=0 else "close","申请离职" if s.firm>=0 else "返回街区",x+544,top+488,271,61)

func job_offer():
	var f=Career.FIRMS[selected]
	var invite=run.is_invitation(selected,chosen_job)
	var about=Career.Companies.PROFILES[selected]
	var opt=not pilot() and not preview and selected==0 and s.firm<0
	dialog(f[0]+("   /   猎头直邀" if invite else "   /   招聘面谈"),["chart","star","coin"][selected],650 if opt else 568,818)
	var x=dialog_x+38
	var pay=run.package_pay(selected,chosen_job)
	txt(Tracks.JOBS[chosen_job][0]+" · "+Tracks.role(run.candidate_level(chosen_job),run.candidate_track(chosen_job),chosen_job),x,top+19,27)
	txt("¥ "+money(pay)+" / 月",dialog_x+775,top+19,27,GREEN,2)
	rule(top+56)
	txt(about[0]+"公司   ·   "+about[1]+"   ·   "+about[2],x,top+103,23,BLUE)
	txt("周一至周五   08:00 - 20:00     每日交付 %d 份"%(3 if pilot() else f[3]),x,top+164)
	txt("当天首个任务计 1/5 月薪，达标另计奖金，漏交扣 25 口碑。",x,top+219,22)
	var info="首次达标即可转正。口碑归零会被辞退。"
	if invite: info="免面试及试用，邀请有效至第 %d 天 16:00。"%s.headhunt.until
	elif s.firm>=0: info="当前月薪 ¥ %s    变动 %+d 元   ·   签约后需重新转正"%[money(run.salary()),pay-run.salary()]
	txt(info,x,top+291,23,GREEN if pay>=run.salary() else RED)
	if opt: button("pilot","进入云帆生存试点    /    独立存档",dialog_x+30,top+451,758,64,GOLD,"bolt")
	var why=run.sign_block(selected,chosen_job)
	if why: primary("jobs",why+"   /   返回招聘",top+366)
	else: duo("jobs","比较其他职位","contract" if invite else "interview","查看合同" if invite else "投递并面试",top+366)

func career_dialog():
	match panel:
		"skills": skill_panel()
		"roadmap": promotion_panel()
		"branch": branch_panel()
		"contract":
			var salary=run.package_pay(selected,chosen_job)
			dialog("录用通知   /   "+Career.FIRMS[selected][0],"case",522,801,false)
			var x=dialog_x+38
			txt("原月薪 ¥ "+money(run.salary())+"     新月薪 ¥ "+money(salary),x,top+23,29,GREEN if salary>=run.salary() else RED)
			txt("转入"+Tracks.JOBS[chosen_job][0]+" · "+Tracks.role(run.candidate_level(chosen_job),run.candidate_track(chosen_job),chosen_job),x,top+90,26)
			txt("已赚工资 %d 元、技能、资产和研发履历均保留。"%run.accrued(),x,top+159,23)
			var tip="今日已出勤，下个工作日开始。" if s.attended else "签约后可直接前往新工位。"
			if s.office.follow or s.office.referral: tip="换岗后原部门的待兑现承诺和推荐失效，同事信任保留。"
			txt(tip,x,top+208,23,BLUE)
			txt("免试用，直接转正。" if run.is_invitation(selected,chosen_job) else "首日达标转正。设计与金融从实习生起步。",x,top+257,23,BLUE)
			duo("jobs","保留原职","sign","确认签约",top+319)
		"resign_info":
			dialog("确认离职","case",401,758,false)
			txt("已赚工资、资产和技能都会保留。",768,top+27,25,INK,1)
			txt("换岗后原部门的待兑现承诺和推荐失效，同事信任保留。" if s.office.follow or s.office.referral else "研发履历可在下次入职研发岗时恢复，猎头加薪失效。",768,top+87,22,BLUE,1)
			if s.deadline or s.shifted: primary("jobs","有在手项目，须先结束" if s.deadline else "今日已转职，明天再来",top+197)
			else: duo("jobs","保留职位","resign","确认离职",top+197)
		"switch_info":
			dialog("转线评审","flag",414,742,false)
			var why=run.switch_block()
			txt(run.title()+"    >    "+Tracks.role(s.level,run.other_track()),768,top+28,29,GREEN,1)
			txt("保留职级、绩效与月薪，调整岗位加成。每月一次。",768,top+98,22,BLUE,1)
			txt(why if why else "评审用时 2 小时，不重复发放晋升奖金。",768,top+162,23,RED if why else INK,1)
			duo("roadmap","返回路线","skills" if why else "switch_now","查看技能" if why else "确认转线",top+222)
		"link_intro":
			dialog("研发攻坚   /   链路联调","chart",451,780)
			txt("旋转方块，把左侧输入接到右侧出口。",768,top+20,27,INK,1)
			txt("金色线路已连通。每次点击顺时针旋转 90 度。",768,top+86,23,BLUE,1)
			txt("限时 %d 秒   ·   可自动修复 %d 格   ·   成功额外绩效 +25"%[board_limit,1+int(run.skill_rank("coding")/2.0)],768,top+150,23,GREEN,1)
			txt("开始后消耗 %d 小时及今日攻坚机会。"%run.action("quiz")[1],768,top+204,21,RED,1)
			primary("link_start","开始联调",top+260,"bolt")
		"circuit": circuit_panel()

func circuit_panel():
	dialog("研发中心   /   链路联调","bolt",700,946,false)
	meter(346,top+13,694,24,timer,board_limit,CYAN if timer>=6 else Color("ff7269"))
	txt("%.1f 秒"%timer,1184,top+23,25,RED if timer<6 else BLUE,2)
	box(339,top+67,858,395,NAVY)
	var left=461
	var cy=top+142
	var active=Color("ffc94e")
	var idle=Color("94bce3")
	for i in 15:
		var x=left+(i%5)*124
		var y=cy+int(i/5.0)*124
		var v=board.tiles[i]
		var on=v and hit("tile"+str(i),x,y-58,116,116)
		slab(x,y-58,116,116,GOLD if on else Color("182640"),7)
		slab(x+4,y-54,108,108,Color("365b76") if v else Color("1e2e4a"),6)
		if not v:
			fill(x+48,y-9,20,18,Color("2d405d"))
			continue
		var col=active if i in board.lit else idle
		if v&1: fill(x+48,y-62,20,65,col)
		if v&2: fill(x+58,y-10,62,20,col)
		if v&4: fill(x+48,y,20,62,col)
		if v&8: fill(x-4,y-10,62,20,col)
		slab(x+41,y-17,34,34,col,5)
		fill(x+51,y-7,14,14,LIGHT if i in board.lit else NAVY)
	fill(left-54,cy+114,50,20,active)
	fill(left+616,cy+114,42,20,idle)
	icon("bolt",396,cy+124,3)
	icon("flag",1135,cy+124,3)
	txt("输入",397,cy+177,20,GOLD,1)
	txt("输出",1132,cy+177,20,LIGHT,1)
	txt("点击线路旋转，点亮从左到右的整条链路。",351,top+524,22)
	button("assist","自动修复  ×%d"%board.hints,899,top+492,284,66,GOLD,"star",not board.hints)
