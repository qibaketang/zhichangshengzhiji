extends "res://scripts/content.gd"

# Opening cash, principal, housing, living costs, principal instalment.
const City=preload("res://scripts/data/city.gd")
const PLANS = [
	["普通",420,5000,1000,210,750],
	["困难",320,9000,1150,245,850],
	["极限",245,15000,1300,280,950]]
const ABILITIES = ["智力","情商","魅力","毅力","自律"]
const PERKS = ["工作绩效 +2","复盘口碑 +2","兼职报酬 +3","工作少耗 2 体力","睡眠恢复 +5 体力"]
const GRACE = 3
const SECONDS_PER_HOUR=90.0
const Accounts=preload("res://scripts/data/character.gd")
var s:Dictionary
var note := ""
var notice := ""
var report := ""
var delta_text := ""

func log_item(item: String):
	s.journal.push_front("D%02d  %02d:%02d   "%[s.day,s.hour,int(s.minute)]+item)
	if s.journal.size()>80: s.journal.pop_back()

func cash(amount:int):
	s.money+=amount
	if amount>0: s.income+=amount
	else: s.expense-=amount

func plan() -> Array: return PLANS[s.mode]
func weekday() -> int: return (s.day-1)%7
func weekend() -> bool: return weekday()>=5
func month() -> int: return int((s.day-1)/7.0)+1
func date_label() -> String:
	return "%d年%d月%d日"%[int((month()-1)/12.0)+1,(month()-1)%12+1,weekday()+1]
func time_label() -> String: return "%02d:%02d"%[s.hour,int(s.minute)]
func advance(real_seconds:float):
	if s.hour>=24 or s.result or s.pending>=0: return
	spend_minutes(real_seconds*60.0/SECONDS_PER_HOUR*s.speed)
func spend_minutes(minutes:float):
	s.minute+=minutes
	if s.minute>=60:
		s.hour+=int(s.minute/60.0)
		s.minute=fmod(s.minute,60.0)
	if s.hour>=24:
		s.hour=24
		s.minute=0.0

func fits(hours:int,until:int=24) -> bool:
	return s.hour*60+int(s.minute)+hours*60<=until*60

func salary() -> int: return FIRMS[s.firm][2]+Professions.bump(s.level,s.job)+s.premium if s.firm>=0 else 0
func bonus_today() -> int: return Professions.BONUS[s.level] if s.job=="dev" else 120+s.level*40
func gross() -> int: return s.base_pay+s.perf_pay
func accrued() -> int: return gross()-s.period.advance
func overdue() -> int: return s.arrears+s.unpaid_interest+s.late_principal+s.misc_due
func repayable() -> int: return s.debt+s.unpaid_interest+s.arrears+s.misc_due
func outstanding() -> int: return repayable()+s.period.bridge
func homeless() -> bool: return s.arrears>0 and s.rent_since>0 and s.day>=s.rent_since+2
const HOUSE_PRICE=98800
func daily_rate() -> int: return [78,88,98][s.mode]
func monthly_rate() -> int: return [420,476,525][s.mode]
func camping() -> bool: return s.outside and City.at_place(s,City.GARDEN)
# Rent arrears are paid first at settlement. Pay-day income can restore
# access to the room that same night without a forced night outdoors.
func locked_tonight() -> bool:
	if not homeless(): return false
	var available=s.money+(accrued()+yield_due() if weekday()==6 else 0)
	return available<s.arrears
func sleeping_out() -> bool: return camping() or locked_tonight()
func camp_price_hint() -> String:
	if s.owner: return "自有住房已免租"
	if old_rent(): return "旧约房租照计"
	if under_contract(): return "不退已付租金"
	if locked_tonight(): return "欠租仍须补清"
	return "省下 %d 元日租"%daily_rate()
func under_contract() -> bool: return s.owner or s.lease_end>=s.day
func old_rent() -> bool: return s.day<=s.old_rent_end
func home_label() -> String:
	if s.owner: return "自有住房"
	if s.lease_end>=s.day: return "月租还剩 %d 晚"%(s.lease_end-s.day+1)
	if old_rent(): return "旧约本月有效"
	return "日租 %d 元 / 晚"%daily_rate()

