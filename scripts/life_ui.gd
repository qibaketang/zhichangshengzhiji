extends "res://scripts/side_ui.gd"

var stroll=false
var rent_demo=false
var offer_id=""
var origin_panel=""
var guided_offer=""
var guided_day=0
var conflicting_job=""
var receipt_title=""
var receipt_line=""

func life_panel():
	match panel:
		"today": today_panel()
		"bank": bank_panel()
		"finance": finance_panel()
		"fund": fund_panel()
		"freedom": freedom_panel()
		"court","books": venue_panel()
		"activity": activity_panel()
		"nights": nights_panel()
		"receipt":
			dialog(receipt_title,"star",412,744,false)
			txt(run.note,768,top+32,30,GREEN,1,675)
			txt(receipt_line,768,top+99,22,BLUE,1,675)
			txt("余额 ¥ %s    体力 %d    心情 %d    现在 %s"%[money(s.money),s.energy,s.mood,run.time_label()],768,top+159,23,INK,1)
			if s.pending>=0: primary("next","看看发生了什么",top+212,"flag")
			elif s.hour>=24: primary("next","结束今天",top+212,"moon")
			else: duo("next","继续活动","today","看看其他机会",top+212)

func activity_stats(a:Dictionary) -> String:
	return run.effects([a.name,a.cash,a.energy,a.mood,a.skill,a.rep,a.xp])

func show_offer(id:String,y:int,ico:String):
	var a=run.activity(id)
	var why=run.activity_block(a)
	var title=a.name+"    ·    %d 小时"%a.hours+"    /    最晚 %02d:00 开始"%(a.until-a.hours)
	if id=="signed": title=a.name
	elif id=="contract" and s.level>=2: title+="   · 可选大单"
	var sub=activity_stats(a)
	var stop=run.activity_stop(id)
	if stop>=0: sub=City.STOPS[stop][0]+"   ·   "+sub
	if id=="rush":
		var short_job=run.activity("relief")
		if not run.activity_block(short_job): why=""
		title=a.name+"    /    截至 %02d:00"%a.until+"    ·    1 小时或 %d 小时"%a.hours
		sub=City.STOPS[stop][0]+"    替班 ¥ %d    整班 ¥ %d    ·    整班提高阿棠交情"%[short_job.cash,a.cash]
	if why: sub=why+"    "+sub
	row("act_"+id,title,sub,y,ico,Color("c9efda") if id=="finish" else LIGHT,why!="")

func today_panel():
	var title="旧约房租挑战   /   今晚应付 1,050 元" if rent_demo and s.day==4 else "今日机会    /    "+run.city_name()
	dialog(title+"    ·    "+run.time_label(),"flag",756,926)
	var x=dialog_x+28
	var w=dialog_w-56
	var risk=run.pressure()
	box(x,top,w,91,NAVY)
	txt(risk.label,x+23,top+28,26,GOLD if risk.level else CYAN)
	txt("现金 ¥ %s   ·   待发 ¥ %s"%[money(s.money),money(run.accrued())],x+23,top+64,22,LIGHT)
	button("bank","查账周转",x+w-205,top+17,187,55,GOLD,"coin")
	txt("限时邀约    /    "+("配送 %d / 3 趟"%s.activities.count("delivery") if "delivery" in s.activities else ("外快已接" if run.gig_used() else "今日外快未选")) if pilot() else "限时邀约",x+4,top+126,24,INK)
	txt("体力 %d    心情 %d    ·    午夜休息"%[s.energy,s.mood],x+w-3,top+126,21,BLUE,2)
	var offers=run.opportunities()
	for i in 3: show_offer(offers[i],top+155+i*93,["bolt","case","heart"][i])
	for i in 3:
		var dx=x+5+i*290
		txt(Career.PEOPLE[i],dx,top+465,21,BLUE)
		for j in 3: slab(dx+118+j*30,top+458,24,13,Color("ec7857") if s.contacts[i]>j else Color("d6bda1"),3)
	if s.zone=="office" and run.can_batch() and run.due() and not run.reason("batch"):
		var a=run.action("batch")
		button("do_batch","熟练交付 · %d 小时  体力 %d"%[a[1],a[3]]+("  迟到 -5 口碑" if s.hour>=11 and not s.clocked else ""),x,top+507,w,54,Color("b1e4d9"),"case")
	else:
		var label="查看招聘" if s.firm<0 else ("去会议桌申请晋升" if not run.review_block() else "通勤 · "+run.title() if s.zone!="office" else "前往工位")
		if pilot(): label="今日任务    /    "+run.next_step().title
		elif run.weekend() and s.firm>=0: label="周末休息    /    查看职业规划"
		button("mission" if pilot() or not run.weekend() or s.firm<0 else "roadmap",label,x,top+507,w,54,Color("b1e4d9"),"case")
	button("sidejob","兼职大厅",x,top+576,277,55,LIGHT,"cup")
	button("harbor","海湾街 · 逛夜市",x+296,top+576,277,55,GOLD,"pin")
	button("fund","资产经营",x+592,top+576,277,55,LIGHT,"chart")

