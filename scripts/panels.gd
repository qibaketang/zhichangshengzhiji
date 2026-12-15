extends "res://scripts/services.gd"

func panels():
	match panel:
		"welcome":
			dialog("第一天   /   重新出发","flag",556,790,false)
			var x=dialog_x+36
			txt(s.player+"，欢迎来到晴湾。",x,top+18,31)
			txt("手头现金 ¥ "+money(s.money),x,top+82,26,GREEN)
			txt("创业欠款 ¥ "+money(s.debt),dialog_x+dialog_w-38,top+82,26,RED,2)
			rule(top+120)
			txt("7 日发薪后，要付 %d 元。"%(-run.forecast()+s.money),x,top+162,27)
			txt("先找份全职，或者去咖啡馆顶班，马上赚 %d 元。"%(-run.action("side")[2]),x,top+221,23,BLUE)
			txt("街上时间会流逝，打开手机或阅读对话时会暂停。",x,top+266,23,BLUE)
			duo("sidejob","先赚一笔","jobs","查看招聘",top+314)
			button("close","我想先逛逛",626,top+384,284,49)
		"jobs":
			dialog("晴湾招聘   /   在线面试","case",534,760)
			for i in 3:
				var f=Career.FIRMS[i]
				row("job"+str(i),f[0]+"    "+f[1],"月薪 %d 元起    每日交付 %d 份    %s"%[f[2],f[3],["成长较快","注重心情","高薪高压"][i]],top+i*93,["chart","star","coin"][i])
			txt("工作日共 5 天，按实际工作天数计薪。首日达标转正。",768,top+303,22,BLUE,1)
			primary("sidejob","兼职大厅 · 当天到账",top+347,"coin")
		"offer":
			var f=Career.FIRMS[selected]
			dialog(f[0]+" · 招聘面谈",["chart","star","coin"][selected],492,752)
			txt(f[1]+"实习生",dialog_x+34,top+18,30)
			txt("¥ %d / 月"%f[2],dialog_x+dialog_w-36,top+18,30,GREEN,2)
			rule(top+55)
			txt("周一至周五    08:00 - 20:00    每日交付 %d 份"%f[3],dialog_x+34,top+91)
			txt(f[4],dialog_x+34,top+141,24,BLUE,0,671)
			paragraph("每天开始工作计 1/5 底薪，交付达标另加 120 元奖金。漏交扣 25 口碑，口碑归零将被辞退。",dialog_x+34,top+203,675,22)
			if s.firm>=0: primary("close","已签约"+run.firm()[0],top+299)
			elif s.hour>=16: primary("close","16:00 停止面试，明天再来",top+299)
			else: duo("jobs","比较三家公司","interview","投递并面试",top+299)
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
			txt(run.firm()[6]+"中   ·   完成后推进 2 小时",521,648,25,LIGHT)
			meter(454,692,627,23,work_elapsed,1.4,CYAN)
		"sprint": sprint_panel()
		"quiz":
			var q=run.task()
			dialog(q[0]+" · "+run.firm()[5],"note",534,772)
			paragraph(q[1],dialog_x+34,top+12,704)
			for i in 3: button("answer"+str(i),["A","B","C"][i]+"    "+run.answer(i),dialog_x+28,top+106+80*i,716,65)
			txt("提交消耗 2 小时、%d 体力。答错不计交付，口碑 -5。"%(-run.action("quiz")[3]),768,top+376,22,RED,1)
		"feedback":
			dialog(run.note,"note",432,740,false)
			paragraph(run.report,dialog_x+34,top+17,667)
			txt(run.delta_text,768,top+127,23,BLUE,1,665)
			txt(run.notice if run.notice else "今日交付 %d / %d"%[s.done,run.target()],768,top+188,24,GREEN,1,660)
			primary("next","知道了",top+239)
		"meeting":
			dialog("会议桌 · 团队与晋升","chart",528,718)
			action_row("team",top+1,"note")
			var why="需要达成人物页的全部条件"
			if s.level==4: why="已达最高职位"
			elif s.reviewed: why="本日已晋升"
			elif run.weekend() or not run.fits(1,20): why="工作日 20:00 前开放"
			elif run.qualifies(): why=""
			row("promote","申请晋升"+(" · "+Career.ROLES[s.level+1] if s.level<4 else ""),"1 小时   月薪 +600 元   晋升奖金 %d 元"%((s.level+1)*180) if not why else why,top+97,"star",LIGHT,why!="")
			row("project",run.project_brief(),"三天内完成额外目标，赚取奖金与绩效" if s.level else "晋升专员后可承接项目",top+193,"case",LIGHT,s.level==0)
			primary("profile","查看升职条件",top+330,"case")
		"project":
			project_dialog()
		"cafe","lounge","desk","sofa":
			var cafe=panel=="cafe"
			var lounge=panel=="lounge"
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
			txt("当前现金 ¥ %d     距离交租还有 %d 天"%[s.money,6-run.weekday()],768,top+294,22,BLUE,1)
		"event":
			var e=run.event()
			dialog(e[0]+" · 突发事件","flag",470,758,false)
			paragraph(e[1],dialog_x+32,top+12,693)
			for i in 2:
				var a=e[2+i]
				var shortfall=a[1]+s.money<0
				row("choice"+str(i),a[0],run.effects(a) if not shortfall else "现金不足",top+113+i*95,"",LIGHT,shortfall)
			txt(run.notice if run.notice else "当前现金 %d 元    体力 %d    心情 %d    口碑 %d"%[s.money,s.energy,s.mood,s.rep],768,top+326,21,BLUE,1,678)
		"sleep":
			dialog("结束第 %d 天  ·  "%s.day+run.date_label(),"moon",488,762,s.hour<22)
			var last=run.weekday()==6
			txt("当前现金 ¥ "+money(s.money),dialog_x+35,top+13)
			txt("本月应发 ¥ "+money(run.accrued()),dialog_x+dialog_w-35,top+13,24,BLUE,2)
			rule(top+51)
			var left=run.forecast()
			txt(("今晚" if last else "按当前收入，月底")+("还差 ¥ " if left<0 else "可余 ¥ ")+money(abs(left)),768,top+97,30,RED if left<0 else GREEN,1)
			var loss=run.loss_tonight()
			var msg="今日未达标，将损失 %d 口碑"%loss if loss else "今日没有漏交处罚"
			if loss and s.rep<=loss: msg="口碑将归零，你会被辞退。已赚工资保留。"
			if s.deadline_cash==s.day: msg="最后期限已到，欠款未补齐将破产！"
			txt(msg,768,top+155,24,RED if loss or run.overdue() else BLUE,1)
			txt("发薪后再扣生活账单与本息。19:00 前入睡可额外恢复体力。",768,top+207,21,BLUE,1)
			duo("bank","查账与还款","settle","确认睡觉"+("并月结" if last else ""),top+285)
		"morning":
			dialog("第 %d 天 · "%s.day+Career.DAYS[run.weekday()],"sun",385,768,false)
			txt(run.report,768,top+16,24,INK,1,690)
			txt("昨日"+run.note,768,top+71,23,BLUE,1,690)
			var tip="周末不用交付，进修或兼职吧。" if run.weekend() else ("今天记得去工位打卡。" if s.firm>=0 else "新的一天，去看看招聘吧。")
			if run.overdue(): tip="尚欠 %d 元，第 %d 天结束前补齐。"%[run.overdue(),s.deadline_cash]
			txt(tip,768,top+128,24,RED if run.overdue() else GREEN,1)
			primary("close","开始新的一天",top+191)
		_: auxiliary()

