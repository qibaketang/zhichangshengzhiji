extends "res://scripts/life.gd"

# All office choices are quoted again on execution. Only stable ids enter the save.
func valid_office(state:Dictionary) -> bool:
	var o=state.get("office")
	var model=Accounts.office().office
	if not o is Dictionary or not o.has_all(model.keys()): return false
	for k in model:
		if typeof(o[k])!=typeof(model[k]): return false
	if o.bonds.size()!=3 or o.kind not in ["","solo","pair","invest"]: return false
	for group in o.bonds:
		if not group is Array or group.size()!=3: return false
		for value in group:
			if not value is int or value not in range(5): return false
	if o.follow and not Team.FOLLOW.has(o.follow): return false
	if (o.follow!="")!=(o.tomorrow>0): return false
	if o.kind and (state.firm<0 or state.get("deadline",0)<state.day or not o.name or state.get("project_goal",0)<=0): return false
	if state.firm<0 and (o.follow or o.assistant or o.referral): return false
	if o.bond<0 or (o.bond>0)!=(o.kind=="invest"): return false
	return true

func change_trust(i:int,n:int):
	s.office.bonds[s.firm][i]=clampi(trust(i)+n,0,4)

func next_workday() -> int:
	var day=s.day+1
	while (day-1)%7>=5: day+=1
	return day

func office_pay(amount:int) -> int: return amount

func office_morning():
	var o=s.office
	o.assistant=false
	o.recent=""
	if s.firm<0 or not o.follow or s.day<o.tomorrow: return
	match o.follow:
		"credit": s.rep=mini(100,s.rep+5)
		"assist": o.assistant=true
		"fee":
			cash(office_pay(480))
			s.day_log="顾问费到账后，手头现金 %d 元"%s.money
		"rival": s.xp+=24
		"blame": s.rep=maxi(0,s.rep-6)
	o.recent=follow_text()
	o.follow=""
	o.tomorrow=0
	log_item(o.recent)

func request_name() -> String:
	return Team.ORDERS[s.firm][(month()-1+s.seed)%4]

func follow_text() -> String:
	return Team.FOLLOW[s.office.follow].replace("480",str(office_pay(480)))

func promise_text() -> String:
	if s.office.follow: return "第 %d 天早上 · "%s.office.tomorrow+follow_text()
	if s.office.assistant: return coworker(1)+"已备好材料，首次成功交付额外 +1 份"
	return s.office.recent

func work_block() -> String:
	if s.firm<0 or busy() or s.courier or s.stall: return "先处理当前事务"
	if s.zone!="office": return "请先前往公司"
	if s.handover: return "交接中，下个工作日到岗"
	if weekend(): return "周末休息"
	if not s.clocked: return "请先到工位打卡"
	if s.hour>=20: return "今天已经下班"
	return ""

func request_block() -> String:
	if s.deadline: return "已有在手项目"
	if s.office.period==month(): return "本月急单已接，下月再来"
	if s.office.skip==s.day: return "今天已婉拒"
	if s.day<=s.cooldown: return "第 %d 天恢复接单"%(s.cooldown+1)
	if s.hour>=12: return "工作日中午前接单"
	return work_block()

func risk_reward(deposit:int) -> int: return deposit
func bid(kind:String) -> Dictionary:
	var high=kind=="invest"
	var pair=kind=="pair"
	var deposit=int(salary()*0.5) if high else 0
	var pay=office_pay(2000)+project_extra()
	if pair: pay=int(pay*0.5)
	if high: pay+=risk_reward(deposit)
	return {"goal":(12 if high else (4 if pair else 7)),
		"penalty":(30 if high else (8 if pair else 18)),"cash":pay,"bond":deposit}

func accept_request(kind:String) -> bool:
	if kind not in ["solo","pair","invest","skip"] or request_block(): return false
	var o=s.office
	if kind=="skip":
		o.skip=s.day
		note="已婉拒，今天的时间留给自己。"
	else:
		var terms=bid(kind)
		if kind=="invest" and (s.level<2 or s.money<terms.bond): return false
		o.kind=kind
		o.name=request_name()
		o.period=month()
		o.bond=terms.bond
		if o.bond:
			cash(-o.bond)
			log_item("项目保证金  -%d 元"%o.bond)
		s.deadline=next_workday()
		s.project_goal=terms.goal
		s.progress=0
		s.bonus=terms.cash
		s.penalty=terms.penalty
		s.support=false
		note=o.name+" · 第 %d 天 20:00 前完成 %d 点，奖金 %d 元"%[s.deadline,s.project_goal,s.bonus]
		if kind=="pair": change_trust(1,1)
	o.recent=note
	log_item(note)
	return true

