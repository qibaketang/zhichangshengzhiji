extends "res://scripts/economy.gd"

const STATS = ["money","energy","mood","skill","rep","xp"]
const LABELS = ["现金","体力","心情","专业","口碑","绩效"]

func _init(seed_value: int = 0):
	s = {"version":2, "day":1, "hour":8, "money":850, "energy":100, "mood":85, "firm":-1,
		"level":0, "xp":0, "skill":0, "rep":60, "done":0, "paid":false, "team":false,
		"studied":false, "nap":false, "side":false, "pending":-1, "event_today":false, "event_no":0,
		"quiz":0, "challenge":false, "result":"", "seed":seed_value if seed_value else randi_range(1,99999),
		"zone":"town", "income":0, "expense":0, "wages":0, "journal":[], "reviewed":false,
		"pos":Vector2(768,631), "upgrades":[], "won":false,
		"project_no":0, "deadline":0, "project_goal":0, "bonus":0, "penalty":0,
		"progress":0,"support":false,"completed":0,"cooldown":0,
		"player":"林小满","gender":0,"mode":0,"abilities":[0,0,0,0,0],"points":5,
		"growth":0,"rank":1,"badges":[],"company":"","job":"","clocked":false,"trial":false,
		"attended":false,"minute":0.0,"speed":1,"closed":0,"unread":false,"last":{},
		"base_pay":0,"perf_pay":0,"opening":850,"debt":5000,"prepaid":0,"arrears":0,
		"unpaid_interest":0,"late_principal":0,"deadline_cash":0,"deposit":0,"deposit_floor":0,
		"teamwork":0,"dismissed":0,"attempts":0,"challenge_score":0,"sprint":false}

	configure(0)

func configure(mode:int):
	s.mode=mode
	s.money=plan()[1]
	s.opening=s.money
	s.debt=plan()[2]
	s.journal.clear()
	log_item("晴湾新生活 · 现金 %d  负债 %d"%[s.money,s.debt])

func load_state(state:Dictionary) -> bool:
	var version=state.get("version",0)
	if version not in [1,2] or not state.has_all(["day","hour","zone","pos","firm","level","money","journal","pending","result","won"]): return false
	if state.zone not in ["town","office","home"] or state.firm not in [-1,0,1,2] or state.level not in range(5): return false
	if state.pending not in range(-1,EVENTS.size()) or (state.firm<0 and state.zone=="office"): return false
	if state.result not in ["","broke","fired","win"] or not state.pos is Vector2: return false
	if version==2:
		if not state.has_all(s.keys()) or state.mode not in range(3) or state.abilities.size()!=5: return false
		if state.company!="":
			var id=COMPANY_IDS.find(state.company)
			if id<0 or state.job!=JOB_IDS[id]: return false
			state.firm=id
		elif state.firm!=-1: return false
		s=state
		return true
	# Old saves already received daily pay. Only accrue from their next unpaid shift.
	s.merge(state,true)
	s.version=2
	s.debt=0
	s.closed=month()-1
	s.opening=s.money
	if s.firm>=0:
		s.company=COMPANY_IDS[s.firm]
		s.job=JOB_IDS[s.firm]
		s.clocked=true
		s.attended=s.paid
	if s.firm>=0 and (s.wages>0 or s.level>0): s.badges.append("trial")
	for n in s.level: s.badges.append("promotion"+str(n+1))
	if s.won: s.badges.append("partner")
	if s.result=="fired":
		s.result=""
		dismiss()
	log_item("继承旧旅程 · 免除创业债务")
	return true

func firm() -> Array: return FIRMS[s.firm] if s.firm >= 0 else []
func title() -> String: return ROLES[s.level] if s.firm>=0 else "求职中"
func target() -> int: return firm()[3] if s.firm>=0 else 0
func due() -> bool: return s.firm>=0 and not weekend() and not s.paid
func qualifies() -> bool:
	if s.level>=GOALS.size() or s.firm<0 or s.trial: return false
	var g=GOALS[s.level]
	return s.xp>=g[0] and s.skill>=g[1] and s.rep>=g[2]