func auxiliary():
	match panel:
		"profile":
			dialog(s.player+" · "+run.title(),"case",576,732)
			var x=dialog_x+38
			txt(run.firm()[0]+"  /  月薪 %d 元"%run.salary() if s.firm>=0 else "尚未入职",x,top+13,24)
			txt("Lv.%d   可用 %d 点"%[s.rank,s.points],dialog_x+dialog_w-38,top+13,24,BLUE,2)
			rule(top+51)
			var g=Career.GOALS[mini(3,s.level)]
			var next="下一职级   "+Career.ROLES[s.level+1] if s.level<4 else "已成为合伙人"
			txt(next,x,top+90,26,GREEN)
			for i in 3:
				var v=[s.xp,s.skill,s.rep][i]
				var y=top+150+50*i
				txt(["绩效","专业","口碑"][i],x,y)
				meter(x+82,y-11,387,22,v,g[i], [GOLD,CYAN,Color("69dd92")][i])
				txt("%d / %d"%[v,g[i]],x+649,y,24,GREEN if v>=g[i] else INK,2)
			txt("试用期 · 首次交付达标后转正" if s.trial else "满足三项后到会议桌晋升，晋升后仅绩效重新累计。",768,top+320,22,BLUE,1)
			duo("ability","人物加点","mission","查看招聘" if s.firm<0 else ("前往公司" if s.zone!="office" else "前往会议桌"),top+381)
		"ledger":
			dialog("收支与经历","book",617,766)
			txt("现金 ¥ "+money(s.money),dialog_x+33,top+11)
			txt("今日收入 %d    支出 %d"%[s.income,s.expense],dialog_x+dialog_w-33,top+11,24,BLUE,2)
			txt("7 日发薪，房租及生活费共 %d 元。"%run.expenses(),dialog_x+33,top+65,22,RED)
			rule(top+101)
			for i in 7:
				var index=history_page*7+i
				if index<s.journal.size(): txt(s.journal[index],dialog_x+33,top+133+i*38,22,INK,0,700)
			duo("prev","上一页","more","下一页",top+421)
		"help":
			dialog("晴湾生活指南","note",616,820)
			var help=[
				["移动","点击建筑自动前往，或用 WASD、方向键移动，E 互动。"],
				["操作","数字键选择地点，Tab 选按钮，回车确认，Esc 返回。"],
				["入职","16:00 前面试，11:00 前打卡，20:00 前交付。"],
				["晋升","工位攒绩效，书桌进修，会议桌复盘和申请晋升。"],
				["作息","体力不足时去茶水间。心情低于 15 需要先放松。"],
				["生活","手机接单可即时赚钱。7 日先发工资再扣房租和本息。"],
				["风险","漏交扣 25 口碑，归零可再就业。逾期后有 9 天补缴。"],
				["目标","从实习生晋升为合伙人。获胜后可继续经营。"]]
			for i in help.size():
				txt(help[i][0],dialog_x+35,top+15+i*52,24,GREEN)
				txt(help[i][1],dialog_x+127,top+15+i*52,22,INK,0,655)
			primary("close","明白了",top+428)
		"settings":
			dialog("都市职场逆袭记","gear",556,680)
			duo("music","音乐  "+("开" if music else "关"),"sound","音效  "+("开" if sound else "关"),top)
			duo("full","切换全屏  F11","help","游戏指南",top+76)
			duo("save","立即存档","restart","重新开始",top+152)
			duo("quit","保存并退出","close","继续游戏",top+228)
			txt("行动后自动保存，下次启动继续本局。" if saved_ok else "自动保存失败，请检查磁盘空间。",768,top+338,22,BLUE if saved_ok else RED,1)
			txt("晴湾市    v0.2.0    /    Godot 4.7",768,top+394,20,MUTE,1)
		"restart":
			dialog("重新开始","flag",300,620,false)
			txt("新角色出发时会覆盖本局存档。确定重新开始？",768,top+32,24,INK,1)
			duo("cancel","保留存档","new","重新开始",top+105)
		"ending":
			var win=s.result=="win"
			var title={"win":"逆袭成功 · 新晋合伙人","broke":"破产 · 暂别晴湾","fired":"辞退 · 职场失意"}[s.result]
			dialog(title,"star" if win else "flag",447,726,false)
			var line={"win":"你从实习生一路成长，终于有资格决定公司的未来。","broke":"宽限期已过，仍有欠款未补齐。下次可以多接兼职，或取回储蓄应急。","fired":"口碑已经归零。下次优先完成当日交付，也可以和同事复盘挽回口碑。"}[s.result]
			paragraph(line,dialog_x+35,top+16,655)
			rule(top+103)
			txt("第 %d 天    %s    达标 %d 天"%[s.day,run.title(),s.wages],768,top+151,24,INK,1)
			txt("现金 ¥ %s     专业 %d     口碑 %d"%[money(s.money),s.skill,s.rep],768,top+201,24,BLUE,1)
			duo("restart","重新开始","continue" if win else "quit","继续经营" if win else "退出游戏",top+256)
		"promoted":
			dialog("晋升成功   /   "+run.firm()[0],"star",526,711,false)
			box(dialog_x+36,top,639,210,NAVY,true)
			slab(dialog_x+60,top+24,147,162,Color("77cada"))
			draw_texture_rect(px.person(hero_id(),false,0,false,s.level),Rect2(dialog_x+78,top+32,106,151),false)
			txt(s.player,dialog_x+243,top+51,28,LIGHT,0,225)
			txt(run.title(),dialog_x+243,top+112,42,GOLD)
			txt("月薪 ¥ "+money(run.salary())+"     +600 元",dialog_x+243,top+165,24,LIGHT)
			for i in s.level: icon("star",dialog_x+620-i*43,top+52+round(4*sin(clock*3+i)),3)
			txt("晋升奖金 %d 元已到账。"%(s.level*180)+("现在可以承接项目了！" if s.level==1 else "继续向合伙人前进！"),768,top+271,24,GREEN,1)
			primary("close","收下新工牌",top+333,"case")
		_: services()

