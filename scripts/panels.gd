extends "res://scripts/shift_ui.gd"

func panels():
	match panel:
		"delivery","waybill","route_info","handoff","delivery_done","return_order","market","stall","wrap_up","market_done","wait_market","sidejob": dispatch_panels()
		"gig_conflict":
			dialog("到期委托尚未完成","flag",352,853)
			txt(run.commit_warning(),768,top+33,24,RED,1,780)
			txt("接下这一单就会用完今天的外快名额。",768,top+95,23,BLUE,1)
			duo("accept_conflict","仍要接单","act_finish","先看看委托",top+156)
		"pilot_help": pilot_guide()
		"agenda": agenda_panel()
		"shift": shift_panel()
		"shift_pause": shift_pause_panel()
		"payout": payout_panel()
		"shelf": shelf_panel()
		"till","basket": basket_panel()
		"groceries": items_panel()
		"discard_item": discard_panel()
		"shop_paid": paid_panel()
		"leave_shop": leave_panel()
		"clinic": clinic_panel()
		"bike": bike_panel()
		"staff": staff_panel()
		"brief": brief_panel()
		"talk": talk_panel()
		"office_summary": office_summary()
		"today","activity","receipt","bank","finance","fund","freedom","court","books","nights": life_panel()
		"welcome":
			dialog("第一天   /   重新出发","flag",556,790,false)
			var x=dialog_x+36
			txt(s.player+"，欢迎来到晴湾。",x,top+18,31)
			txt("手头现金 ¥ "+money(s.money),x,top+82,26,GREEN)
			txt("创业欠款 ¥ "+money(s.debt),dialog_x+dialog_w-38,top+82,26,RED,2)
			rule(top+120)
			txt("每晚房租 %d 元。2 日还 %d，4、6 日再还。"%[run.daily_rate(),run.scheduled(2)[2]],x,top+162,27)
			txt("每天花 %d 元。工资 7 日才到账，可以预支或赚外快。"%run.scheduled(1)[1],x,top+221,23,BLUE)
			txt("A / D 沿街走，O 找机会，M 查地图。到公交站乘车。",x,top+266,23,BLUE)
			duo("today","先看机会","jobs","查看招聘",top+314)
			button("close","我想先逛逛",626,top+384,284,49)
		"jobs": hiring_panel()
		"offer": job_offer()
		"interview":
			dialog("面试   /   "+Career.FIRMS[selected][0],"case",478,752)
			var item=interview()
			paragraph(item[0],dialog_x+36,top+18,677)
			for i in 3:
				button("reply"+str(i),item[i+1],dialog_x+30,top+94+73*i,692,60)
			txt("回答不合适可再次投递。",768,top+335,21,BLUE,1)
		"rejected":
			dialog("本次未通过","note",356,678)
			paragraph(reply,dialog_x+34,top+20,610)
			duo("jobs","其他职位","interview","再试一次",top+158)
		"work":
			work_panel()
		"working":
			hits.clear()
			box(416,598,704,155,NAVY,true)
			icon("case",473,650,3)
			txt(Tracks.JOBS[s.job][1]+"中   ·   完成后推进 2 小时",521,648,25,LIGHT)
			meter(454,692,627,23,work_elapsed,1.4,CYAN)
		"sprint": sprint_panel()
		"quiz":
			var q=run.task()
			dialog(q[0]+" · "+Tracks.JOBS[s.job][2],"note",534,772)
			paragraph(q[1],dialog_x+34,top+12,704)
			for i in 3: button("answer"+str(i),["A","B","C"][i]+"    "+run.answer(i),dialog_x+28,top+106+80*i,716,65)
			txt("提交消耗 %d 小时、%d 体力。答错不计交付，口碑 -5。"%[run.action("quiz")[1],-run.action("quiz")[3]],768,top+376,22,RED,1)
		"feedback":
			dialog(run.note,"note",432,740,false)
			paragraph(run.report,dialog_x+34,top+17,667)
			txt(run.delta_text,768,top+127,23,BLUE,1,665)
			txt(run.notice if run.notice else "今日交付 %d / %d"%[s.done,run.target()],768,top+188,24,GREEN,1,660)
			primary("next","知道了",top+239)
		"meeting":
			dialog("会议桌 · 团队与晋升","chart",528,718)
			action_row("team",top+1,"note")
			var why=run.review_block()
			row("promote","申请晋升 · "+run.next_role(),"1 小时    月薪 +%d 元    晋升奖金 %d 元"%[run.raise_amount(),(s.level+1)*180] if not why else why,top+97,"star",GOLD,why!="")
			row("project",run.project_brief(),"三天内完成额外目标，赚取奖金与绩效" if s.level and not s.office.kind else ("本组急单 · 查看进度" if s.office.kind else "首次晋升后可承接项目"),top+193,"case",LIGHT,s.level==0 and not s.office.kind)
			duo("profile","查看晋升条件","roadmap","技术路线与转线",top+330)
		"project":
			project_dialog()
		"cafe","lounge","desk","sofa":
			var cafe=panel=="cafe"
			var lounge=panel=="lounge"
			if pilot() and lounge:
				dialog("办公室   /   茶水间","cup",360,711)
				txt("体力 %d    心情 %d    饱腹 %d"%[s.energy,s.mood,run.hunger()],768,top+20,24,BLUE,1)
				var why=run.reason("break")
				row("do_break","休息片刻    免费   ·   1 小时",why if why else "体力 +18    心情 +15    每天一次",top+89,"moon",GOLD,why!="")
				return
			dialog({"cafe":"海风咖啡馆","lounge":"办公室 · 茶水间","desk":"书桌 · 下班计划","sofa":"客厅 · 休闲时光"}[panel],"cup" if cafe or lounge else "home",454 if cafe or lounge else 364,690)
			if cafe or lounge:
				action_row("coffee",top,"cup")
				action_row("cake",top+93,"heart")
				action_row("side" if cafe else "break",top+186,"coin" if cafe else "bolt")
			elif panel=="desk":
				action_row("study",top,"book")
				row("shop","添置家具","一次购入，效果持续整局游戏",top+93,"home")
			else:
				action_row("meal",top,"heart")
				action_row("rest",top+93,"bolt")
			txt("现在 %s    体力 %d    心情 %d    现金 ¥ %d"%[run.time_label(),s.energy,s.mood,s.money],768,top+(306 if cafe or lounge else 215),22,BLUE,1)
		"shop":
			dialog("公寓 · 添置家具","home",440,704)
			for i in 3:
				var a=Career.UPGRADES[i]
				var owned=a[0] in s.upgrades
				row("buy"+str(i),a[1]+("   已购入" if owned else "   ¥ %d"%a[2]),a[3],top+92*i,["bolt","book","moon"][i],LIGHT,owned or s.money<a[2])
			txt("当前现金 ¥ %d     "%s.money+run.pressure().label,768,top+294,22,BLUE,1)
		"event":
			var e=run.event()
			var place="公司" if s.zone=="office" else ("公寓" if s.zone=="home" else City.NAMES[City.district(s)])
			dialog(e[0]+"    /    "+place+"   ·   "+run.time_label(),"flag",596,907,false)
			paragraph(e[1],dialog_x+34,top+16,832)
			for i in 2:
				var option=run.event_option(i)
				var info=option.desc
				if option.why: info=option.why+"   /   "+info
				row("choice"+str(i),option.label,info,top+105+i*96,"heart" if option.link else "note",LIGHT,option.why!="")
			txt("现金 ¥ %d    体力 %d    心情 %d    口碑 %d"%[s.money,s.energy,s.mood,s.rep],768,top+328,23,BLUE,1)
			button("choice2","婉拒    ·    不消耗时间  Esc",dialog_x+28,top+381,dialog_w-56,63,PAPER)
		"sleep":
			dialog(("公园露宿" if s.outside else "今晚住宿")+"   /   第 %d 天  ·  "%s.day+run.time_label(),"moon",699,908,s.hour<24)
			var last=run.weekday()==6
			txt("当前现金 ¥ "+money(s.money),dialog_x+35,top+13)
			txt("本月应发 ¥ "+money(run.accrued()),dialog_x+dialog_w-35,top+13,24,BLUE,2)
			rule(top+51)
			var tonight=run.schedule()[0]
			var left=tonight.left
			var amount=tonight.cost+run.overdue()
			txt(("今晚应付 %d 元，"%amount)+("还差 ¥ " if left<0 else "可余 ¥ ")+money(abs(left)),768,top+92,30,RED if left<0 else GREEN,1)
			var due=run.scheduled(run.weekday()+1)
			var pieces=[]
			for j in 3:
				if due[j]: pieces.append(["租金","生活费","还本"][j]+" ¥"+money(due[j]))
			if last and tonight.fee: pieces.append("利息 ¥"+money(tonight.fee))
			if last and s.period.bridge: pieces.append("短借 ¥"+money(s.period.bridge))
			if run.overdue(): pieces.append("逾期 ¥"+money(run.overdue()))
			if run.chargeback(run.weekday()+1): pieces.append("违约 ¥"+money(s.contract.advance))
			if tonight.pay: pieces.append("先到账 +¥"+money(tonight.pay))
			txt("    ".join(pieces) if pieces else "今晚没有到期账单",768,top+141,22,BLUE,1,833)
			var loss=run.loss_tonight()+(10 if run.missed_job() else 0)
			var msg="今日达标，明早 8 点起床。" if s.paid else "今日无漏交处罚，明早 8 点起床。"
			if pilot(): msg="今日外快净收 %+d 元    餐费 %d 元"%[s.pilot.today_extra,s.pilot.food_cost]
			if left<0:
				msg="最晚第 %d 天睡前补齐。未还的到期本金加收 5%% 罚息。"%(s.deadline_cash if s.deadline_cash else s.day+run.grace_days())
			if s.office.follow and left>=0: msg=run.promise_text()
			if loss: msg="今天漏交或违约，口碑 -%d"%loss
			if s.deadline==s.day and s.office.bond: msg+="，损失保证金 %d 元"%s.office.bond
			if run.missed_job() and run.escrow(): msg+="，损失垫款 %d 元"%run.escrow()
			if loss and s.rep<=loss: msg="口碑将归零，你会被辞退。已赚工资保留。"
			if s.deadline_cash==s.day and left<0: msg="最后期限已到，欠款未补齐将破产！"
			txt(msg,768,top+191,22,RED if loss or left<0 else BLUE,1,817)
			var effects=run.rest_effect()
			var tip="明早    体力 %d → %d     心情 %d → %d"%[s.energy,effects.energy,s.mood,effects.mood]
			if pilot(): tip+="     饱腹 %d → %d     健康 %+d"%[run.hunger(),effects.food,effects.health]
			txt(tip,768,top+247,22,BLUE,1,818)
			var shelter=run.home_label()+("    ·    早睡额外恢复" if s.hour<20 else "    ·    明早 8 点起床")
			if s.outside:
				shelter=("雨夜露宿" if run.scene_index()==2 else "长椅过夜")+"   ·   "+run.camp_price_hint()+"，无早睡加成"
			elif run.locked_tonight():
				shelter="欠租未清    今晚在屋檐下过夜不收租，去公园能多恢复体力"
			elif run.homeless():
				shelter="今晚可先补清欠租，恢复入住   ·   "+run.home_label()
			txt(shelter,768,top+302,23,RED if run.sleeping_out() else GREEN,1,824)
			if s.outside:
				button("camp_here" if s.hour>=24 else "close","改住公寓" if s.hour>=24 else "再想想，回到公园",dialog_x+34,top+352,840,56,LIGHT)
			else:
				var can_go=s.hour<24 and City.quote(s,City.GARDEN).walk_ok and s.zone!="store"
				if City.at_place(s,City.GARDEN): button("camp_here","在长椅上过夜",dialog_x+34,top+352,410,56,LIGHT,"moon")
				else: button("park_route","去公园露宿" if can_go else "午夜前到公园可露宿",dialog_x+34,top+352,410,56,LIGHT,"moon",not can_go)
				button("housing","月租或买房",dialog_x+464,top+352,410,56,PAPER,"home",s.hour>=24 or s.owner)
			duo("bank","查账与还款","settle",("确认露宿" if run.sleeping_out() else "确认睡觉")+("并月结" if last else ""),top+436)
		"morning":
			if office_demo and s.day==5:
				var cleared=not run.overdue()
				dialog("职场风云   /   "+("房租交上了！" if cleared else "房东来催租了"),"case",545,834,false)
				box(dialog_x+35,top,764,123,NAVY,true)
				txt(s.player+"   ·   "+run.title(),768,top+34,27,GOLD,1)
				txt("手头 ¥ %s    月薪 ¥ %s    待发 ¥ %s"%[money(s.money),money(run.salary()),money(run.accrued())],768,top+85,25,LIGHT,1)
				txt("急单已验收，负责人记住了你。" if s.office.period and s.completed else ("急单没有按期完成，口碑受损。" if s.office.period else "这次没有接急单。"),768,top+171,24,INK,1)
				txt("明天还有一笔还款，余下的时间由你安排。" if cleared else "还有 %d 元未付，第 %d 天睡前补齐就能翻身。"%[run.overdue(),s.deadline_cash],768,top+224,23,GREEN if cleared else RED,1)
				duo("preview_end","回到标题","office_demo","再试另一种选择",top+281)
				primary("close","继续体验",top+360)
				return
			if rent_demo and s.day==5:
				var ok=not run.overdue()
				dialog("房租挑战   /   "+("按时交租！" if ok else "进入宽限期"),"home",489,798,false)
				txt(s.day_log,768,top+26,26,GREEN if ok else RED,1)
				txt("今晚的账单已结清。6 日还有一笔还款。" if ok else "尚欠 %d 元，第 %d 天结束前补齐仍可翻身。"%[run.overdue(),s.deadline_cash],768,top+99,24,INK,1)
				txt("可以继续体验，所有操作都不会改动正式存档。",768,top+159,22,BLUE,1)
				duo("preview_end","回到标题","survival","再试一种办法",top+215)
				primary("today","继续体验 · 今日机会",top+298)
				return
			dialog("第 %d 天 · "%s.day+Career.DAYS[run.weekday()]+"   /   "+run.city_name(),"flag",513,842,pilot())
			txt(run.report,768,top+16,24,INK,1,690)
			txt("昨日"+run.note,768,top+71,23,BLUE,1,690)
			var tip="周末不用交付，进修或兼职吧。" if run.weekend() else ("今天记得去工位打卡。" if s.firm>=0 else "新的一天，去看看招聘吧。")
			if s.office.recent: tip=s.office.recent
			elif s.office.kind: tip=run.project_brief()+"，成功得 %d 元"%s.bonus
			if run.overdue(): tip="尚欠 %d 元，第 %d 天结束前补齐。"%[run.overdue(),s.deadline_cash]
			txt(tip,768,top+128,24,RED if run.overdue() else GREEN,1,733)
			txt(s.day_log+("    健康 %+d    饱腹 %d"%[s.pilot.last_health,run.hunger()] if pilot() else ""),768,top+183,23,INK,1,735)
			var bulletin=run.activity("rush").name+"在"+City.STOPS[run.activity_stop("rush")][0]+"招工   ·   "+Market.OUTLOOK[run.scene_index()]
			if run.missed_job(): bulletin="今天有委托待交付，最晚 %02d:00 开工。"%(13 if run.escrow() else 19)
			txt(bulletin,768,top+239,21,RED if run.missed_job() else BLUE,1,760)
			if pilot(): primary("mission","查看今日任务",top+290,"flag")
			else: duo("close","开始新的一天","today","今日机会",top+290)
		_: auxiliary()

