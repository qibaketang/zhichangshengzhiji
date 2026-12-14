extends SceneTree
# 检查 GDD 的 W01 至 W09 规则分支，不打开主场景或存档。
const Career=preload("res://scripts/career.gd")
var failed=0
func verify(condition,brief):
	if not condition:
		printerr("FAIL: ",brief)
		failed+=1
func _initialize():
	# 各列依次为编号、家具索引、周六顶班、周五晋升、周日余额。
	for row in [["W01",-1,false,false,460],["W02",0,false,false,0],["W03",1,false,false,-60],["W04",1,true,false,60],["W05",1,false,true,120]]:
		var r=Career.new(1)
		r.join_company(1)
		for d in range(1,8):
			if d<=5:
				for i in 2:
					verify(r.reason("regular")=="",row[0])
					r.perform("regular")
					if r.s.pending>=0:
						verify(r.event()[0]=="临时的舞台" and d==3,row[0])
						r.respond(1)
			if d==5:
				verify([r.s.money,r.s.hour,r.s.energy,r.s.mood,r.s.skill,r.s.rep,r.s.xp]==[1605,12,68,100,11,80,160],"Friday")
				if row[1]>=0:r.buy(row[1])
				if row[3]:r.promote()
			if d==6 and row[2]:r.perform("side")
			r.settle()
		verify(r.s.money==row[4],row[0])
		verify((r.s.result=="broke")==(row[4]<0),row[0])
		print(row[0]," balance=", r.s.money, " day=",r.s.day, " role=", r.title(), " result=", r.s.result)
	var f=Career.new(8)
	f.s.hour=15
	f.join_company(2)
	for i in 2:
		f.perform("regular")
		if f.s.pending>=0:f.respond(1)
	verify(f.s.done==2 and f.s.hour==19 and f.reason("regular")!="" and f.due(),"W06")
	var t=Career.new(1)
	t.join_company(0)
	t.perform("quiz",(t.correct()+1)%3)
	for i in 2:
		t.perform("regular")
		if t.s.pending>=0:t.respond(1)
	verify(t.s.wages==1 and t.s.done==2 and t.s.challenge,"W07")
	t.s.day=5
	t.s.level=1
	t.take_project(true)
	t.s.day=6
	verify(t.s.deadline==9 and t.project_reason()!="","W09")
	t.s.day=9
	t.s.rep=49
	t.s.paid=false
	verify(t.loss_tonight()==49,"W08")
	t.settle()
	verify(t.s.result=="fired","W08")
	print("Scenario checks W01-W09 failures: ",failed)
	quit(failed)
