extends "res://scripts/services.gd"

var stroll=false
var rent_demo=false
var offer_id=""
var origin_panel=""
var receipt_title=""
var receipt_line=""
var stock=24
var price=25

func life_panel():
	match panel:
		"today": today_panel()
		"bank": bank_panel()
		"finance": finance_panel()
		"fund": fund_panel()
		"freedom": freedom_panel()
		"market": market_panel()
		"court","delivery","books": venue_panel()
		"activity": activity_panel()
		"nights": nights_panel()
		"receipt":
			dialog(receipt_title,"star",412,744,false)
			txt(run.note,768,top+32,30,GREEN,1,675)
			txt(receipt_line,768,top+99,22,BLUE,1,675)
			txt("余额 ¥ %s    体力 %d    心情 %d    现在 %s"%[money(s.money),s.energy,s.mood,run.time_label()],768,top+159,23,INK,1)
			if s.hour>=22: primary("next","结束今天",top+212,"moon")
			else: duo("next","回到街上","today","看看其他机会",top+212)

func activity_stats(a:Dictionary) -> String:
	return run.effects([a.name,a.cash,a.energy,a.mood,a.skill,a.rep,a.xp])

func show_offer(id:String,y:int,ico:String):
	var a=run.activity(id)
	var why=run.unavailable(a)
	var title=a.name+"    ·    %d 小时"%a.hours+"    /    最晚 %02d:00 开始"%(a.until-a.hours)
	if pilot() and id in ["pickup","express"]: title=a.name+"   ·   "+("45 分钟内送达" if id=="pickup" else "100 分钟内送两站")
	elif id=="signed": title=a.name
	elif id=="contract" and s.level>=2: title+="   · 可选大单"
	var sub=activity_stats(a)
	if why: sub=why+"    "+sub
	row("act_"+id,title,sub,y,ico,Color("c9efda") if id=="finish" else LIGHT,why!="")

func today_panel():
	var title="房租挑战   /   今晚应付 1,050 元" if rent_demo and s.day==4 else "今日机会    /    "+run.city_name()
	dialog(title+"    ·    "+run.time_label(),"flag",756,926)
	var x=dialog_x+28
	var w=dialog_w-56
	var risk=run.pressure()
	box(x,top,w,91,NAVY)
	txt(risk.label,x+23,top+28,26,GOLD if risk.level else CYAN)
	txt("现金 ¥ %s   ·   待发 ¥ %s"%[money(s.money),money(run.accrued())],x+23,top+64,22,LIGHT)
	button("bank","查账周转",x+w-205,top+17,187,55,GOLD,"coin")
	txt("限时邀约",x+4,top+126,24,INK)
	txt("体力 %d    心情 %d    ·    每天 22:00 收工"%[s.energy,s.mood],x+w-3,top+126,21,BLUE,2)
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
		button("mission","查看招聘" if s.firm<0 else ("去会议桌申请晋升" if not run.review_block() else "通勤 · "+run.title() if s.zone!="office" else "前往工位"),x,top+507,w,54,Color("b1e4d9"),"case")
	button("sidejob","兼职大厅",x,top+576,277,55,LIGHT,"cup")
	button("harbor","海湾街 · 逛夜市",x+296,top+576,277,55,GOLD,"pin")
	button("fund","资产经营",x+592,top+576,277,55,LIGHT,"chart")

func venue_panel():
	var places={"court":["海边球场","play","breeze","heart","每天限一次活动。体力低时可以免费歇脚。"],
		"delivery":["跑单站","pickup","express","bolt","每天限跑一单。累计跑单 %d 次，前 5 次提高下次单价。"%s.delivery_count],
		"books":["潮汐书屋","read","club","book","每天只能参加一项。读书会可加深你和沈老师的交情。"]}
	var v=places[panel]
	dialog(v[0]+"    /    "+run.city_name(),v[3],498,812)
	txt("现在 %s    现金 ¥ %s    体力 %d    心情 %d"%[run.time_label(),money(s.money),s.energy,s.mood],768,top+13,23,BLUE,1)
	for i in 2: show_offer(v[i+1],top+56+i*94,v[3])
	txt(v[4],768,top+276,21,BLUE,1)
	duo("close","继续逛街","today","今日机会",top+311)