func auxiliary():
	match panel:
		"profile": profile_panel()
		"skills","roadmap","branch","contract","resign_info","switch_info","link_intro","circuit": career_dialog()
		"ledger":
			dialog("收支与经历","book",617,766)
			txt("现金 ¥ "+money(s.money),dialog_x+33,top+11)
			txt("今日收入 %d    支出 %d"%[s.income,s.expense],dialog_x+dialog_w-33,top+11,24,BLUE,2)
			txt("7 日发薪   /   "+run.pressure().label,dialog_x+33,top+65,22,RED)
			rule(top+101)
			for i in 7:
				var index=history_page*7+i
				if index<s.journal.size(): txt(s.journal[index],dialog_x+33,top+133+i*38,22,INK,0,700)
			duo("prev","上一页","more","下一页",top+421)
		"help":
			dialog("晴湾生活指南","note",616,820)
			var help=[
				["移动","街上按 A / D 或左右键，Shift 跑，走到街口自动换街。"],
				["操作","按 E 互动，M 选地点。公交站上车，每站 2 元。"],
				["入职","16:00 前面试，11:00 前打卡，20:00 前交付。"],
				["晋升","办公室按 F 找同事、接急单。到会议桌申请晋升。"],
				["作息","体力不足时去茶水间。心情低于 15 需要先放松。"],
				["生活","O 看机会，B 查账。按晚付租，2、4、6 日还款，7 日发薪。"],
				["风险","逾期可补缴 3 天（极限 2 天）。口碑归零会被辞退。"],
				["目标","按 R 看技术路线，K 学技能，人物页查看晋升要求。"]]
			for i in help.size():
				txt(help[i][0],dialog_x+35,top+15+i*52,24,GREEN)
				txt(help[i][1],dialog_x+127,top+15+i*52,22,INK,0,655)
			primary("close","明白了",top+428)
		"settings":
			dialog("都市职场逆袭记","gear",556,680)
			duo("music","音乐  "+("开" if music else "关"),"sound","音效  "+("开" if sound else "关"),top)
			duo("full","切换全屏  F11","help","游戏指南",top+76)
			if preview:
				if office_demo: duo("preview_end","回到标题","office_demo","重试职场风云",top+152)
				elif stroll: duo("preview_end","回到标题","stroll","重新漫游",top+152)
				else: duo("preview_end","回到标题","survival" if rent_demo else "preview","重试房租挑战" if rent_demo else "重试晋升",top+152)
				duo("quit","退出游戏","close","继续体验",top+228)
				txt("体验进度不写入存档。",768,top+338,22,BLUE,1)
			else:
				duo("save","立即存档","pilot_exit" if pilot() else "restart","保存回标题" if pilot() else "重新开始",top+152)
				duo("quit","保存并退出","close","继续游戏",top+228)
				txt("行动后自动保存，下次启动继续本局。" if saved_ok else "自动保存失败，请检查磁盘空间。",768,top+338,22,BLUE if saved_ok else RED,1)
			txt("晴湾市    v0.13.0    /    Godot 4.7",768,top+394,20,MUTE,1)
		"restart":
			dialog("重新开始","flag",300,620,false)
			txt("新角色出发时会覆盖本局存档。确定重新开始？",768,top+32,24,INK,1)
			duo("cancel","保留存档","new","重新开始",top+105)
		"ending":
			var win=s.result=="win"
			var title={"win":"逆袭成功 · 新晋合伙人","broke":"破产 · 暂别晴湾","fired":"辞退 · 职场失意"}[s.result]
			if win and s.last_ending=="legend": title="逆袭成功 · 行业传奇"
			if win and s.last_ending=="freedom": title="逆袭成功 · 财务自由"
			dialog(title,"star" if win else "flag",447,726,false)
			var line={"win":"你从实习生一路成长，终于有资格决定公司的未来。","broke":"宽限期已过，仍有欠款未补齐。下次可以多接兼职，或取回储蓄应急。","fired":"口碑已经归零。下次优先完成当日交付，也可以和同事复盘挽回口碑。"}[s.result]
			if win and s.last_ending=="legend": line="从第一张工单到整座城市的数字服务，你设计的系统已成为晴湾的行业标杆。"
			if win and s.last_ending=="freedom": line="天刚亮，银行发来了本月的利息和分红。你放心地关掉闹钟。接下来，工作由你自己挑。"
			paragraph(line,dialog_x+35,top+16,655)
			rule(top+103)
			txt("第 %d 天    %s    达标 %d 天"%[s.day,run.title(),s.wages],768,top+151,24,INK,1)
			txt("现金 ¥ %s     专业 %d     口碑 %d"%[money(s.money),s.skill,s.rep],768,top+201,24,BLUE,1)
			duo("pilot_exit" if pilot() else ("preview_end" if preview else "restart"),"回到标题" if preview or pilot() else "重新开始","continue" if win else "quit","继续经营" if win else "退出游戏",top+256)
		"promoted":
			dialog(("转线成功" if switched else "晋升成功")+"   /   "+run.firm()[0],"star",594,775,false)
			box(dialog_x+36,top,703,210,NAVY,true)
			slab(dialog_x+60,top+24,147,162,Color("77cada"))
			draw_texture_rect(px.person(hero_id(),false,0,false,s.level),Rect2(dialog_x+78,top+32,106,151),false)
			txt(s.player,dialog_x+243,top+51,28,LIGHT,0,225)
			txt(run.title(),dialog_x+243,top+112,36,GOLD,0,443)
			txt("月薪 ¥ "+money(run.salary())+("   +%d 元"%(run.salary()-previous_pay) if not switched else ""),dialog_x+243,top+165,24,LIGHT)
			for i in s.level: icon("star",dialog_x+692-i*29,top+52+round(4*sin(clock*3+i)),2)
			var tip="晋升奖金 %d 元已到账   ·   达标日奖金 %d 元"%[s.level*180,run.bonus_today()]
			if switched: tip="转线成功，月薪与绩效保留。"
			txt(tip,768,top+259,24,GREEN,1)
			var benefit="解锁独立工位！按 F 安排工作或承接项目。" if s.level==1 else "你在公司的影响力提高了。"
			if run.team_size(): benefit="团队扩充至 %d 人，按 F 可调人优先保项目。"%run.team_size()
			elif run.expert(): benefit="攻坚额外交付 1 份，接单溢价 %d 元。"%(run.expert()*180)
			elif run.studio(): benefit="晋升高级工程师，搬进海景研发中心！"
			elif run.manages(): benefit="管理权限已开放，按 F 分配下属工作。"
			elif s.level==2: benefit="解锁熟练交付与加急大单，打开今日机会查看。"
			txt(benefit,768,top+319,23,BLUE,1)
			if run.offer_active(): duo("close","收下新工牌","jobs","查看猎头邀请",top+392)
			else: primary("close","收下新工牌",top+392,"case")
		_: services()

