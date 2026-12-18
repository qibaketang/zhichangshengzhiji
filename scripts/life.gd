extends "res://scripts/advancement.gd"

# Activity slots and cash terms are derived from the day and save seed.
# Browsing, cancelling and reopening an offer never rolls it again.
const PEOPLE=["阿棠","沈老师","老同学阿泽"]
const CITY=["海风市集","音乐节","阵雨","球赛日","夜跑节","渡轮加班"]
const STREET_JOBS=["箱子贴标","乐队搬场","雨天急送","球场检票","夜跑补给站","码头清点"]
const TOPICS=["帮独立书店整理库存","为音乐节准备售票页","排查漏单记录","为俱乐部制作赛程表","整理参赛名单","给码头更新时刻表"]
const TARGETS=["日报复盘","争取主讲","客户回访","跨组排期","紧急补位","带教新人"]

func roll(salt:int,limit:int) -> int:
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed*12347+s.day*923+salt*79
	return rng.randi_range(0,limit-1)
func scene_index() -> int: return (s.seed+month()*3+s.day*5)%6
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

func activity(id:String) -> Dictionary:
	var idx=scene_index()
	var tier=s.level
	var network=s.contacts
	var cost=-60
	var key=id
	# title, story, duration, last finish, cash, energy, mood, skill, rep, performance, contact
	var row=[]
	match id:
		"rush":
			var end=[16,21,19,18,22,17][idx]
			var speed=2+idx%2
			row=[STREET_JOBS[idx],"阿棠急着找人帮忙。结清工钱后，她还会帮你招揽夜市客人。",speed,end,170+35*idx+network[0]*35,-17-idx*2,-3,0,0,0,0]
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
			row=["老同学的夜宵局","阿泽愿意介绍客户。每增加 1 级交情，下次委托尾款提高 50 元。",2,22,-50,8,25,0,2,0,2]
		"pickup":
			key="delivery"
			row=["街区短单","送两份餐到隔壁写字楼。收工快，剩下的时间还能去上课。",1,22,110+mini(5,s.delivery_count)*14,-11,-1,0,0,0,0]
		"express":
			key="delivery"
			row=["跨区配送","把一批货送到渡轮码头。雨天和渡轮加班时，站点加发 100 元。",3,22,335+mini(5,s.delivery_count)*30+(100 if idx in [2,5] else 0),-36,-5,0,0,0,0]
		"play":
			key="court"
			row=["三人篮球","阿泽约你组队。放松心情，也能多认识一个愿意介绍客户的朋友。",2,22,0,-14,34,0,1,0,2]
		"breeze":
			key="court"
			row=["海边吹风","在看台歇一会儿，吃点自带的零食。",1,22,0,16,13,0,0,0,-1]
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
	if a.is_empty(): return "暂不可用"
	if a.key in s.activities: return "今日已完成"
	if a.id=="signed": return "明天 13:00 前开工，预留 5 小时和 45 体力" if escrow() else "明日交付，留出 3 小时"
	if a.id=="tender" and (s.level<2 or not "contract" in opportunities()): return "升至第 3 级后可接大单"
	if a.id in ["rush","pitch","mentor","workshop","contract","finish","outing"] and a.id not in opportunities(): return "机会已结束"
	if a.id=="consult" and s.skill<20: return "专业达到 20 后解锁"
	if a.id=="pitch" and not s.clocked: return "先去公司打卡"
	if not fits(a.hours,a.until): return "今日已过最晚开工时间"
	if s.energy+a.energy<0: return "体力不足，可去球场吹风"
	if s.money+a.cash<0: return "现金不足"
	return ""

func life_action(id:String) -> bool:
	if s.pending>=0 or s.result or s.unread: return false
	var a=activity(id)
	if unavailable(a): return false
	s.activities.append(a.key)
	s.hour+=a.hours
	cash(a.cash)
	for k in ["energy","mood","skill","rep","xp"]:
		s[k]=clampi(s[k]+a[k],0,100 if k in ["energy","mood","rep"] else 999999)
	if a.npc>=0: s.contacts[a.npc]=mini(3,s.contacts[a.npc]+1)
	if a.key=="delivery": s.delivery_count+=1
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
	return true

# Evening stock must be bought up front. Demand is fixed per day, with visible bounds.
func demand(price:int) -> int:
	var demand_base=[23,35,14,32,28,22][scene_index()]
	return maxi(4,demand_base+s.contacts[0]*3+mini(5,s.sales)-(price-25))
func trading_block(stock:int) -> String:
	if "market" in s.activities: return "今天已收摊"
	if not fits(3): return "已过最晚开摊时间"
	if s.energy<24: return "体力不足"
	if s.money<stock*12: return "进货资金不足"
	return ""
func trade(stock:int,price:int) -> bool:
	if stock not in [12,24,40] or price not in [20,25,32] or trading_block(stock) or s.pending>=0 or s.result or s.unread: return false
	s.activities.append("market")
	if s.hour<17:
		s.hour=17
		s.minute=0.0
	s.hour+=3
	s.energy-=24
	var sold=mini(stock,maxi(0,demand(price)+roll(11,17)-8))
	var profit=sold*price-stock*12
	s.sales+=1
	cash(-stock*12)
	cash(sold*price)
	s.mood=clampi(s.mood+(8 if profit>=0 else -8),0,100)
	note="卖出 %d / %d 份   ·   盈亏 %+d 元"%[sold,stock,profit]
	if profit>0: unlock("side","第一笔经营收入")
	log_item("夜市 · "+note)
	return true