func join_company(id:int):
	if s.firm>=0 or id<0 or id>2 or s.hour>=16: return
	s.firm=id
	s.company=COMPANY_IDS[id]
	s.job=JOB_IDS[id]
	s.trial=true
	s.rep=maxi(s.rep,60)
	s.clocked=false
	log_item("入职"+firm()[0]+" · 实习生")
	note="录用成功！去我的工位打卡，首次达标即可转正。"

func punch():
	if not due() or s.clocked or not fits(2,20): return
	s.clocked=true
	var late=s.hour>=11
	if late: s.rep=maxi(0,s.rep-5)
	note="迟到，口碑 -5" if late else "打卡成功"
	log_item(note)
	check_end()

func dismiss():
	if s.firm<0: return
	if s.deadline: close_project()
	s.firm=-1
	s.company=""
	s.job=""
	s.level=0
	s.xp=0
	s.rep=0
	s.clocked=false
	s.trial=false
	s.dismissed+=1
	s.zone="town"
	s.pos=Vector2(768,631)
	note="已被辞退，已赚工资保留。可重新求职。"
	log_item(note)

func grow(points:int):
	s.growth+=points
	while s.growth>=s.rank*40:
		s.growth-=s.rank*40
		s.rank+=1
		s.points+=2
		log_item("人物升到 Lv.%d · 能力点 +2"%s.rank)

func task() -> Array: return TASKS[s.firm][(s.quiz+s.seed)%TASKS[s.firm].size()]
func correct() -> int: return ((s.quiz+1)*17 + s.quiz*s.quiz*7 + s.seed + s.day*5 + s.level)%3
func answer(i:int) -> String: return task()[2+(i-correct()+3)%3]
func event() -> Array: return EVENTS[s.pending]
func effects(a:Array) -> String:
	var parts=[]
	for i in 6:
		if a[i+1]!=0: parts.append(LABELS[i]+("%+d"%a[i+1]))
	return "  ".join(parts)

# label, duration, cost, energy, mood, skill, reputation, performance
func action(id:String) -> Array:
	var creative=s.firm==1
	var study_bonus=2 if "desk" in s.upgrades else 0
	var comfort=(4 if "chair" in s.upgrades else 0)+mini(12,s.abilities[3]*2)
	var focus=(3 if s.mood>=75 else (-4 if s.mood<25 else 0))+s.abilities[0]*2
	var work_name=firm()[6] if s.firm>=0 else "工作"
	match id:
		"regular": return [work_name,2,0,(-16 if creative else -20)+comfort,-5,2 if s.firm==0 else 1,0,13+focus]
		"quiz": return ["攻坚任务",2,0,(-23 if creative else -27)+comfort,-7,2,3,32+focus+(5 if s.firm==2 else 0)]
		"team": return ["和同事复盘",2,0,-12,5,2,8+s.abilities[1]*2,8]
		"break": return ["茶水间小憩",1,0,18,9,0,0,0]
		"study": return ["在线进修",2,45,-16,-4,4+study_bonus,0,0]
		"meal": return ["做一顿晚餐",1,26,17,13,0,0,0]
		"rest": return ["躺在沙发上听歌",2,0,10,22,0,0,0]
		"coffee": return ["海盐拿铁",1,32,24,8,0,0,0]
		"cake": return ["草莓千层套餐",1,68,16,29,0,0,0]
		"side": return ["咖啡馆顶班",3,-260-s.abilities[2]*30,-32,-8,0,0,0]
		"freelance": return ["远程接单",3,-430-s.abilities[2]*30,-28,-6,2,0,0]
	return []

func reason(id:String) -> String:
	var a=action(id)
	if a.is_empty(): return "暂不可用"
	if id in ["regular","quiz","team"]:
		if s.firm<0: return "请先入职"
		if weekend(): return "周末休息，周一再来"
		if not s.clocked: return "请先在工位打卡"
		if not fits(a[1],20): return "已过上班时间，20:00 截止"
		if id=="team" and s.team: return "今天已复盘"
		if id=="quiz" and s.challenge: return "今天已挑战"
		if s.mood<15: return "心情低于 15，先去放松一下"
	if id=="study" and s.studied: return "今天已进修"
	if id=="freelance" and s.skill<8: return "专业达到 8 解锁高薪接单"
	if id in ["side","freelance"] and s.side: return "今天已做过兼职"
	if id=="break" and s.nap: return "今天已小憩"
	if not fits(a[1]): return "时间不足，22:00 结束一天"
	if s.energy+a[3]<0: return "体力不足，先休息或用餐"
	if s.money<a[2]: return "现金不足"
	return ""