func project_dialog():
	dialog(run.firm()[0]+" · 项目委托","case",512,756)
	var x=dialog_x+34
	var d=s.deadline if s.deadline else run.project_due()
	txt(run.project_name(),x,top+13,28)
	txt("第 %d 天 20:00 截止"%d,dialog_x+dialog_w-34,top+13,22,BLUE,2)
	rule(top+47)
	if s.office.kind:
		txt("常规交付、复盘 +1 点，答对攻坚 +2 点。可寻求搭档支援。",x,top+80,22,INK,0,687)
		txt("保证金 %d 元，未按时完成将不予退还。"%s.office.bond if s.office.bond else "急单由本组负责，完成后奖金直接到账。",x,top+117,22,RED if s.office.bond else BLUE)
	else:
		txt("工期为 3 个工作日，含承接日。常规交付或复盘进度 +1，",x,top+80,22,INK,0,687)
		txt("攻坚答对 +2。达标自动验收，未完成会损失口碑。",x,top+117,22)
	var why=run.project_reason()
	if s.deadline:
		meter(x,top+175,493,24,s.progress,s.project_goal,CYAN)
		txt("进度 %d / %d"%[s.progress,s.project_goal],dialog_x+dialog_w-34,top+185,24,INK,2)
		txt("验收奖金 %d 元    逾期损失 %d 口碑"%[s.bonus,s.penalty],768,top+244,24,BLUE,1)
		if s.office.kind:
			if s.zone=="office": primary("staff","去部门安排",top+288,"case")
			else: primary("map","查看通勤路线",top+288,"pin")
			return
		row("support","请外援协作",why if why else "每个工作日一次    花费 160 元    项目进度 +2",top+288,"coin",LIGHT,why!="")
	else:
		row("standard","标准委托    目标 9 点",why if why else "奖金 %d 元    绩效 +28    口碑 +6    逾期扣 12 口碑"%(320+run.project_extra()),top+161,"note",LIGHT,why!="")
		row("stretch","重点委托    目标 13 点",why if why else "奖金 %d 元    绩效 +60    口碑 +6    逾期扣 24 口碑"%(750+run.project_extra()),top+257,"star",LIGHT,why!="")
		txt("承接后可花费现金请外援，不影响每日交付指标。",768,top+369,20,BLUE,1)
