extends "res://scripts/side_jobs.gd"

# Activity slots and cash terms are derived from the day and save seed.
# Browsing, cancelling and reopening an offer never rolls it again.
const PEOPLE=["阿棠","沈老师","老同学阿泽"]
const CITY=["海风市集","音乐节","阵雨","球赛日","夜跑节","渡轮加班"]
const STREET_JOBS=["市集贴标","乐队搬场","雨天分拣","球场检票","夜跑补给站","渡轮清点"]
const JOB_PLACES=[City.MARKET,City.MARKET,City.DELIVERY,City.COURT,City.COURT,City.DELIVERY]
const JOB_NOTES=[
	"海风市集进来一车新货。阿棠要人给货箱贴价签，开市前得全部标好。",
	"乐队的音箱刚运到夜市。阿棠在找人把箱子搬进后台，演出前要腾出通道。",
	"雨天订单积压，跑单站需要人给包裹套防水袋，再按街区分拣。",
	"球赛马上开场。阿棠一个人看不过来，需要有人在入口验票。",
	"海边夜跑的补给点设在球场。阿棠要找人码好水瓶，跑者经过时递水。",
	"末班船临时加开。跑单站要把寄往码头的包裹点清，免得装漏。"]
var legacy_gig=false
const TOPICS=["帮独立书店整理库存","为音乐节准备售票页","排查漏单记录","为俱乐部制作赛程表","整理参赛名单","给码头更新时刻表"]
const TARGETS=["日报复盘","争取主讲","客户回访","跨组排期","紧急补位","带教新人"]

func city_name() -> String: return CITY[scene_index()]
func contract_advance() -> int: return 350
func price_for_task() -> int: return 300+50*s.contacts[2]+40*skill_rank("coding")+125*expert()
func stake() -> int: return int(salary()/2.0)
func premium_fee() -> int: return int(stake()*0.42)+s.contacts[2]*80
func opportunities() -> Array:
	var business="mentor"
	if s.firm>=0 and not weekend() and not s.handover: business="pitch"
	elif weekend() or s.contacts[1]>=2: business="workshop"
	var last="outing" if s.day%3==0 else "contract"
	if s.contract: last="finish" if s.contract.due<=s.day else "signed"
	return ["rush",business,last]

func activity_stop(id:String) -> int:
	match id:
		"rush","relief": return JOB_PLACES[scene_index()]
		"mentor": return City.CAFE
		"play","breeze": return City.COURT
		"workshop","read","club": return City.BOOKS
		"outing": return City.MARKET
		"pitch": return City.FIRM+s.firm if s.firm>=0 else -1
	return -1

func at_activity(id:String) -> bool:
	var stop=activity_stop(id)
	if id=="pitch": return s.firm>=0 and s.zone=="office"
	return stop<0 or City.at_place(s,stop)

func activity_trip(a:Dictionary) -> int:
	var stop=activity_stop(a.id)
	return City.quote(s,stop).walk if stop>=0 and not at_activity(a.id) else 0

func route_for_activity(a:Dictionary) -> bool:
	return activity_stop(a.id)>=0 and not at_activity(a.id) and not activity_block(a)