# Each card presents two alternatives. Costs, conditions and outcomes feed both UI and simulation.
func scene_id() -> int:
	return posmod(weekday()+s.firm+month()-1,5)

func headline() -> Array:
	var peer=coworker(1)
	var rival=coworker(2)
	var slot=scene_id()
	if slot==0 and trust(2)>=3:
		return [2,"对手把话筒递给了你",rival+"破天荒把你的名字放在第一位。“上次你拉了我一把，轮到我了。”",[
			["stage","独立主讲，争取晋升","绩效 +35，"+rival+"信任 -1"],
			["share","邀请对方共同主讲",rival+"信任 +1，下个工作日一起见客户，绩效 +24"]]]
	if slot==1 and trust(1)>=3:
		return [1,"搭档找到了旧邮件",peer+"把原始邮件转给了你。只要发出这封邮件，追责名单就会少两个人。",[
			["rescue","出示邮件，还原事实","口碑 +8，负责人信任 +1，无需额外工时"],
			["partner","和搭档一起善后",peer+"信任 +1，下个工作日首次交付额外 +1 份"]]]
	if slot==2 and trust(0)>=3:
		return [0,"负责人给你开了留任价",coworker(0)+"听说客户想挖你，赶在下班前替你争取到一笔留任奖。",[
			["offer","考虑客户的邀请",("收到免试用的研发合同" if dev() else "立刻拿到 660 元签约意向金")+"，负责人信任 -1，口碑 -5"],
			["retain","收下留任奖","现金 +%d，消耗 1 点负责人信任"%office_pay(760)]]]
	match slot:
		0: return [2,"汇报里少了你的名字",rival+"把成果发进了客户群，署名栏里只有一个人。现在群里都在道贺。",[
			["proof","贴出修改记录，要求补署名","绩效 +18，"+rival+"信任 -1，下个工作日口碑 +5"],
			["share","私下提议一起主讲",rival+"信任 +1，下个工作日一起见客户，绩效 +24"]]]
		1: return [1,"谁来背锅",peer+"递来一份旧版本。客户的损失是真实的，可签字的那个人休假了。",[
			["trace","用一小时还原操作记录","1 小时，体力 -8，口碑 +6，负责人信任 +1"],
			["cover","替团队扛下这次失误",peer+"信任 +2，下个工作日口碑 -6"]]]
		2: return [0,"客户想挖你走","客户看中了你的方案，介绍了另一家公司的职位。对方只等你一句话。" if dev() else "客户想把你挖去当驻场顾问，愿意先付一笔意向金。",[
			["offer","接下私下邀约",("收到免试用的研发合同" if dev() else "立刻拿到 660 元签约意向金")+"，负责人信任 -1，口碑 -5"],
			["consult","留下，换一次顾问合作","负责人信任 +1，下个工作日收到 %d 元顾问费"%office_pay(480)]]]
		3: return [1,"贵人相助",peer+"接通了老客户的电话。电话里还有几分钟，你想聊些什么？",[
			["mentor","请前辈指点","专业 +3，绩效 +12"],
			["partner","把搭档介绍给老客户",peer+"信任 +1，下个工作日首次交付额外 +1 份"]]]
		_: return [2,"压轴发言",rival+"抢到了这场汇报的压轴席位。台上只剩五分钟，你打算怎么用？",[
			["compete","上台挑战对方的方案","体力 -14，绩效 +32，"+rival+"信任 -1"],
			["unite","联名展示团队成果","口碑 +6，心情 +10，"+rival+"信任 +1"]]]

func evening() -> Array:
	return [0,"临时加班","客户又发来一页修改意见。留下能拿一笔现钱，可今晚的夜市就快来不及了。",[
		["stay","留下加班，帮客户收尾","2 小时，体力 -22，心情 -10，现金 +%d"%office_pay(360)+("，项目 +2 点" if s.deadline else "")],
		["leave","按时下班，留点时间给自己","心情 +8，自行安排今晚的时间"]]]

func office_scene(id:String) -> Array:
	if id=="news": return headline()
	if id=="late": return evening()
	if id=="desk":
		var perks=[["focus","关闭消息，安静喘口气","独立工位 · 不耗游戏时间，恢复 12 体力"]]
		if manages():
			perks.append(["delegate","抽调下属，优先保项目","项目 +3 点，消耗今日团队协助机会" if team_size() else "项目 +3 点，今日不能再使用工位恢复"])
		elif expert():
			perks.append(["audit","亲自审定技术方案","项目 +2 点，绩效 +12"])
		else: perks.append(["plan","独自梳理项目计划","项目 +1 点，绩效 +6"])
		return [0,"团队调度" if manages() else ("技术评审" if expert() else "独立工位"),"每个工作日任选一次。项目进度与每日交付分别计算。",perks]
	var i=int(id)
	var task=[
		[["report","主动汇报进度","1 小时，绩效 +12，信任 +1"],
		["refer","争取破格推荐","信任达到 3 可用，消耗 2 信任，本次晋升所需绩效 -20"]],
		[["lunch","约搭档一起用餐","1 小时，现金 -60，体力 +15，信任 +1"],
		["help","请搭档帮忙收尾","信任达到 2 可用，消耗 1 信任，项目 +2 点"]],
		[["spar","切磋业务","1 小时，体力 -10，专业 +2，信任 +1"],
		["leads","一起见老客户","信任达到 3 可用，消耗 2 信任，现金 +%d，绩效 +15"%office_pay(420)]]]
	var greeting=Team.STAFF[s.firm][i]
	return [i,coworker(i)+"  /  "+greeting[1],greeting[3 if trust(i)>=3 else 2]+"  每天只能找一位同事单独交流。",task[i]]