func project_dialog():
	dialog(run.firm()[0]+" · 项目委托","case",512,756)
	var x=dialog_x+34
	var d=s.deadline if s.deadline else run.project_due()
	txt(run.project_name(),x,top+13,28)
	txt("第 %d 天 20:00 截止"%d,dialog_x+dialog_w-34,top+13,22,BLUE,2)
	rule(top+47)
	txt("工期为 3 个工作日，含承接日。常规交付或复盘进度 +1，",x,top+80,22,INK,0,687)
	txt("攻坚答对 +2。达标自动验收，未完成会损失口碑。",x,top+117,22)
	var why=run.project_reason()
	if s.deadline:
		meter(x,top+175,493,24,s.progress,s.project_goal,CYAN)
		txt("进度 %d / %d"%[s.progress,s.project_goal],dialog_x+dialog_w-34,top+185,24,INK,2)
		txt("验收奖金 %d 元    逾期损失 %d 口碑"%[s.bonus,s.penalty],768,top+244,24,BLUE,1)
		row("support","请外援协作",why if why else "每个工作日一次    花费 160 元    项目进度 +2",top+288,"coin",LIGHT,why!="")
	else:
		row("standard","标准委托    目标 9 点",why if why else "奖金 320 元    绩效 +28    口碑 +6    逾期扣 12 口碑",top+161,"note",LIGHT,why!="")
		row("stretch","重点委托    目标 13 点",why if why else "奖金 750 元    绩效 +60    口碑 +6    逾期扣 24 口碑",top+257,"star",LIGHT,why!="")
		txt("承接后可花费现金请外援，不影响每日交付指标。",768,top+369,20,BLUE,1)
