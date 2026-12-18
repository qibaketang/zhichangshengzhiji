extends "res://scripts/economy.gd"

const Team=preload("res://scripts/data/team.gd")
func coworker(i:int) -> String: return Team.STAFF[s.firm][i][0]
func trust(i:int) -> int: return s.office.bonds[s.firm][i]

func firm() -> Array: return FIRMS[s.firm] if s.firm>=0 else []
func target() -> int: return firm()[3] if s.firm>=0 else 0
func dev() -> bool: return s.job=="dev"
func title() -> String:
	return Professions.role(s.level,s.track,s.job) if s.firm>=0 else "求职中"
func final_level() -> int: return 7 if dev() else 4
func studio() -> bool: return dev() and s.level>=3
func skill_rank(id:String) -> int: return Professions.skill_level(s.skills[id])
func depth() -> int: return maxi(0,s.level-3) if dev() else 0
func team_size() -> int: return [0,2,4,7,12][depth()] if s.track=="lead" else 0
func expert() -> int: return depth() if s.track=="expert" else 0
func aid() -> int: return 1+int(depth()/3.0) if team_size() and not s.team_help else 0
func targets() -> Array:
	var goal=Professions.DEV_GOALS[mini(6,s.level)].duplicate() if dev() else Professions.GOALS[mini(3,s.level)]+[0]
	if s.rival_win: goal[0]=ceili(goal[0]*0.75)
	if s.office.referral: goal[0]=maxi(1,goal[0]-20)
	return goal
func next_role() -> String:
	if s.firm<0: return "先找一份工作"
	if s.level==final_level(): return "已达最高职级"
	return Professions.role(s.level+1,s.track,s.job)

func learn(id:String,amount:int):
	var prior=skill_rank(id)
	s.skills[id]=mini(Professions.THRESHOLDS.back(),s.skills[id]+amount)
	if skill_rank(id)>prior:
		log_item(Professions.LABELS[Professions.SKILLS.find(id)]+"技能升到 Lv.%d"%skill_rank(id))

func train(index:int) -> bool:
	if s.trained or not fits(2) or s.money<60 or s.energy<12 or index not in range(3): return false
	var key=Professions.SKILLS[index]
	if skill_rank(key)>=5: return false
	s.trained=true
	s.hour+=2
	s.energy-=12
	cash(-60)
	s.skill+=2
	learn(key,10)
	note=Professions.COURSES[index]+" · 熟练度 +10   专业 +2"
	log_item(note+"  -60 元")
	return true

func branch_skill(track:String) -> String:
	return "architecture" if track=="expert" else "team"
func ready_for(track:String) -> bool:
	if not (dev() and s.level>=3): return true
	return Professions.PATHS.has(track) and skill_rank(branch_skill(track))>=targets()[3]
func qualifies() -> bool:
	if s.firm<0 or s.trial or s.level>=final_level(): return false
	var g=targets()
	if s.xp<g[0] or s.skill<g[1] or s.rep<g[2]: return false
	if dev() and s.level==3: return ready_for("expert") or ready_for("lead")
	return ready_for(s.track)

func review_block() -> String:
	if s.level>=final_level(): return "已达最高职级"
	if s.reviewed: return "今天已办理晋升或转线"
	if s.trial: return "交付达标一次，先通过试用期"
	if weekend() or not fits(1,20): return "工作日 20:00 前完成申请"
	if not qualifies(): return "尚未满足要求，点击下方查看晋升条件"
	return ""

func raise_amount() -> int:
	if s.level>=final_level(): return 0
	return Professions.bump(s.level+1,s.job)-Professions.bump(s.level,s.job)

func record_ending():
	var key="legend" if s.track=="expert" else "partner"
	if key in s.badges: return
	s.last_ending=key
	s.result="win"
	s.won=true
	unlock(key,"行业传奇" if key=="legend" else "职场王者")

func offer_active() -> bool:
	return dev() and not s.headhunt.is_empty() and (s.day<s.headhunt.until or (s.day==s.headhunt.until and s.hour<16))

func promote(track:String=""):
	if s.pending>=0 or s.result or review_block(): return
	if dev() and s.level==3:
		if not ready_for(track): return
		s.track=track
	s.level+=1
	s.office.referral=false
	s.rival_win=false
	s.rival_day=0
	s.spotlight=0
	s.xp=0
	s.hour+=1
	s.reviewed=true
	cash(s.level*180)
	log_item("晋升"+title()+"  +%d 元"%(s.level*180))
	unlock("promotion"+str(s.level),"新工牌 · "+title())
	if s.level==final_level():
		record_ending()
	elif dev() and s.level in [1,3,5] and not s.level in s.headhunted:
		var other=(s.firm+1+(s.seed+s.day)%2)%3
		if offer_active() and s.headhunt.get("client",false): other=COMPANY_IDS.find(s.headhunt.company)
		s.headhunt={"company":COMPANY_IDS[other],"until":s.day+4}
		s.headhunted.append(s.level)
		log_item("猎头来信 · "+FIRMS[other][0]+" 邀你加入")
	if dev() and s.level in [1,4] and not s.rival_day:
		s.rival_day=s.day+1
		while (s.rival_day-1)%7>=5: s.rival_day+=1
		s.rival_win=false
		s.spotlight=s.rival_day+1
		while (s.spotlight-1)%7>=5: s.spotlight+=1
		log_item("两日交付赛开赛在即 · 对手 "+coworker(2))