func venue_panel():
	var places={"court":["海边球场","play","breeze","heart","每天限一次活动。体力低时可以免费歇脚。"],
		"books":["潮汐书屋","read","club","book","每天只能参加一项。读书会可加深你和沈老师的交情。"]}
	var v=places[panel]
	dialog(v[0]+"    /    "+run.city_name(),v[3],498,812)
	txt("现在 %s    现金 ¥ %s    体力 %d    心情 %d"%[run.time_label(),money(s.money),s.energy,s.mood],768,top+13,23,BLUE,1)
	for i in 2: show_offer(v[i+1],top+56+i*94,v[3])
	txt(v[4],768,top+276,21,BLUE,1)
	duo("close","继续逛街","today","今日机会",top+311)

func rush_panel():
	var full=run.activity("rush")
	var place=City.STOPS[run.activity_stop("rush")][0]
	dialog("阿棠招工   /   "+place+"   ·   "+full.name,"bolt",625,939)
	var x=dialog_x+30
	var w=dialog_w-60
	var trip=run.activity_trip(full)
	var on_site=run.at_activity("rush")
	var arrival=run.now_minute()+trip
	box(x,top,w,112,NAVY)
	paragraph(full.story,x+23,top+33,w-48,23,LIGHT)
	txt("已到现场    "+run.time_label() if on_site else "路上约 %d 分钟   ·   %s 到场"%[trip,arrival_text(trip)],x+3,top+151,23,BLUE)
	txt("体力 %d    %02d:00 前完工"%[s.energy,full.until],x+w-3,top+151,23,INK,2)
	for i in 2:
		var a=run.activity(["rush","relief"][i])
		var why=run.activity_block(a)
		var line="体力 %d    心情 %d    "%[a.energy,a.mood]+("阿棠交情 +1，夜市带客" if not i and s.contacts[0]<3 else "工钱现场结清")
		if not why and arrival+a.hours*60>a.until*60: line="按当前路线可能来不及，可以先坐公交。"
		var label=("整班" if not i else "短班")+"   %d 小时    ¥ %d    ·    最晚 %02d:00 开始"%[a.hours,a.cash,a.until-a.hours]
		row("take_"+a.id if on_site else "offer_venue",label,why if why else line,top+188+94*i,"case" if not i else "bolt",GOLD if not i else LIGHT,why!="")
	var info=run.commit_warning()
	if not info: info=("点击班次直接开工。" if on_site else "点击班次查看路线，到场再选，途中不占名额。")+("  今天只能选一份外快。" if pilot() else "")
	txt(info,768,top+423,22,RED if run.commit_warning() else BLUE,1,w-10)
	txt("可先离开，截止前回来仍能应聘。",768,top+465,21,BLUE,1)

func activity_panel():
	if offer_id in ["rush","relief"]:
		rush_panel()
		return
	var a=run.activity(offer_id)
	var compare=offer_id in ["contract","tender"] and s.level>=2
	var go=run.route_for_activity(a)
	dialog(a.name,"flag",615 if compare else 527,831)
	var x=dialog_x+38
	paragraph(a.story,x,top+20,745,24)
	var trip=run.activity_trip(a)
	var start=run.now_minute()+trip
	var clock_line="耗时 %d 小时     %s  >  %s"%[a.hours,clock_at(start),clock_at(start+a.hours*60)]
	if go: clock_line="路上 %d 分钟    ·    "%trip+clock_line
	txt(clock_line,x,top+130,23,RED if start+a.hours*60>a.until*60 else INK,0,745)
	rule(top+166)
	txt(activity_stats(a),x,top+211,24,GREEN,0,745)
	var detail="预计现金 ¥ %s    剩余体力 %d"%[money(s.money+a.cash),clampi(s.energy+a.energy,0,100)]
	if a.npc>=0: detail+="    "+Career.PEOPLE[a.npc]+" 交情 %d / 3"%mini(3,s.contacts[a.npc]+1)
	var warning=run.commit_warning() if offer_id=="consult" else ""
	if warning: detail=warning
	txt(detail,x,top+267,22,RED if warning else BLUE,0,745)
	if compare:
		var other="tender" if offer_id=="contract" else "contract"
		var hint="看看加急大单   /   垫资 %d 元，可赚 %d 元"%[run.stake(),run.premium_fee()] if other=="tender" else "返回普通委托   /   先收 %d 元"%run.contract_advance()
		button("act_"+other,hint,x,top+313,745,58,Color("ffcca2"),"case")
	var why=run.activity_block(a)
	var y=top+(410 if compare else 329)
	var label="前往"+City.STOPS[run.activity_stop(a.id)][0] if go else "确认行动"
	button(origin_panel if origin_panel else "close","再想想",dialog_x+28,y,375,58)
	button("offer_venue" if go else "accept_offer",why if why else label,775,y,375,58,GOLD,"",why!="")