func manages() -> bool: return team_size()>0 or (not dev() and s.level>=2)

func office_block(id:String) -> String:
	var why=work_block()
	if why: return why
	match id:
		"news":
			if s.office.headline==s.day: return "今天已处理"
			if s.hour<12 or not s.attended: return "完成一次工作，12:00 后查看"
		"late":
			if s.office.overtime==s.day: return "今晚已答复"
			if not s.attended or s.hour<17: return "出勤后 17:00 开放，最晚 18:00 开始"
			if not fits(2,20): return "本次加班已截止"
		"desk":
			if not s.level: return "首次升职后开放独立工位"
			if s.office.desk==s.day: return "今日已安排"
		"0","1","2":
			if s.office.chat==s.day: return "今天已单独聊过"
		_: return "暂无此选项"
	return ""

func office_cost(id:String,action_id:String) -> String:
	var why=office_block(id)
	if why: return why
	if action_id in ["trace","report","lunch","spar"] and not fits(1,20): return "20:00 前时间不足"
	if action_id in ["plan","help","delegate","audit"] and not s.deadline: return "手头还没有项目"
	match action_id:
		"refer":
			if s.level>=final_level(): return "已是最高职级"
			if s.office.referral: return "已有本次推荐"
			if trust(0)<3: return "需要 3 点信任"
		"lunch":
			if s.money<60: return "需要 60 元"
		"help":
			if trust(1)<2: return "需要 2 点信任"
		"leads":
			if trust(2)<3: return "需要 3 点信任"
		"stay":
			if not fits(2,20): return "加班最晚 18:00 开始"
		"delegate":
			if s.team_help: return "今天的团队已协助交付"
	var cost={"trace":8,"spar":10,"stay":22,"compete":14}.get(action_id,0)
	return "至少需要 %d 体力"%cost if cost>s.energy else ""

func decide(id:String,index:int) -> bool:
	if index not in [0,1] or office_block(id): return false
	var scene=office_scene(id)
	var option=scene[3][index]
	var key=option[0]
	if office_cost(id,key): return false
	var o=s.office
	match id:
		"news": o.headline=s.day
		"late": o.overtime=s.day
		"desk": o.desk=s.day
		_: o.chat=s.day
	var points=0
	var follow=""
	var before=s.money
	match key:
		"stage":
			s.xp+=35
			change_trust(2,-1)
		"rescue":
			s.rep=mini(100,s.rep+8)
			change_trust(0,1)
		"retain":
			cash(office_pay(760))
			change_trust(0,-1)
		"proof":
			s.xp+=18
			change_trust(2,-1)
			follow="credit"
		"share":
			change_trust(2,1)
			follow="rival"
		"trace":
			s.hour+=1
			s.energy-=8
			s.rep=mini(100,s.rep+6)
			change_trust(0,1)
		"cover":
			change_trust(1,2)
			follow="blame"
		"offer":
			if dev():
				var other=(s.firm+1+month()%2)%3
				s.headhunt={"company":COMPANY_IDS[other],"until":s.day+4,"client":true}
			else: cash(660)
			change_trust(0,-1)
			s.rep=maxi(0,s.rep-5)
		"consult":
			change_trust(0,1)
			follow="fee"
		"mentor":
			s.skill+=3
			s.xp+=12
		"partner":
			change_trust(1,1)
			follow="assist"
		"compete":
			s.energy-=14
			s.xp+=32
			change_trust(2,-1)
		"unite":
			change_trust(2,1)
			s.rep=mini(100,s.rep+6)
			s.mood=mini(100,s.mood+10)
		"stay":
			s.hour+=2
			s.energy-=22
			s.mood=maxi(0,s.mood-10)
			cash(office_pay(360))
			points=2
		"leave": s.mood=mini(100,s.mood+8)
		"focus": s.energy=mini(s.energy+12,100)
		"delegate":
			s.team_help=true
			points=3
		"audit":
			s.xp+=12
			points=2
		"plan":
			s.xp+=6
			points=1
		"report":
			s.hour+=1
			s.xp+=12
			change_trust(0,1)
		"refer":
			change_trust(0,-2)
			o.referral=true
		"lunch":
			cash(-60)
			s.hour+=1
			s.energy=mini(100,s.energy+15)
			change_trust(1,1)
		"help":
			change_trust(1,-1)
			points=2
		"spar":
			s.hour+=1
			s.energy-=10
			s.skill+=2
			change_trust(2,1)
		"leads":
			change_trust(2,-2)
			cash(office_pay(420))
			s.xp+=15
	if follow:
		o.tomorrow=next_workday()
		o.follow=follow
	log_item(option[1]+("  %+d 元"%(s.money-before) if s.money!=before else ""))
	note=option[2]
	if key=="offer" and dev(): note=FIRMS[COMPANY_IDS.find(s.headhunt.company)][0]+"愿意免试用签约，查看招聘。负责人信任 -1，口碑 -5"
	if points and not s.deadline: note=note.replace("，项目 +2 点","")
	o.recent=option[1]+" · "+note
	notice=""
	if points and s.deadline:
		progress_project(points)
		if notice: note=notice
	return true