func activity_panel():
	var a=run.activity(offer_id)
	var compare=offer_id in ["contract","tender"] and s.level>=2
	dialog(a.name,"flag",607 if compare else 501,786)
	var x=dialog_x+38
	paragraph(a.story,x,top+20,709,24)
	txt("先取货，到指定地点交给顾客后再收款。" if pilot() and offer_id in ["pickup","express"] else "耗时 %d 小时    %s    >    %02d:%02d"%[a.hours,run.time_label(),s.hour+a.hours,int(s.minute)],x,top+130,25,INK)
	rule(top+166)
	txt(activity_stats(a),x,top+211,24,GREEN,0,708)
	var detail="完成后现金 ¥ %s    剩余体力 %d"%[money(s.money+a.cash),clampi(s.energy+a.energy,0,100)]
	if pilot() and offer_id in ["pickup","express"]: detail="送达后结算，路费自理。每天只能接一份外快。"
	if a.npc>=0: detail+="    "+Career.PEOPLE[a.npc]+" 交情 %d / 3"%mini(3,s.contacts[a.npc]+1)
	txt(detail,x,top+267,22,BLUE,0,705)
	if compare:
		var other="tender" if offer_id=="contract" else "contract"
		var hint="看看加急大单   /   垫资 %d 元，可赚 %d 元"%[run.stake(),run.premium_fee()] if other=="tender" else "返回普通委托   /   先收 %d 元"%run.contract_advance()
		button("act_"+other,hint,x,top+313,710,58,Color("ffcca2"),"case")
	var why=run.unavailable(a)
	var y=top+(403 if compare else 313)
	button(origin_panel,"再想想",dialog_x+28,y,358,58)
	button("accept_offer",why if why else "确认行动",775,y,358,58,GOLD,"",why!="")

func market_panel():
	dialog("海湾夜市   /   "+run.city_name(),"coin",712,870)
	var x=dialog_x+34
	txt("小吃摊   ·   每份成本 12 元，收摊时剩货作废",x,top+18,24)
	txt("现金 ¥ "+money(s.money),x+797,top+18,24,GREEN,2)
	for i in 2:
		var y=top+71+80*i
		txt(["进货量","单价"][i],x,y+28,24,INK)
		for j in 3:
			var v=[[12,24,40],Yunfan.MARKET_PRICES if pilot() else [20,25,32]][i][j]
			var active=(stock if not i else price)==v
			button(("stock_" if not i else "price_")+str(v),str(v)+(" 份" if not i else " 元"),x+126+j*228,y,212,56,GOLD if active else LIGHT)
	var low=maxi(0,run.demand(price)-8)
	var high=run.demand(price)+8
	var cost=stock*12
	var worst=mini(mini(stock,8) if pilot() else stock,low)*price-cost
	var best=mini(stock,high)*price-cost
	box(x,top+245,802,148,NAVY)
	txt("预计需求  %d ～ %d 份      进货款 ¥ %d"%[low,high,cost],768,top+277,24,LIGHT,1)
	txt("预计赚 %d 元"%best if worst==best else "预计盈亏   %+d  ～  %+d 元"%[worst,best],768,top+325,32,GOLD if worst<0 else CYAN,1)
	txt("基础备餐 8 份，每完成一单多备 4 份。剩货作废，需看客流。" if pilot() else "阿棠带客 +%d 份     熟客 +%d 份     提价会减少订单"%[s.contacts[0]*3,mini(5,s.sales)],768,top+367,21,LIGHT,1)
	txt("17:00 开市    最晚 19:00 开摊    耗时 3 小时    体力 -24",768,top+438,23,BLUE,1)
	var why=run.trading_block(stock)
	var label="等到 17:00 再摆摊，20:00 收工" if s.hour<17 else "进货并摆摊    /    %02d:%02d 收工"%[s.hour+3,int(s.minute)]
	button("trade",why if why else label,x,top+491,802,66,GOLD,"coin",why!="")

func bank_panel():
	dialog("晴湾银行   /   本月现金流","coin",800,940)
	var x=dialog_x+32
	var r=x+876
	var risk=run.pressure()
	txt("现金 ¥ "+money(s.money),x,top+16,27)
	txt("本金 ¥ "+money(s.debt),768,top+16,25,RED,1)
	txt(risk.label,r,top+16,23,RED if risk.level else GREEN,2)
	var hint="2、6 日还本    4 日交租    7 日发薪，付月息 2%    逾期本金罚息 5%"
	if s.legacy_cycle: hint="旧档过渡月，7 日一次性结算。下月开始分日扣款。"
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
		["nights","每晚明细",not s.history],["month","上期月报",not s.last],["today","今日机会",s.hour>=22]]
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
	row("advance_pay","预支 %d 元"%cap if cap else "暂无可预支工资","可领已赚工资的 25%，上限 450 元，发薪时抵扣。" if pilot() else "可提前领取已赚工资的 60%，最多 3,000 元，发薪时抵扣。",top+75,"case",GOLD,not cap)
	if pilot(): row("bridge","短借 400 元","立即到账，7 日还 480 元。办理后当月不能再预支。",top+171,"coin",LIGHT,run.weekday()==6 or s.period.bridge>0 or s.period.advance>0)
	else: row("bridge","短借 800 元","立即到账，7 日自动归还 880 元。未还部分计入逾期。",top+171,"coin",LIGHT,run.weekday()==6 or s.period.bridge>0)
	txt("7 日停止办理。点击可用选项即到账。",768,top+291,22,RED,1)
	primary("bank","返回银行",top+331)

func fund_panel():
	dialog("资产经营    /    晴湾成长基金","chart",692,822)
	var x=dialog_x+33
	txt("现金 ¥ "+money(s.money),x,top+14,25)
	txt("净资产 ¥ "+money(run.reserve()+s.fund+run.escrow()+s.office.bond-run.outstanding()),x+752,top+14,25,BLUE,2)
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