func house_block(buy:bool) -> String:
	if s.owner: return "已经拥有这套房"
	if s.result or s.pending>=0 or s.unread or s.hour>=24: return "明早再签约"
	if s.arrears: return "请先补清欠租"
	if s.venue_game or s.stall or s.courier or s.outside or (s.has("pilot") and s.pilot.shift): return "先完成当前事务"
	if old_rent(): return "本月沿用旧租约"
	if s.lease_end>=s.day and not buy: return "本期已付，期满可续"
	if s.money<(HOUSE_PRICE if buy else monthly_rate()): return "现金不足"
	return ""

func sign_house(buy:bool) -> bool:
	if house_block(buy): return false
	var fee=HOUSE_PRICE if buy else monthly_rate()
	cash(-fee)
	if buy:
		s.lease_end=0
		s.owner=true
		unlock("house","第一套房")
		note="交房了！从今晚起不用再付房租。"
	else:
		s.lease_end=s.day+6
		s.period.rent+=fee
		s.period.paid+=fee
		unlock("lease","第一次租下整月")
		note="月租已付至第 %d 晚，七晚省下 %d 元。"%[s.lease_end,daily_rate()*7-fee]
	log_item(("买下梧桐公寓" if buy else "签月租")+"  -%d 元"%fee)
	return true

func expenses() -> int: return (0 if s.owner else (monthly_rate() if under_contract() else daily_rate()*7))+plan()[4]
func interest() -> int: return ceili(s.debt*0.02)
func penalty_interest() -> int: return ceili(s.late_principal*0.05)
func instalment() -> int:
	return mini(s.debt-s.late_principal,maxi(0,plan()[5]-s.prepaid))
func deposit_yield() -> int: return floori(mini(s.deposit,s.deposit_floor)*0.01)
func fund_yield() -> int: return floori(mini(s.fund,s.fund_floor)*0.02)
func yield_due() -> int: return deposit_yield()+fund_yield()
func reserve() -> int: return s.money+s.deposit
func escrow() -> int: return s.contract.get("stake",0)
func surplus() -> int:
	# Purchases and withdrawals move principal between accounts. Only realized gains count.
	return reserve()+s.cost_basis+escrow()+s.office.bond-s.opening-s.period.opening_assets
func freedom(passive:int) -> bool:
	return not outstanding() and passive>=expenses() and s.surplus_streak>=6 and reserve()>=12*expenses()
func check_freedom(passive:int):
	if "freedom" in s.badges or not freedom(passive): return
	s.last_ending="freedom"
	s.won=true
	s.result="win"
	unlock("freedom","财务自由")
func salary_limit() -> int:
	if s.period.advance or weekday()==6: return 0
	return mini(3000,floori(gross()*0.6))
func draw_salary() -> bool:
	var value=salary_limit()
	if value<=0: return false
	s.period.advance=value
	cash(value)
	log_item("预支工资 +%d 元"%value)
	return true
func borrow() -> bool:
	if s.period.bridge or weekday()==6: return false
	s.period.bridge=880
	cash(800)
	log_item("周转金 +800 元，7 日归还 880 元")
	return true

# Cumulative targets let a migrated game settle its old month once, without back-billing midweek.
func scheduled(day:int) -> Array:
	if s.legacy_cycle and day<7: return [0,0,0]
	var rent=0
	# Cumulative remaining nights, including tonight. Already paid leases can cross paydays.
	if old_rent():
		rent=maxi(0,plan()[3]-s.period.rent) if day>=4 else 0
	elif not s.owner:
		for n in range(s.day,s.day+day-weekday()):
			if n>s.lease_end and (n!=s.day or not sleeping_out()): rent+=daily_rate()
	var food=int((350 if old_rent() and not s.has("pilot") and s.mode==0 else plan()[4])*day/7.0)
	var target=plan()[5] if day>=6 else (int(plan()[5]*0.6) if day>=2 else 0)
	if old_rent() and s.mode==0: target=1000 if day>=6 else (600 if day>=2 else 0)
	if not old_rent(): target=roundi(plan()[5]*[0.0,0.4,0.4,0.73,0.73,1.0,1.0][day-1])
	return [rent,maxi(0,food-s.period.living),mini(s.debt-s.late_principal,maxi(0,target-s.prepaid))]