func apply_stats(a:Array):
	cash(a[1])
	for i in range(1,6):
		var k=STATS[i]
		s[k]=clampi(s[k]+a[i+1],0,100 if i in [1,2,4] else 999999)

func perform(id:String, choice:int=-1):
	if reason(id)!="" or s.pending>=0 or s.result!="": return
	var a=action(id)
	var desc=""
	var succeeded=true
	if id=="quiz":
		if choice<0 or choice>2: return
		succeeded=choice==correct()
		desc=task()[5]
		a[0]=task()[0]
		if s.sprint:
			succeeded=s.challenge_score>=6
			desc="已正确核对 %d 个编号。"%s.challenge_score+("快速交付，额外获得 15 点绩效。" if succeeded else "至少核对 6 个，且失误少于 3 次才能通过。")
			a[0]="限时核对"
			a[7]+=15
		s.quiz+=1
		s.challenge=true
		if not succeeded:
			a[4]=-10
			a[5]=1
			a[6]=-5
			a[7]=4
	if id=="team":
		s.team=true
		s.teamwork+=1
	if id=="study": s.studied=true
	if id=="break": s.nap=true
	if id in ["side","freelance"]:
		s.side=true
		unlock("side","第一笔兼职收入")
	if id in ["quiz","regular","study","team","freelance"]: grow(10)
	if id in ["quiz","regular"] and not s.attended:
		s.attended=true
		s.base_pay+=int(salary()/5.0)
		log_item("出勤 · 应发底薪 +%d 元"%int(salary()/5.0))
	s.hour+=a[1]
	var effect=[a[0],-a[2],a[3],a[4],a[5],a[6],a[7]]
	apply_stats(effect)
	delta_text=effects(effect)
	log_item(a[0]+(" · 未通过" if not succeeded else "")+("  %+d 元"%effect[1] if effect[1] else ""))
	note=a[0]+"   "+delta_text
	notice=""
	if id in ["regular","quiz"] and succeeded:
		s.done+=2 if id=="quiz" else 1
		if due() and s.done>=target():
			s.paid=true
			s.perf_pay+=bonus_today()
			s.wages+=1
			s.rep=mini(100,s.rep+4)
			if s.firm==1: s.mood=mini(100,s.mood+10)
			notice="今日达标！本月应发 %d 元   口碑 +4"%accrued()
			log_item("交付达标 · 应发奖金 +%d 元"%bonus_today())
			if s.trial:
				s.trial=false
				unlock("trial","试用通过")
				notice="转正成功！本月应发 %d 元，已开放晋升。"%accrued()
			note=notice
	if succeeded and id in ["regular","quiz","team"] and s.deadline:
		progress_project(2 if id=="quiz" else 1)
		if notice: note=notice
	if id=="quiz":
		report=desc
		note="攻坚成功" if succeeded else "未通过 · 本次没有交付"
	if not s.event_today and s.hour>=12+(s.day+s.seed)%4 and s.hour<22:
		s.event_today=true
		if not weekend() and s.firm>=0 and (s.day+s.seed)%3!=0:
			s.pending=2*((s.event_no+s.seed)%5)
		else:
			s.pending=2*((s.event_no+s.seed)%5)+1
		s.event_no+=1

func respond(index:int):
	if s.pending<0 or index<0 or index>1: return
	var e=event()
	var a=e[2+index]
	if s.money+a[1]<0: return
	apply_stats(a)
	log_item(e[0]+" · "+a[0])
	note=effects(a)
	s.pending=-1
	check_end()

func promote():
	if not qualifies() or s.pending>=0 or s.reviewed or weekend() or not fits(1,20): return
	s.level+=1
	s.xp=0
	s.hour+=1
	s.reviewed=true
	cash(s.level*180)
	log_item("晋升"+ROLES[s.level]+"  +%d 元"%(s.level*180))
	unlock("promotion"+str(s.level),"新工牌 · "+title())
	if s.level==4:
		unlock("partner","职场王者")
		s.won=true
		s.result="win"

