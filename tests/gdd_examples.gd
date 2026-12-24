extends SceneTree
# 第一个月的财务与存档边界。v0.1 日薪示例随原版标签保存。
const Career=preload("res://scripts/career.gd")
var failed=0
func verify(condition,brief):
	if not condition:
		printerr("FAIL: ",brief)
		failed+=1
func _initialize():
	var r=Career.new(1)
	for mode in 3:
		r.configure(mode)
		verify(r.s.money==r.plan()[1] and r.s.debt==r.plan()[2],"opening")
		verify(-r.forecast()+r.s.money==r.daily_rate()*7+r.plan()[4]+r.instalment()+ceili((r.s.debt-r.instalment())*0.02),"first bills")
	r=Career.new(1)
	r.advance(90)
	verify(r.s.hour==9 and r.s.minute==0,"90 seconds")
	r.s.speed=4
	r.advance(45)
	verify(r.s.hour==11,"4x")
	r.s.speed=0
	r.advance(60)
	verify(r.s.hour==11,"pause")
	r.s.speed=1
	r.s.minute=1
	r.s.hour=18
	verify(not r.fits(2,20),"18:01 is late")
	r.advance(600)
	verify(r.time_label()=="24:00","clamp at 24")
	for due in [0,200,-1800]:
		r=Career.new(1)
		r.s.day=7
		r.s.base_pay=718-due
		verify(r.forecast()==-due,"forecast")
		r.settle()
		verify(r.s.money==maxi(0,-due) and r.overdue()==maxi(0,due)+ceili(maxi(0,due)*0.05),"boundary")
		verify(r.s.debt==4250+maxi(0,due) and r.s.closed==1,"principal no duplication")
		verify(r.s.day==8 and r.s.unread,"unread next month")
		var snapshot=r.s.duplicate(true)
		r.settle()
		r.settle_month()
		verify(snapshot==r.s,"month cannot double settle")
		var reloaded=Career.new()
		verify(reloaded.load_state(snapshot),"reload after month")
		reloaded.settle()
		verify(reloaded.s==r.s,"reload cannot double settle")
		if due==200:
			verify(r.penalty_interest()==10,"overdue interest")
			r.s.unread=false
			r.cash(204)
			r.perform("side")
			r.repay(210)
			verify(r.s.money==50 and r.s.debt==4250 and not r.s.deadline_cash,"bridge a 200 gap")
			verify(r.instalment()==750,"late payment is not a prepayment")
	r=Career.new(10)
	r.repay(200)
	verify(r.interest()==96 and r.instalment()==550 and r.s.money==220,"prepay")
	r.cash(5000)
	r.repay(99999)
	verify(not r.s.debt and not r.instalment() and not r.interest() and r.s.money==420,"early payoff")
	r.transfer(400)
	verify(r.yield_due()==0,"no immediate interest")
	r.s.day=7
	r.cash(2000)
	r.settle()
	verify(r.yield_due()==4,"interest next month")
	r.transfer(-400)
	verify(not r.yield_due() and not r.s.deposit,"withdrawal")
	r=Career.new(1)
	r.s.day=7
	r.s.money=20
	r.settle()
	verify(not r.s.result and r.overdue()==1156 and r.s.arrears==58,"rent crisis")
	r.s.unread=false
	for day in 1: r.settle()
	verify(r.homeless(),"housing unavailable")
	r.cash(136)
	r.repay(136)
	verify(not r.homeless() and r.overdue()==1128,"rent restored")
	r=Career.new(1)
	r.join_company(0)
	r.punch()
	r.perform("regular")
	r.s.skill=14
	r.s.money=908
	r.buy(0)
	r.s.rep=0
	r.check_end()
	verify(r.s.firm==-1 and r.accrued()==730 and r.s.upgrades.size()==1 and r.s.skill==14,"dismissal")
	r.settle()
	r.join_company(2)
	r.punch()
	r.perform("regular")
	verify(r.accrued()==1690 and r.s.money==340,"re-employment and partial wage")
	var state=r.s.duplicate(true)
	state.version=1
	state.pending=3
	state.day=5
	state.deadline=9
	state.progress=4
	state.zone="office"
	state.level=1
	state.erase("debt")
	r=Career.new()
	verify(r.load_state(state) and r.s.debt==0 and r.s.money==340 and r.s.company=="yuanwan","legacy balances")
	verify(r.s.pending==3 and r.s.deadline==9 and r.s.progress==4,"legacy event and project")
	state.version=9
	verify(not r.load_state(state),"reject future version")
	print("MONTH FAILURES ",failed)
	quit(failed)