# A contract occupies three working days and may span a weekend.
func project_name() -> String:
	if s.office.kind: return s.office.name
	return Tasks.PROJECTS[JOB_IDS.find(s.job)][(s.project_no+s.firm)%4]
func project_due() -> int:
	var d=s.day
	var n=0
	while n<3:
		if (d-1)%7<5:n+=1
		if n<3:d+=1
	return d
func project_reason() -> String:
	if s.office.kind: return "急单由本组负责，按 F 安排协作"
	if s.firm<0 or s.level<1: return "首次晋升后可接项目"
	if weekend() or s.hour>=20:return "请在工作日 20:00 前办理"
	if s.deadline:
		if s.support:return "今天已请过外援"
		if s.money<160:return "现金不足 160 元"
	elif s.day<=s.cooldown:return "第 %d 天开放新委托"%(s.cooldown+1)
	return ""
func project_extra() -> int: return s.level*90+expert()*125 if dev() else 0
func take_project(risk:bool):
	if project_reason() or s.deadline:return
	s.deadline=project_due()
	s.project_goal=13 if risk else 9
	s.progress=0
	s.bonus=(750 if risk else 320)+project_extra()
	s.penalty=24 if risk else 12
	s.support=false
	log_item("承接"+project_name()+" · 第 %d 天到期"%s.deadline)
	note="已接下"+project_name()+"，截止第 %d 天"%s.deadline
func hire_support():
	if not s.deadline or project_reason():return
	s.support=true
	cash(-160)
	log_item("请外援协作  -160 元")
	note="外援到位，项目进度 +2"
	progress_project(2)
	if s.deadline==0: note=notice
func progress_project(points:int):
	if s.deadline==0:return
	s.progress+=points
	if s.progress<s.project_goal:return
	var xp=60 if s.project_goal==13 else 28
	var o=s.office
	if o.kind:
		xp={"solo":55,"pair":24,"invest":90}[o.kind]
		change_trust(0,1)
		if o.kind=="pair": change_trust(1,1)
		if o.bond:
			cash(o.bond)
			log_item("返还项目保证金  +%d 元"%o.bond)
			o.bond=0
	s.xp+=xp
	cash(s.bonus)
	s.rep=mini(100,s.rep+6)
	notice="项目验收！奖金 +%d 元   绩效 +%d   口碑 +6"%[s.bonus,xp]
	log_item(project_name()+"验收  +%d 元"%s.bonus)
	if o.kind:
		if o.kind=="invest": notice+="   保证金已退"
		o.recent=project_name()+"验收 · 净赚 %d 元，绩效 +%d"%[s.bonus,xp]
		log_item("负责人信任提升 · "+coworker(0))
	s.completed+=1
	close_project()
func close_project():
	var o=s.office
	if o.kind:
		if s.progress<s.project_goal:
			change_trust(0,-1)
			o.recent=project_name()+"未交付，负责人信任下降"+("，损失保证金 %d 元"%o.bond if o.bond else "")
			log_item(o.recent)
		o.merge({"kind":"","bond":0,"name":""},true)
	s.cooldown=maxi(s.day,s.deadline)
	s.deadline=0
	s.project_no+=1
func project_brief() -> String:
	if s.office.kind: return "急单 %d/%d  ·  第 %d 天截止"%[s.progress,s.project_goal,s.deadline]
	if s.deadline: return "项目 %d/%d  ·  第 %d 天截止"%[s.progress,s.project_goal,s.deadline]
	return "项目委托  ·  已完成 %d 项"%s.completed