const UPGRADES=[
	["chair","人体工学椅",460,"常规工作和攻坚少消耗 4 点体力"],
	["desk","双屏学习桌",520,"每次进修额外获得 2 点专业"],
	["bed","舒眠床垫",680,"每晚额外恢复 20 体力和 8 心情"]
]
func buy(i:int):
	var item=UPGRADES[i]
	if item[0] in s.upgrades or s.money<item[2]: return
	s.upgrades.append(item[0])
	cash(-item[2])
	log_item(item[1]+"  -%d 元"%item[2])
	note="已购入"+item[1]

func check_end():
	if s.rep<=0 and s.firm>=0: dismiss()

func settle():
	if s.pending>=0 or s.result!="" or s.unread: return
	var missed=due()
	var loss=loss_tonight()
	var previous=s.dismissed
	if s.deadline==s.day:
		s.rep=maxi(0,s.rep-s.penalty)
		log_item("项目逾期，口碑 -%d"%s.penalty)
		close_project()
	if missed:
		s.rep=maxi(0,s.rep-25)
		log_item("未完成交付，口碑 -25")
	check_end()
	settle_month()
	report="第 %d 天   收入 %d 元   支出 %d 元   结余 %+d 元"%[s.day,s.income,s.expense,s.income-s.expense]
	note="未达标，扣除 %d 口碑"%loss if loss else ("交付已完成" if s.paid else "休整结束")
	if previous!=s.dismissed: note="口碑归零，已被辞退。已赚的工资保留，可重新求职。"
	if s.deadline_cash and s.day>=s.deadline_cash and overdue()>0:
		s.result="broke"
		return
	var bed="bed" in s.upgrades and not homeless()
	var early=s.hour<=19
	s.energy=mini(100,s.energy+(35 if homeless() else 55)+(15 if early else 0)+(20 if bed else 0)+s.abilities[4]*5)
	s.mood=mini(100,s.mood+10+(5 if early else 0)+(8 if bed else 0))
	s.day+=1
	s.hour=8
	s.minute=0.0
	notice=""
	for k in ["paid","team","studied","nap","side","event_today","challenge","reviewed","support","clocked","attended","sprint"]: s[k]=false
	for k in ["done","income","expense","challenge_score"]: s[k]=0
	s.zone="town"
	s.pos=Vector2(768,631)

# A contract occupies three working days and may span a weekend.
const PROJECTS=[
	["海湾公交到站小程序","图书馆预约系统","海岛民宿订房平台","港口货运调度台"],
	["晴湾音乐节主视觉","老街咖啡包装改版","滨海书展导览图","渡轮纪念票设计"],
	["港口扩建预算案","夜市摊位收益预测","海景酒店季报","新航线成本测算"]]
func project_name() -> String:
	return PROJECTS[s.firm][(s.project_no+s.firm)%4]
func project_due() -> int:
	var d=s.day
	var n=0
	while n<3:
		if (d-1)%7<5:n+=1
		if n<3:d+=1
	return d
func project_reason() -> String:
	if s.firm<0 or s.level<1: return "晋升专员后可接项目"
	if weekend() or s.hour>=20:return "请在工作日 20:00 前办理"
	if s.deadline:
		if s.support:return "今天已请过外援"
		if s.money<160:return "现金不足 160 元"
	elif s.day<=s.cooldown:return "第 %d 天开放新委托"%(s.cooldown+1)
	return ""
func take_project(risk:bool):
	if project_reason() or s.deadline:return
	s.deadline=project_due()
	s.project_goal=13 if risk else 9
	s.progress=0
	s.bonus=750 if risk else 320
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
	s.xp+=xp
	cash(s.bonus)
	s.rep=mini(100,s.rep+6)
	notice="项目验收！奖金 +%d 元   绩效 +%d   口碑 +6"%[s.bonus,xp]
	log_item(project_name()+"验收  +%d 元"%s.bonus)
	s.completed+=1
	close_project()
func close_project():
	s.cooldown=maxi(s.day,s.deadline)
	s.deadline=0
	s.project_no+=1
func loss_tonight() -> int:
	return (25 if due() else 0)+(s.penalty if s.deadline==s.day else 0)
func project_brief() -> String:
	if s.deadline: return "项目 %d/%d  ·  第 %d 天截止"%[s.progress,s.project_goal,s.deadline]
	return "项目委托  ·  已完成 %d 项"%s.completed