func other_track() -> String: return "lead" if s.track=="expert" else "expert"
func switch_block() -> String:
	if not dev() or not s.track: return "职级达到 5 级后开放"
	if s.last_switch==month(): return "本月已转过一次"
	if s.reviewed or s.trial: return "需转正且今天未晋升"
	if weekend() or not fits(2,20): return "请在工作日 18:00 前办理"
	var need=s.level-3
	if skill_rank(branch_skill(other_track()))<need:
		return "需要"+("协作" if s.track=="expert" else "架构")+" Lv.%d"%need
	return ""
func switch_track() -> bool:
	if switch_block() or s.pending>=0 or s.result: return false
	s.track=other_track()
	s.reviewed=true
	s.last_switch=month()
	s.hour+=2
	log_item("转线成功 · "+title())
	if s.level==final_level(): record_ending()
	return true

func candidate_level(job:String) -> int:
	if job!="dev": return 0
	return s.level if dev() else s.resume_level
func candidate_track(job:String) -> String:
	if job!="dev": return ""
	return s.track if dev() else s.resume_track
func is_invitation(index:int,job:String) -> bool:
	return job=="dev" and offer_active() and s.headhunt.company==COMPANY_IDS[index]
func package_pay(index:int,job:String) -> int:
	var base=FIRMS[index][2]+Professions.bump(candidate_level(job),job)
	if is_invitation(index,job): return maxi(base+800,salary()+1000)
	return base
func sign_block(index:int,job:String) -> String:
	if not Companies.available(index,job): return "暂无该职位"
	if s.firm==index and s.job==job: return "正在此岗位任职"
	if s.deadline: return "请先结束手中的项目"
	if s.shifted: return "今日已办理转职，明天再来"
	if s.hour>=16: return "16:00 停止面试，明天再来"
	return ""

func remember_role():
	s.office.merge({"referral":false,"assistant":false,"follow":"","tomorrow":0,"recent":""},true)
	if dev():
		s.resume_level=s.level
		s.resume_track=s.track
		s.resume_xp=s.xp
	s.headhunt={}
	s.track=""
	s.premium=0
	s.rival_day=0
	s.spotlight=0
	s.rival_win=false
	s.clocked=false
	s.handover=s.attended or s.paid

func resign() -> bool:
	if s.firm<0 or s.deadline or s.shifted or s.pending>=0 or s.result: return false
	if s.zone=="office": City.doorstep(s,City.FIRM+s.firm)
	remember_role()
	s.firm=-1
	s.company=""
	s.job=""
	s.level=0
	s.xp=0
	s.trial=false
	note="已离职，工资与技能保留。可重新投递。"
	log_item(note)
	return true

func join_company(id:int,job:String="") -> bool:
	if id not in range(3) or s.pending>=0 or s.result: return false
	if job=="": job=JOB_IDS[id]
	if sign_block(id,job): return false
	var invite=is_invitation(id,job)
	var base=package_pay(id,job)
	var changing=s.firm>=0
	remember_role()
	s.firm=id
	s.company=COMPANY_IDS[id]
	s.job=job
	s.level=s.resume_level if dev() else 0
	s.track=s.resume_track if dev() else ""
	s.xp=s.resume_xp if dev() else 0
	s.trial=not invite
	s.premium=base-FIRMS[id][2]-Professions.bump(s.level,s.job)
	s.rep=maxi(s.rep,60)
	s.shifted=changing or s.handover
	log_item("入职"+firm()[0]+" · "+title())
	if s.handover: note="签约成功！今日工资已保留，下个工作日到岗。"
	elif invite: note="猎头签约成功！免试用，月薪 %d 元。"%salary()
	else: note="录用成功！去工位打卡，首次达标即可转正。"
	return true

func contest() -> bool:
	return dev() and s.rival_day>0 and not s.rival_win and s.day>=s.rival_day and s.day<=s.spotlight and not weekend()
func contest_income() -> int: return 400
func check_contest():
	if not contest() or not s.paid or s.done<target()+1: return
	s.rival_win=true
	s.xp+=45
	cash(contest_income())
	notice="赢得交付赛！奖金 %d 元，绩效 +45，晋升绩效门槛降低 25%%"%contest_income()
	log_item(notice)
