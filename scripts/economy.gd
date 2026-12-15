extends "res://scripts/content.gd"

# Opening cash, principal, housing, living costs, principal instalment.
const PLANS = [
	["普通",850,5000,1000,350,1000],
	["困难",450,9000,1150,420,1350],
	["极限",150,15000,1300,490,1650]]
const COMPANY_IDS = ["yunfan","xinghuo","yuanwan"]
const JOB_IDS = ["dev","design","finance"]
const ABILITIES = ["智力","情商","魅力","毅力","自律"]
const PERKS = ["工作绩效 +2","复盘口碑 +2","兼职报酬 +30","工作少耗 2 体力","睡眠恢复 +5 体力"]
const STEP = 600
const GRACE = 9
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
	if s.hour>=22 or s.result or s.pending>=0: return
	s.minute+=real_seconds*2.0*s.speed
	if s.minute>=60:
		s.hour+=int(s.minute/60.0)
		s.minute=fmod(s.minute,60.0)
	if s.hour>=22:
		s.hour=22
		s.minute=0.0

func fits(hours:int,until:int=22) -> bool:
	return s.hour*60+int(s.minute)+hours*60<=until*60

func salary() -> int: return FIRMS[s.firm][2]+s.level*STEP if s.firm>=0 else 0
func bonus_today() -> int: return 120+s.level*40
func accrued() -> int: return s.base_pay+s.perf_pay
func overdue() -> int: return s.arrears+s.unpaid_interest+s.late_principal
func outstanding() -> int: return s.debt+s.unpaid_interest+s.arrears
func homeless() -> bool: return s.arrears>0 and s.deadline_cash>0 and s.day>=s.deadline_cash-5
func expenses() -> int: return plan()[3]+plan()[4]
func interest() -> int: return ceili(s.debt*0.02)
func penalty_interest() -> int: return ceili(s.late_principal*0.05)
func instalment() -> int:
	return mini(s.debt-s.late_principal,maxi(0,plan()[5]-s.prepaid))
func forecast() -> int:
	return s.money+accrued()+yield_due()-expenses()-interest()-penalty_interest()-instalment()-overdue()
func yield_due() -> int: return floori(mini(s.deposit,s.deposit_floor)*0.01)

func transfer(amount:int):
	if amount>s.money or -amount>s.deposit or amount==0: return
	s.deposit+=amount
	s.money-=amount
	s.deposit_floor=mini(s.deposit,s.deposit_floor)
	log_item(("转入储蓄 " if amount>0 else "取回储蓄 ")+str(absi(amount))+" 元")

# Repay overdue bills first. Overdue principal is part of debt, never a second loan.
func repay(amount:int):
	var budget=mini(amount,s.money)
	if budget<=0: return
	var before=s.debt
	var rent=mini(budget,s.arrears)
	s.arrears-=rent
	budget-=rent
	var fee=mini(budget,s.unpaid_interest)
	s.unpaid_interest-=fee
	budget-=fee
	var principal=mini(budget,s.debt)
	s.prepaid+=maxi(0,principal-s.late_principal)
	s.late_principal=maxi(0,s.late_principal-principal)
	s.debt-=principal
	var total=rent+fee+principal
	cash(-total)
	if rent+fee>0: log_item("补缴账单与利息  -%d 元"%(rent+fee))
	if principal>0: log_item("归还本金  -%d 元"%principal)
	if not overdue(): s.deadline_cash=0
	if before and not s.debt:
		unlock("free","还清创业债务")
	note="已支付 %d 元  ·  剩余本金 %d 元"%[total,s.debt]

func unlock(key:String,label:String):
	if key in s.badges: return
	s.badges.append(key)
	s.points+=1
	log_item(label+" · 能力点 +1")

func settle_month():
	if weekday()!=6 or s.closed>=month(): return
	var rent=plan()[3]
	var living=plan()[4]
	var fee=interest()
	var late=penalty_interest()
	var principal=instalment()
	var dividend=yield_due()
	var previous=overdue()
	var income=accrued()+dividend
	var amount=expenses()+fee+late+principal
	var paid=mini(s.money+income,amount+previous)
	var pay=s.base_pay
	var performance=s.perf_pay
	s.closed=month()
	cash(income)
	log_item("月薪 +%d  绩效 +%d  利息 +%d"%[pay,performance,dividend])
	# Preserve all demands separately until the available cash has been allocated.
	s.arrears+=expenses()
	s.unpaid_interest+=fee+late
	s.late_principal+=principal
	repay(paid)
	if overdue()>0 and not s.deadline_cash: s.deadline_cash=s.day+GRACE
	if not overdue() and pay: unlock("first_pay","首个按时结清的发薪日")
	s.last={"month":month(),"pay":pay,"bonus":performance,"dividend":dividend,
		"rent":rent,"living":living,"fee":fee,"penalty":late,"principal":principal,"previous":previous,
		"paid":paid,"due":overdue(),"end":s.money,"net":s.money-s.opening,"deadline":s.deadline_cash,
		"debt":s.debt,"deposit":s.deposit,"other":s.money-s.opening-income+paid}
	s.deposit_floor=s.deposit
	s.opening=s.money
	s.base_pay=0
	s.perf_pay=0
	s.prepaid=0
	s.unread=true
	log_item("月结 · "+("尚欠 %d 元"%overdue() if overdue() else "按期结清"))