func bank_panel():
	dialog("晴湾银行   /   本月现金流","coin",800,940)
	var x=dialog_x+32
	var r=x+876
	var risk=run.pressure()
	txt("现金 ¥ "+money(s.money),x,top+16,27)
	txt("本金 ¥ "+money(s.debt),768,top+16,25,RED,1)
	txt(risk.label,r,top+16,23,RED if risk.level else GREEN,2)
	var hint=run.home_label()+"    2、4、6 日还本    7 日发薪，月息 2%    逾期罚息 5%"
	if s.legacy_cycle: hint="旧档过渡月，7 日一次性结算。下月开始分日扣款。"
	elif run.old_rent(): hint="旧租约按第 4 日付租，2、6 日还本，7 日发薪。下月改按晚付租。"
	elif run.overdue(): hint="逾期款已从预测余额扣除，最迟在第 %d 天睡前补齐。"%s.deadline_cash
	elif s.office.bond: hint="急单保证金 %d 元已付，现金预测不含返款。"%s.office.bond
	elif run.escrow(): hint="大单垫款 %d 元已付，预测不含返款。交付成功后会更新。"%run.escrow()
	elif s.contract: hint="按未交付估算，已预留 %d 元退款。交付成功后会更新。"%run.contract_advance()
	txt(hint,768,top+63,21,BLUE,1)
	slab(x,top+99,876,45,NAVY)
	var columns=[x+76,x+321,x+564,x+790]
	for i in 4: txt(["日期","发薪及收益","应付","预计余额"][i],columns[i],top+121,22,LIGHT,1)
	for item in run.schedule():
		var y=top+165+(item.d-run.weekday()-1)*36
		if item.d%2==1: slab(x,y-17,876,34,Color("f4dfb8"),2)
		var label="%d 日"%item.d+("  今" if item.d==run.weekday()+1 else "")
		txt(label,columns[0],y,21,INK,1)
		txt("+%s"%money(item.pay) if item.pay else "—",columns[1],y,22,GREEN,1)
		txt("−"+money(item.cost),columns[2],y,22,RED,1)
		txt(money(item.left),columns[3],y,23,RED if item.left<0 else INK,1)
	txt("已还本金 %s / %s    ·    今日餐费 ¥ %d    ·    预测未含未来餐费"%[money(s.pilot.debt_start-s.debt),money(s.pilot.debt_start),s.pilot.food_cost] if pilot() else "只计已赚工资，不含新罚息。待发 %d 元，短借待还 %d 元。"%[run.accrued(),s.period.bridge],768,top+427,21,BLUE,1)
	var amount=run.overdue() if run.overdue() else run.repayable()
	var actions=[["repay200","还 200",mini(s.money,run.repayable())<200],
		["repay"+str(amount),"补缴逾期" if run.overdue() else "尽额还款",amount==0 or not s.money],["finance","预支与短借",false],
		["savings","储蓄 ¥ "+money(s.deposit),false],["fund","基金 ¥ "+money(s.fund),false],["ledger","收支流水",false],
		["nights","每晚明细",not s.history],["month","上期月报",not s.last],["today","今日机会",s.hour>=24]]
	for i in actions.size():
		var a=actions[i]
		button(a[0],a[1],x+i%3*297,top+469+int(i/3.0)*69,282,54,GOLD if i in [2,8] else LIGHT,"",a[2])

func nights_panel():
	dialog("近七晚账单","book",648,810)
	txt("实扣包含之前的逾期款，待补缴包含当晚新罚息。",768,top+12,22,BLUE,1)
	var cols=[80,231,390,547,717]
	for i in 5: txt(["天数","发薪","新增账单","实扣","待补缴"][i],dialog_x+cols[i],top+77,22,BLUE,1)
	rule(top+104)
	for i in mini(s.history.size(),7):
		var item=s.history[i]
		for j in 5: txt([item.day,item.salary,item.billed,item.paid,item.due][j],dialog_x+cols[j],top+137+i*44,23,RED if item.due and j==4 else INK,1)
	primary("bank","返回银行",top+455)