func missed_job() -> bool: return not s.contract.is_empty() and s.contract.due<=s.day
func chargeback(day:int) -> int:
	if s.contract.is_empty(): return 0
	return s.contract.advance if s.contract.due<=s.day+day-weekday()-1 else 0

# Project only earned income. Future work, optional sales and new penalties are excluded.
func schedule() -> Array:
	var rows=[]
	var prior=0
	var balance=s.money-overdue()
	var principal_paid=0
	for d in range(weekday()+1,8):
		var bills=scheduled(d)
		var subtotal=bills[0]+bills[1]+bills[2]+chargeback(d)
		var due=subtotal-prior
		prior=subtotal
		var pay=0
		var fee=0
		if d==7:
			pay=accrued()+yield_due()
			fee=ceili(maxi(0,s.debt-principal_paid)*0.02)
			due+=fee+s.period.bridge
		principal_paid=bills[2]
		balance+=pay-due
		rows.append({"d":d,"pay":pay,"cost":due,"left":balance,"fee":fee})
	return rows
func forecast() -> int: return schedule().back().left
func pressure() -> Dictionary:
	if overdue():
		return {"level":3 if s.day>=s.deadline_cash-1 else 2,"label":"逾期 %d  ·  剩 %d 晚"%[overdue(),maxi(1,s.deadline_cash-s.day+1)]}
	var rows=schedule()
	for r in rows:
		if r.left<0:
			return {"level":2 if r.d<=weekday()+2 else 1,"label":"%d 日缺口  ¥ %d"%[r.d,-r.left]}
	var tonight=rows[0]
	return {"level":0,"label":"今晚扣款  ¥ %d"%tonight.cost}

func fund_buy(amount:int) -> bool:
	if amount<=0 or amount>s.money: return false
	s.fund+=amount
	s.cost_basis+=amount
	cash(-amount)
	log_item("申购晴湾成长基金 -%d 元"%amount)
	return true
func fund_exit() -> bool:
	if s.fund<=0: return false
	cash(s.fund)
	log_item("赎回基金 +%d 元，累计盈亏 %+d"%( [s.fund,s.fund-s.cost_basis] ))
	s.fund=0
	s.fund_floor=0
	s.cost_basis=0
	return true
func fund_close():
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed*997+s.day*37
	var pct=[-18,-9,-5,2,5,8,12,16][rng.randi_range(0,7)]
	s.fund_change=roundi(s.fund*pct/100.0)
	if s.fund>0:
		s.fund+=s.fund_change
		s.fund_floor=mini(s.fund_floor,s.fund)
		s.period.fund_delta+=s.fund_change
		log_item("基金净值变化 %+d 元"%s.fund_change)

func transfer(amount:int):
	if amount>s.money or -amount>s.deposit or amount==0: return
	s.deposit+=amount
	s.money-=amount
	s.deposit_floor=mini(s.deposit,s.deposit_floor)
	log_item(("转入储蓄 " if amount>0 else "取回储蓄 ")+str(absi(amount))+" 元")


func repay(amount:int):
	var budget=mini(amount,mini(s.money,repayable()))
	if budget<=0: return
	var before=s.debt
	var remaining=budget
	for key in ["arrears","misc_due","unpaid_interest"]:
		var value=mini(remaining,s[key])
		s[key]-=value
		remaining-=value
	if not s.arrears: s.rent_since=0
	var extra=maxi(0,remaining-s.late_principal)
	s.prepaid+=extra
	s.period.early+=extra
	s.late_principal=maxi(0,s.late_principal-remaining)
	s.debt-=remaining
	s.period.paid+=budget
	cash(-budget)
	if budget>remaining: log_item("生活账单及其他 -%d 元"%(budget-remaining))
	if remaining>0: log_item("归还本金 -%d 元"%remaining)
	if not overdue(): s.deadline_cash=0
	if before and not s.debt: unlock("free","还清创业债务")
	note="已支付 %d 元  ·  剩余本金 %d 元"%[budget,s.debt]

func unlock(key:String,label:String):
	if key in s.badges: return
	s.badges.append(key)
	s.points+=1
	log_item(label+" · 能力点 +1")


