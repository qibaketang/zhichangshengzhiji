extends "res://scripts/world.gd"

var dev_jobs=true
var chosen_job="dev"
func interview() -> Array: return Career.Tasks.INTERVIEWS[Career.JOB_IDS.find(chosen_job)]

func ability_rows(state,x,y,edit:bool):
	for i in 5:
		var cy=y+i*69
		txt(Career.ABILITIES[i],x,cy,24)
		txt(Career.PERKS[i],x+71,cy,21,BLUE,0,193)
		if edit: button("minus"+str(i),"−",x+277,cy-23,48,46,LIGHT,"",state.abilities[i]<1)
		txt(state.abilities[i],x+359,cy,26,INK,1)
		button("plus"+str(i),"+",x+395,cy-23,48,46,GOLD,"",not state.points or state.abilities[i]>=6)


func services():
	match panel:
		"phone": phone_panel()
		"goals":
			dialog("逆袭目标   /   自由达成","flag",750,816)
			var tasks=[
				["side","赚到第一笔外快","在手机接单或到咖啡馆顶班"],
				["trial","试用转正","入职后完成一天的交付指标"],
				["promotion1","第一次加薪","达到晋升条件，在会议桌申请晋升"],
				["first_pay","稳稳领薪","发薪当天结清全部到期账单"],
				["free","无债一身轻","还清创业本金，提前还款可节省利息"],
				["partner","职场王者","从实习生晋升到合伙人"],
				["legend","行业传奇","技术研发专业路线达到第 8 级"]]
			for i in tasks.size():
				var item=tasks[i]
				var y=top+30+i*64
				var done=item[0] in s.badges
				icon("star" if done else "flag",dialog_x+51,y,2)
				txt(item[1],dialog_x+85,y,24,GREEN if done else INK,0,173)
				txt(item[2],dialog_x+275,y,21,BLUE,0,373)
				txt("已完成" if done else "+1 点",dialog_x+776,y,21,GREEN if done else MUTE,2)
				rule(y+31)
			txt("每个目标首次达成自动获得 1 点能力，可在人物页分配。",768,top+486,22,BLUE,1)
			duo("phone","返回手机","ability","人物加点",top+540)
		"month": month_panel()
		"bank": bank_panel()
		"ability":
			dialog("人物等级   /   Lv.%d"%s.rank,"star",630,592)
			txt("成长 %d / %d"%[s.growth,s.rank*40],dialog_x+65,top+15,24)
			txt("可用 %d 点"%s.points,dialog_x+516,top+15,24,GREEN,2)
			ability_rows(s,dialog_x+65,top+85,false)
			txt("每升一级获得 2 点，每项上限 6 点。",768,top+418,21,BLUE,1)
			primary("profile","返回人物",top+444)
		"map":
			dialog("晴湾出行   /   城区快线","pin",564,719)
			var places=["公司","咖啡馆","公寓","中央广场"]
			for i in 4:
				var block=(i==0 and s.firm<0) or (i==2 and run.homeless())
				row("travel"+str(i),places[i],"尚未入职" if i==0 and block else ("需先补缴房租" if block else ("15 分钟   车费 10 元" if s.money>=10 else "现金不足，仍可步行")),top+i*90,["case","cup","home","flag"][i],LIGHT,block or s.money<10 or s.hour*60+int(s.minute)+15>1320)
			txt("免费步行可直接点击街区建筑。",768,top+402,22,BLUE,1)
		"bag":
			dialog("我的背包   /   生活用品","case",518,742)
			for i in 3:
				var item=Career.UPGRADES[i]
				var owned=item[0] in s.upgrades
				row("sell"+str(i),item[1]+("   ·   已拥有" if owned else "   ·   未购入"),"出售回收 %d 元，立即失去加成"%int(item[2]*0.6) if owned else item[3],top+i*92,["bolt","book","home"][i],LIGHT,not owned)
			txt("已购用品可点击变现，回收价为原价的 60%。",768,top+294,21,BLUE,1)
			primary("shop","前往商店",top+330,"coin")
		"sidejob":
			dialog("兼职大厅   /   即时结算","coin",404,747)
			action_row("side",top,"cup")
			action_row("freelance",top+99,"case")
			txt("每天限一单。通过工作或学习提升专业，解锁远程单。",768,top+249,22,BLUE,1)
		"savings":
			dialog("晴湾储蓄   /   活期账户","coin",449,686)
			txt("现金 ¥ "+money(s.money),dialog_x+36,top+17)
			txt("存款 ¥ "+money(s.deposit),dialog_x+648,top+17,24,GREEN,2)
			txt("按本月最低存款的 1%% 计息，预计到账 %d 元。"%run.yield_due(),768,top+88,22,BLUE,1)
			txt("账单只扣现金，请提前取回周转金。",768,top+135,22,RED,1)
			button("put","存入 500",dialog_x+28,top+189,304,55,LIGHT,"",s.money<500)
			button("take","取回 500",778,top+189,304,55,LIGHT,"",s.deposit<500)
			primary("bank","返回银行",top+266)
		"payment":
			dialog("还款确认","book",352,674,false)
			var pay=mini(s.money,mini(int(ticket),run.outstanding()))
			txt("本次支付 ¥ "+money(pay)+"    付款后现金 ¥ "+money(s.money-pay),768,top+18,25,INK,1)
			txt("先补缴逾期账单，再抵扣本期本金和后续欠款。",768,top+88,23,BLUE,1)
			duo("bank","再想想","pay","确认支付",top+154)
		"blocked":
			dialog("暂时无法回家","home",354,674)
			txt("先付清欠租与生活费，恢复公寓使用权。",768,top+18,25,RED,1)
			txt("可在外过夜，但每晚少恢复 20 体力。",768,top+88,23,BLUE,1)
			duo("sidejob","去兼职","bank","去补缴",top+154)