func activity(id:String) -> Dictionary:
	var idx=scene_index()
	var tier=s.level
	var network=s.contacts
	var cost=-60
	var key=id
	# title, story, duration, last finish, cash, energy, mood, skill, rep, performance, contact
	var row=[]
	match id:
		"rush","relief":
			key="rush"
			var end=[16,19,19,18,22,17][idx]
			var speed=2+idx%2
			var pay=20*speed+2*idx+network[0]*3
			row=[STREET_JOBS[idx],JOB_NOTES[idx],speed,end,pay,-17-idx*2,-3,0,0,0,0]
			if id=="relief": row=[STREET_JOBS[idx]+" · 替一小时",JOB_NOTES[idx],1,end,roundi(pay*0.45),-9,-1,0,0,0,-1]
		"pitch":
			row=[TARGETS[idx],"主管临时空出一个名额。需要先打卡，能攒晋升绩效，今天的交付还要自己完成。",2+idx%2,19,0,-19,1,1,4,27+tier*6+network[1]*5,1]
		"mentor":
			row=["模拟面试","沈老师愿意帮你改简历。关系越好，在公司争取汇报的绩效越高。",2,18,0,-9,6,3,4,0,1]
		"workshop":
			row=["行业交流会","跟沈老师去认识同行，顺便学习项目协作。",3,20,cost,-15,9,5,7,0,1]
		"contract":
			row=[TOPICS[idx],"阿泽先付 %d 元，明天花 3 小时收尾款 %d 元。失约退回预付，口碑 -10。"%[contract_advance(),price_for_task()],1,21,contract_advance(),-8,0,0,0,0,-1]
		"tender":
			key="contract"
			row=["加急大单 · "+TOPICS[idx],"先垫 %d 元，明天 13:00 前开工，花 5 小时和 45 体力。按时交付收回垫款，另赚 %d 元。违约损失全部垫款，口碑 -10。"%[stake(),premium_fee()],2,22,-stake(),-12,0,0,0,0,-1]
		"signed":
			if escrow(): row=["已垫资 %d 元"%escrow(),"明日 18 点前完成，预留 5 小时和 45 体力。",0,18,0,0,0,0,0,0,-1]
			else: row=["阿泽的委托已签收","明日 22 点前完成，预留 3 小时和 25 体力。",0,22,0,0,0,0,0,0,-1]
		"finish":
			if not s.contract: return {}
			if escrow(): row=["交付大单 · "+s.contract.title,"收回垫款 %d 元和报酬 %d 元。最晚 13 点开工，超时将失去垫款，口碑 -10。"%[escrow(),s.contract.balance-escrow()],5,18,s.contract.balance,-45,-6,5,8,30,2]
			else: row=["交付 · "+s.contract.title,"今天结清尾款，最晚 19 点开始。失约须退预付款，口碑 -10。",3,22,s.contract.balance,-25,-4,3,5,0,2]
		"outing":
			row=["老同学的夜宵局","阿泽愿意介绍客户。多认识些客户，下次委托的尾款会更高。",2,22,-50,8,25,0,2,0,2]
		"pickup","express","priority":
			var d=dispatch(id)
			key="delivery"
			row=[d.title,"请到滨海公园跑单站取货，每站签收后结账。",0,22,d.pay,-d.energy,0,0,0,0,0]
		"play":
			key="court"
			row=["三人篮球","阿泽约你组队。放松心情，也能多认识一个愿意介绍客户的朋友。",2,22,0,-14,34,0,1,0,2]
		"breeze":
			key="court"
			row=["海边吹风","去看台歇一会儿，吹着海风看看浪花。",1,22,0,16,13,0,0,0,-1]
		"read":
			key="books"
			row=["借阅专业书","在书屋免费自习，架构熟练度 +3。",2,22,0,-9,5,3,0,0,-1]
		"club":
			key="books"
			row=["沈老师的读书会","交流职场经验，提升协作熟练度 6 点。",2,21,-45,-9,11,2,5,0,1]
		"consult":
			row=["独立咨询","专业达到 20 后可独立接单。职级和人脉会提高报价。",4,22,580+tier*140+network[2]*80,-37,-6,3,3,0,2]
		_: return {}
	return {"id":id,"key":key,"name":row[0],"story":row[1],"hours":row[2],"until":row[3],
		"cash":row[4],"energy":row[5],"mood":row[6],"skill":row[7],"rep":row[8],"xp":row[9],"npc":row[10]}

func unavailable(a:Dictionary) -> String:
	var reason=activity_block(a)
	if reason: return reason
	if not legacy_gig and not at_activity(a.id): return "请到"+City.STOPS[activity_stop(a.id)][0]
	return ""

func activity_block(a:Dictionary) -> String:
	if a.is_empty(): return "暂不可用"
	if a.key=="delivery": return dispatch_block(dispatch(a.id))
	if s.stall: return "请先收摊"
	if s.courier: return "请先处理在途配送"
	if a.key in s.activities: return "今日已完成"
	if a.id=="signed": return "明天 13:00 前开工，预留 5 小时和 45 体力" if escrow() else "明日交付，留出 3 小时"
	if a.id=="tender" and (s.level<2 or not "contract" in opportunities()): return "升至第 3 级后可接大单"
	if a.id in ["rush","pitch","mentor","workshop","contract","finish","outing"] and a.id not in opportunities(): return "机会已结束"
	if a.id=="consult" and s.skill<20: return "专业达到 20 后解锁"
	if a.id=="pitch" and not s.clocked and at_activity(a.id): return "先去工位打卡"
	if a.id=="outing" and s.hour<18: return "18:00 开始，去夜市赴约"
	if not fits(a.hours,a.until): return "已过最晚开始时间"
	if s.energy+a.energy<0: return "体力不足，可去球场吹风"
	if s.money+a.cash<0: return "现金不足"
	return ""

func life_action(id:String) -> bool:
	if busy(): return false
	if id in Courier.IDS: return take_delivery(id)
	var a=activity(id)
	if unavailable(a): return false
	s.activities.append(a.key)
	spend_minutes(a.hours*60)
	cash(a.cash)
	for k in ["energy","mood","skill","rep","xp"]:
		s[k]=clampi(s[k]+a[k],0,100 if k in ["energy","mood","rep"] else 999999)
	if a.npc>=0: s.contacts[a.npc]=mini(3,s.contacts[a.npc]+1)
	if id=="contract":
		s.contract={"advance":contract_advance(),"balance":price_for_task(),"due":s.day+1,"title":a.name}
	elif id=="tender":
		s.contract={"advance":0,"stake":stake(),"balance":stake()+premium_fee(),"due":s.day+1,"title":TOPICS[scene_index()]}
	elif id=="finish": s.contract={}
	if id in ["club","workshop","pitch"]: learn("team",6)
	if id in ["read","finish"]: learn("architecture",3)
	if a.cash>0 and id!="contract": unlock("side","第一笔兼职收入")
	note=a.name+("   现金 %+d 元"%a.cash if a.cash else "")+("   绩效 +%d"%a.xp if a.xp else "")
	log_item(note)
	queue_encounter(a.key if a.key=="rush" else id)
	return true
