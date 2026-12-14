extends "res://scripts/content.gd"

const RENT = 980
const DAILY = 55
const STATS = ["money","energy","mood","skill","rep","xp"]
const LABELS = ["现金","体力","心情","专业","口碑","绩效"]
var s: Dictionary
var note := ""
var notice := ""
var report := ""
var delta_text := ""

func _init(seed_value: int = 0):
	s = {"version":1, "day":1, "hour":8, "money":850, "energy":100, "mood":85, "firm":-1,
		"level":0, "xp":0, "skill":0, "rep":60, "done":0, "paid":false, "team":false,
		"studied":false, "nap":false, "side":false, "pending":-1, "event_today":false, "event_no":0,
		"quiz":0, "challenge":false, "result":"", "seed":seed_value if seed_value else randi_range(1,99999),
		"zone":"town", "income":0, "expense":0, "wages":0, "journal":[], "reviewed":false,
		"pos":Vector2(768,631), "upgrades":[], "won":false,
		"project_no":0, "deadline":0, "project_goal":0, "bonus":0, "penalty":0,
		"progress":0,"support":false,"completed":0,"cooldown":0}
	log_item("带着 850 元来到晴湾市")

func weekday() -> int: return (s.day-1)%7
func weekend() -> bool: return weekday()>=5
func firm() -> Array: return FIRMS[s.firm] if s.firm >= 0 else []
func title() -> String: return ROLES[s.level] if s.firm>=0 else "求职中"
func salary() -> int: return firm()[2]+s.level*85 if s.firm>=0 else 0
func target() -> int: return firm()[3] if s.firm>=0 else 0
func bill() -> int: return DAILY + (RENT if weekday()==6 else 0)
func due() -> bool: return s.firm>=0 and not weekend() and not s.paid
func qualifies() -> bool:
	if s.level>=GOALS.size() or s.firm<0: return false
	var g=GOALS[s.level]
	return s.xp>=g[0] and s.skill>=g[1] and s.rep>=g[2]
func log_item(item: String):
	s.journal.push_front("D%02d  %02d:00   "%[s.day,s.hour]+item)
	if s.journal.size()>48: s.journal.pop_back()
func cash(amount:int):
	s.money+=amount
	if amount>0: s.income+=amount
	else: s.expense-=amount
func join_company(id:int):
	if s.firm>=0 or id<0 or id>2 or s.hour>15: return
	s.firm=id
	log_item("入职"+firm()[0]+" · 实习生")
	note="入职成功！去工位完成今天的交付。"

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
	var comfort=4 if "chair" in s.upgrades else 0
	var focus=3 if s.mood>=75 else (-4 if s.mood<25 else 0)
	var work_name=firm()[6] if s.firm>=0 else "工作"
	match id:
		"regular": return [work_name,2,0,(-16 if creative else -20)+comfort,-5,2 if s.firm==0 else 1,0,13+focus]
		"quiz": return ["攻坚任务",2,0,(-23 if creative else -27)+comfort,-7,2,3,32+focus+(5 if s.firm==2 else 0)]
		"team": return ["和同事复盘",2,0,-12,5,2,8,8]
		"break": return ["茶水间小憩",1,0,18,9,0,0,0]
		"study": return ["在线进修",2,45,-16,-4,4+study_bonus,0,0]
		"meal": return ["做一顿晚餐",1,26,17,13,0,0,0]
		"rest": return ["躺在沙发上听歌",2,0,10,22,0,0,0]
		"coffee": return ["海盐拿铁",1,32,24,8,0,0,0]
		"cake": return ["草莓千层套餐",1,68,16,29,0,0,0]
		"side": return ["帮忙顶班",3,-120,-32,-8,0,0,0]
	return []

func reason(id:String) -> String:
	var a=action(id)
	if a.is_empty(): return "暂不可用"
	if id in ["regular","quiz","team"]:
		if s.firm<0: return "请先入职"
		if weekend(): return "周末休息，周一再来"
		if s.hour+int(a[1])>20: return "已过上班时间，20:00 截止"
		if id=="team" and s.team: return "今天已复盘"
		if id=="quiz" and s.challenge: return "今天已挑战"
		if s.mood<15: return "心情低于 15，先去放松一下"
	if id=="study" and s.studied: return "今天已进修"
	if id=="side" and s.side: return "今天已顶班"
	if id=="break" and s.nap: return "今天已小憩"
	if s.hour+a[1]>22: return "时间不足，22:00 结束一天"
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
		s.quiz+=1
		s.challenge=true
		if not succeeded:
			a[4]=-10
			a[5]=1
			a[6]=-5
			a[7]=4
	if id=="team": s.team=true
	if id=="study": s.studied=true
	if id=="break": s.nap=true
	if id=="side": s.side=true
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
			cash(salary())
			s.wages+=1
			s.rep=mini(100,s.rep+4)
			if s.firm==1: s.mood=mini(100,s.mood+10)
			notice="交付达标！日薪 +%d 元   口碑 +4"%salary()+("   心情 +10" if s.firm==1 else "")
			log_item("交付达标，日薪 +%d 元"%salary())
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
	if not qualifies() or s.pending>=0 or s.reviewed or weekend() or s.hour>=20: return
	s.level+=1
	s.xp=0
	s.hour+=1
	s.reviewed=true
	cash(s.level*180)
	log_item("晋升"+ROLES[s.level]+"  +%d 元"%(s.level*180))
	if s.level==4:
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
	if s.money<0: s.result="broke"
	elif s.rep<=0: s.result="fired"

func settle():
	if s.pending>=0 or s.result!="": return
	var missed=due()
	var loss=loss_tonight()
	if s.deadline==s.day:
		s.rep=maxi(0,s.rep-s.penalty)
		log_item("项目逾期，口碑 -%d"%s.penalty)
		close_project()
	if missed:
		s.rep=maxi(0,s.rep-25)
		log_item("未完成交付，口碑 -25")
	cash(-bill())
	log_item("生活费"+("与房租" if weekday()==6 else "")+"  -%d 元"%bill())
	report="第 %d 天   收入 %d 元   支出 %d 元   结余 %+d 元"%[s.day,s.income,s.expense,s.income-s.expense]
	note="未达标，扣除 %d 口碑"%loss if loss else ("交付已完成" if s.paid else "休整结束")
	check_end()
	if s.result!="": return
	var bed="bed" in s.upgrades
	var early=s.hour<=19
	s.energy=mini(100,s.energy+55+(15 if early else 0)+(20 if bed else 0))
	s.mood=mini(100,s.mood+10+(5 if early else 0)+(8 if bed else 0))
	s.day+=1
	s.hour=8
	for k in ["paid","team","studied","nap","side","event_today","challenge","reviewed","support"]: s[k]=false
	for k in ["done","income","expense"]: s[k]=0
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