func phone_panel():
	hits.clear()
	fill(0,0,1536,864,Color("0a16389c"))
	box(500,41,536,776,NAVY,true,10)
	slab(521,68,494,713,Color("fcebc6"),12)
	slab(529,76,478,176,Color("4b78a1"),7)
	txt(run.date_label()+"    "+run.time_label(),557,108,23,LIGHT)
	txt("晴湾  4G",978,108,21,LIGHT,2)
	txt("¥ "+money(s.money),558,170,38,LIGHT)
	txt("应发 ¥ "+money(run.accrued()),974,171,23,GOLD,2)
	txt("7 日工资到账后自动扣款",557,221,21,LIGHT)
	var apps=[
		["jobs","招聘","case","ffd480"],["sidejob","接单","cup","ffae99"],["bank","银行","coin","95ddc6"],
		["mission","上班","flag","8dd4e9"],["profile","人物","star","fac689"],["ledger","账本","book","c5bde4"],
		["map","出行","pin","b3dec3"],["shop","商店","home","ffbbb0"],["goals","目标","star","99d8f3"]]
	for i in 9:
		var x=614+(i%3)*154
		var y=323+int(i/3.0)*133
		var app=apps[i]
		var on=hit(app[0],x-60,y-47,120,123)
		if on: y-=4
		box(x-45,y-42,90,86,GOLD if on else Color(app[3]),on)
		icon(app[2],x,y,3)
		txt(app[1],x,y+67,22,INK,1)
	button("close","放下手机",620,690,296,62,GOLD)
	slab(705,792,126,6,LIGHT,2)