func finance_panel():
	dialog("临时周转    /    每月二选一" if pilot() else "临时周转    /    每月各一次","coin",518,779)
	var cap=run.salary_limit()
	txt("现金 ¥ %s    已赚工资 %d 元    已预支 %d 元"%[money(s.money),run.gross(),s.period.advance],768,top+16,24,INK,1)
	row("advance_pay","预支 %d 元"%cap if cap else "暂无可预支工资","可领已赚工资的 20%，上限 260 元，发薪时抵扣。" if pilot() else "可提前领取已赚工资的 60%，最多 3,000 元，发薪时抵扣。",top+75,"case",GOLD,not cap)
	if pilot(): row("bridge","短借 400 元","立即到账，7 日还 480 元。办理后当月不能再预支。",top+171,"coin",LIGHT,run.weekday()==6 or s.period.bridge>0 or s.period.advance>0)
	else: row("bridge","短借 800 元","立即到账，7 日自动归还 880 元。未还部分计入逾期。",top+171,"coin",LIGHT,run.weekday()==6 or s.period.bridge>0)
	txt("7 日停止办理。点击可用选项即到账。",768,top+291,22,RED,1)
	primary("bank","返回银行",top+331)

func fund_panel():
	dialog("资产经营    /    晴湾成长基金","chart",692,822)
	var x=dialog_x+33
	txt("现金 ¥ "+money(s.money),x,top+14,25)
	txt("净资产 ¥ "+money(run.reserve()+s.fund+run.escrow()+s.office.bond-run.outstanding()+(Career.HOUSE_PRICE if s.owner else 0)),x+752,top+14,25,BLUE,2)
	box(x,top+68,756,128,NAVY)
	txt("持有市值  ¥ "+money(s.fund),768,top+105,31,GOLD,1)
	txt("投入 %s 元    持仓盈亏 %+d 元    昨晚涨跌 %+d 元"%[money(s.cost_basis),s.fund-s.cost_basis,s.fund_change],768,top+159,22,LIGHT,1)
	txt("每晚随机涨跌 −18% 到 +16%。账单只扣现金，缺钱时要先赎回。",768,top+241,21,RED,1)
	txt("按本月最低持仓市值分红 2%%，预计 7 日到账 %d 元。"%run.fund_yield(),768,top+288,22,BLUE,1)
	for i in 3:
		var n=[200,2000,10000][i]
		button("invest_"+str(n),"买入 "+money(n),x+i*256,top+331,242,57,LIGHT,"",s.money<n)
	button("bank","返回银行",x,top+411,350,60)
	button("redeem","全部赎回",x+376,top+411,380,60,GOLD,"coin",not s.fund)

	primary("freedom","财务自由    /    连续盈余 %d 个月"%s.surplus_streak,top+499,"star")

func freedom_panel():
	dialog("财务自由    /    "+("已达成" if "freedom" in s.badges else "独立结局"),"star",652,825)
	var x=dialog_x+35
	txt("每月 7 日结算，四项同时达标即可通关。之后能继续经营。",768,top+16,23,INK,1)
	var passive=s.last.get("dividend",0)
	var goals=[["还清全部欠款","剩余 "+money(run.outstanding())+" 元",run.outstanding()==0],
		["上月被动收入覆盖生活开支","%s / %s 元"%[money(passive),money(run.expenses())],passive>=run.expenses()],
		["连续 6 个月有盈余","%d / 6 个月"%s.surplus_streak,s.surplus_streak>=6],
		["现金和活期够用一年","%s / %s 元"%[money(run.reserve()),money(run.expenses()*12)],run.reserve()>=run.expenses()*12]]
	for i in 4:
		var g=goals[i]
		var y=top+91+64*i
		icon("star" if g[2] else "flag",x+18,y,2)
		txt(g[0],x+51,y,24,GREEN if g[2] else INK)
		txt(g[1],x+752,y,24,GREEN if g[2] else BLUE,2)
		rule(y+31)
	txt("本月预计存息 %d 元，基金分红 %d 元。卖出收益不计入被动收入。"%[run.deposit_yield(),run.fund_yield()],768,top+362,21,BLUE,1)
	txt("当月结清账单并有正结余才累计。转账、申购与未兑现涨跌不算收入。",768,top+408,21,BLUE,1)
	duo("savings","活期储蓄","fund","资产经营",top+462)