func settle_month():
	if weekday()==6: settle_bills()

func grace_days() -> int: return 2 if s.mode==2 else GRACE

func settle_bills():
	if s.billed_day>=s.day or s.closed>=month(): return
	s.billed_day=s.day
	var day=weekday()+1
	var payday=day==7
	var p=s.period
	var bill=scheduled(day)
	var fee=interest() if payday else 0
	var dividend=yield_due() if payday else 0
	var charge=chargeback(day)
	var missed=missed_job()
	var forfeited=escrow() if missed else 0
	fund_close()
	if payday:
		cash(accrued()+dividend)
		log_item("发薪 +%d 元，被动收入 +%d 元"%[accrued(),dividend])
		s.misc_due+=p.bridge
		s.unpaid_interest+=fee
	if missed:
		s.contract={}
		s.misc_due+=charge
		p.chargebacks+=charge
		s.contacts[2]=maxi(0,s.contacts[2]-1)
		s.rep=maxi(0,s.rep-10)
		log_item("大单逾期 · 损失垫款 %d，口碑 -10"%forfeited if forfeited else "委托超时 · 退回预付款 %d，口碑 -10"%charge)
	if bill[0] and s.arrears==0: s.rent_since=s.day
	s.arrears+=bill[0]
	s.misc_due+=bill[1]
	s.late_principal+=bill[2]
	s.prepaid+=bill[2]
	p.rent+=bill[0]
	if bill[0]: log_item(("旧约租金" if old_rent() else "日租单间")+"  应付 %d 元"%bill[0])
	p.living+=bill[1]
	p.principal+=bill[2]
	var paid=mini(s.money,overdue())
	repay(paid)
	# Only the newly missed instalment incurs a fee, once on the due date.
	var late=ceili(mini(bill[2],s.late_principal)*0.05)
	if late:
		s.unpaid_interest+=late
		p.late+=late
		log_item("本期本金未足额 · 罚息 %d 元"%late)
	if overdue()>0 and not s.deadline_cash: s.deadline_cash=s.day+grace_days()
	s.day_log="昨晚实扣 %d 元    余额 %d 元"%[paid,s.money]
	if charge: s.day_log="委托违约，退回 %d 元，口碑 -10"%charge
	if forfeited: s.day_log="大单逾期，损失垫款 %d 元，口碑 -10"%forfeited
	s.history.push_front({"day":s.day,"billed":bill[0]+bill[1]+bill[2]+fee+charge+late+(p.bridge if payday else 0),
		"paid":paid,"due":overdue(),"salary":accrued() if payday else 0,"end":s.money})
	if s.history.size()>14: s.history.pop_back()
	if not payday: return
	if not overdue() and gross(): unlock("first_pay","首个按时结清的发薪日")
	s.closed=month()
	var balance=surplus()
	s.surplus_streak=s.surplus_streak+1 if balance>0 and not overdue() and not s.legacy_cycle else 0
	s.last={"month":month(),"pay":s.base_pay,"bonus":s.perf_pay,"dividend":dividend,
		"rent":p.rent,"living":p.living,"fee":fee,"penalty":p.late,"principal":p.principal+p.early,
		"paid":p.paid,"due":overdue(),"end":s.money,"net":s.money-s.opening,"deadline":s.deadline_cash,
		"debt":s.debt,"deposit":s.deposit,"other":s.money-s.opening-gross()-dividend+p.paid,
		"received":accrued(),"advance":p.advance,"bridge":p.bridge,"previous":p.start_due,
		"chargebacks":p.chargebacks,"fund_delta":p.fund_delta,"surplus":balance,"streak":s.surplus_streak}
	s.fund_floor=s.fund
	s.deposit_floor=s.deposit
	s.opening=s.money
	s.base_pay=0
	s.perf_pay=0
	s.prepaid=0
	s.period=Accounts.period()
	s.period.start_due=overdue()
	s.period.opening_assets=s.deposit+s.cost_basis+escrow()+s.office.bond
	check_freedom(dividend)
	s.legacy_cycle=false
	s.unread=true
	log_item("月结 · "+("尚欠 %d 元"%overdue() if overdue() else "按期结清"))