func bank_panel():
	dialog("晴湾银行   /   第 %d 个月"%run.month(),"coin",704,813)
	var x=dialog_x+35
	var r=dialog_x+dialog_w-36
	var left=run.forecast()
	txt("现金 ¥ "+money(s.money),x,top+15,28)
	txt("剩余本金 ¥ "+money(s.debt),r,top+15,26,RED,2)
	rule(top+54)
	var lines=[
		["应发底薪 %d  +  绩效 %d  +  存息 %d"%[s.base_pay,s.perf_pay,run.yield_due()],run.accrued()+run.yield_due()],
		["房租 %d  +  生活费 %d"%[run.plan()[3],run.plan()[4]],-run.expenses()],
		["本期本金 %d  +  利息 %d  +  罚息 %d"%[run.instalment(),run.interest(),run.penalty_interest()],-run.instalment()-run.interest()-run.penalty_interest()],
		["逾期款项"+("   第 %d 天结束前补缴"%s.deadline_cash if s.deadline_cash else ""),-run.overdue()]]
	for i in 4:
		txt(lines[i][0],x,top+92+i*45,23,INK)
		txt("%+d 元"%lines[i][1],r,top+92+i*45,24,GREEN if not i else RED,2)
	rule(top+258)
	txt("按现有收入，7 日"+("还差" if left<0 else "可余")+" ¥ "+money(abs(left)),768,top+302,29,RED if left<0 else GREEN,1)
	txt("月息 2%  ·  逾期本金加收 5%  ·  提前还款可减少本息",768,top+355,21,BLUE,1)
	var amounts=[200,1000,run.overdue() if run.overdue() else run.outstanding()]
	for i in 3:
		var amount=mini(s.money,mini(amounts[i],run.outstanding()))
		var label=["还 200","还 1,000","补缴逾期" if run.overdue() else "尽额偿还"][i]
		button("repay"+str(amounts[i]),label,x+i*252,top+399,235,63,GOLD if i==2 else LIGHT,"",not amount or (i<2 and amount<amounts[i]))
	button("savings","储蓄 ¥ "+money(s.deposit),x,top+488,235,61,LIGHT,"coin")
	button("ledger","查看流水",x+252,top+488,235,61,LIGHT,"book")
	button("month","上期月报",x+504,top+488,235,61,LIGHT,"chart",s.last.is_empty())

func month_panel():
	var m=s.last
	dialog("第 %d 个月  /  发薪日"%m.month,"star",707,800,false)
	var x=dialog_x+40
	var r=dialog_x+dialog_w-40
	txt("月末现金 ¥ "+money(m.end),x,top+17,29)
	txt("现金变化 %+d 元"%m.net,r,top+17,24,GREEN if m.net>=0 else RED,2)
	rule(top+55)
	var lines=[
		["月内其他现金变动（含存取款）",m.other],
		["底薪 %d  +  绩效 %d  +  存息 %d"%[m.pay,m.bonus,m.dividend],m.pay+m.bonus+m.dividend],
		["房租 %d  +  生活费 %d"%[m.rent,m.living],-m.rent-m.living],
		["本金 %d  +  利息 %d  +  罚息 %d"%[m.principal,m.fee,m.penalty],-m.principal-m.fee-m.penalty],
		["往期未清账单",-m.previous]]
	for i in 5:
		txt(lines[i][0],x,top+96+i*43,22,INK)
		txt("%+d"%lines[i][1],r,top+96+i*43,24,BLUE,2)
	rule(top+296)
	txt("本次实扣 ¥ "+money(m.paid),x,top+337,25)
	txt("剩余本金 ¥ "+money(m.debt),r,top+337,25,RED,2)
	box(x,top+384,720,93,NAVY)
	txt("当期欠付 %d 元，最迟第 %d 天补齐。"%[m.due,m.deadline] if m.due else "本月账单全部结清！",768,top+412,24,GOLD,1)
	txt("兼职、取回储蓄或出售用品后，去银行补缴。" if m.due else "新的一个月，继续冲击更高的职位吧。",768,top+449,21,LIGHT,1)
	primary("read","进入新月份" if s.unread else "返回银行",top+509,"sun")

func work_panel():
	dialog(run.firm()[0]+"   /   "+run.title()+(" · 试用" if s.trial else ""),"case",597,780)
	txt("今日交付 %d / %d"%[s.done,run.target()],dialog_x+34,top+13,26,GREEN if s.paid else INK)
	txt("本月应发 ¥ "+money(run.accrued()),dialog_x+747,top+13,26,GREEN,2)
	rule(top+50)
	if s.handover:
		txt("今日已完成交接，下个工作日开始。",768,top+134,25)
		primary("skills","查看技能",top+252)
		return
	if not s.clocked:
		var why="周末休息，周一再来" if run.weekend() else ("今天已无法完成工作" if not run.fits(2,20) else "")
		txt("打卡后，完成首个任务计入当天底薪。",768,top+123,26,INK,1)
		txt("今日底薪 %d 元    达标奖金 %d 元"%[int(run.salary()/5.0),run.bonus_today()],768,top+195,27,GREEN,1)
		txt("11:00 起打卡算迟到，扣 5 口碑。20:00 截止交付。",768,top+260,22,BLUE,1)
		if why: primary("close",why,top+349)
		else: primary("punch","上班打卡   "+run.time_label(),top+349,"case")
		return
	action_row("regular",top+78,"case","   /   自动完成，交付 %d 份"%(1+run.aid()))
	action_row("quiz",top+172,"note","   /   "+Career.Professions.JOBS[s.job][2]+"，答对交付 %d 份"%(2+run.aid()+int(run.expert()>0)))
	var why=run.reason("quiz")
	if run.dev():
		row("link_intro","链路联调   /   旋转线路，连通两端","研发限时挑战    2 小时    成功额外绩效 +25    与技术评审二选一" if not why else why,top+266,"bolt",GOLD,why!="")
	else:
		row("fast",["核对工单","校对色号","核对凭证"][s.firm]+"   /   限时挑战","核对 6 组编号，消耗 2 小时，成功交付 2 份、额外绩效 +15" if not why else why,top+266,"star",GOLD,why!="")
	var tip="两种攻坚每天任选一次。"
	if run.contest(): tip="交付赛！今天交满 %d 份，额外奖励 400 元和 45 绩效。"%(run.target()+1)
	elif run.team_size(): tip="下属 %d 人，今天剩余自动协助 %d 份。"%[run.team_size(),run.aid()]
	elif run.expert(): tip="专家加成已生效，攻坚成功后多交 1 份。"
	txt(tip,768,top+391,21,BLUE,1)
	txt("当前绩效 %d    专业 %d    口碑 %d"%[s.xp,s.skill,s.rep],768,top+440,22,GREEN,1)

func sprint_panel():
	dialog(["核对工单","校对色号","核对凭证"][s.firm]+"    /    限时攻坚","star",528,800,false)
	meter(dialog_x+37,top+4,573,24,timer,20+mini(10,int(s.skill/3.0)),CYAN if timer>5 else Color("ff846e"))
	txt("%.1f 秒"%timer,dialog_x+762,top+17,24,INK,2)
	txt("点击与目标完全相同的编号",768,top+79,24,BLUE,1)
	box(590,top+122,356,85,NAVY,true)
	txt(ticket,768,top+164,40,GOLD,1)
	for i in 3:
		button("match"+str(i),code_choices[i],dialog_x+37+247*i,top+250,233,72)
	txt("已核对 %d / 6     失误 %d / 3     可用数字键 1、2、3"%[code_score,code_miss],768,top+373,23,RED if code_miss else BLUE,1)

func action_row(id,y,ico,extra=""):
	var a=run.action(id)
	var why=run.reason(id)
	var line="%d 小时   "%a[1] + run.effects([a[0],-a[2],a[3],a[4],a[5],a[6],a[7]])
	if id=="quiz":
		line="2 小时   体力 %d   答对得 %d 绩效、2 专业、3 口碑"%[a[3],a[7]+run.expert()*8]
	row("do_"+id,a[0]+extra,line if why=="" else why,y,ico,LIGHT,why!="")
