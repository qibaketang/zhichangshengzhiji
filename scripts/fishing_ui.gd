extends "res://scripts/front.gd"

const Fish=preload("res://scripts/fishing.gd")
const DESK=preload("res://assets/fish/desk.png")
const PROUD=preload("res://assets/fish/proud.png")
const MANAGER=preload("res://assets/fish/manager.png")
const CREW=preload("res://assets/fish/crew.png")
const DEEP=Color("192342")
const MINT=Color("77f4ac")
const CORAL=Color("ff6954")
const FISH_PIXELS=[
	"       xx       ",
	"    xxxooxx     ",
	"  xxyywwyyyx  xx",
	" xyyyywwyyowxxox",
	"xyxxyywwyyooyyox",
	"xyxwyywwyooyyyox",
	"xoyyyowwoowwxxox",
	" xwwwowwwwox  xx",
	"  xxxwwwxxx     ",
	"     xox        "]
const SOURCE=[
	["extends Node","ee9af2"], ["",""], ["func update_orders():","7fe6ff"],
	["    var ready = []","f4d991"], ["    for item in queue:","f498b3"],
	["        if item.is_valid():","a3cbff"], ["            ready.push_back(item)","8ceacb"],
	["    return ready","f498b3"], ["",""], ["func sync_data():","7fe6ff"],
	["    var data = update_orders()","f4d991"], ["    server.submit(data)","8ceacb"]]

var fish_round={}
var fish_summary={}
var fish_trial=false
var fish_keys=0
var fish_start_score=0.0
var fish_gain=0.0
var fish_gain_time=0.0
var fish_flash=0.0
var fish_bluff=0.0

func fish_spark(x:int,y:int,r:int):
	fill(x-r,y-2,2*r,4,GOLD)
	fill(x-2,y-r,4,2*r,GOLD)
	slab(x-5,y-5,10,10,LIGHT,3)

func fish_streak(a:Dictionary,playing:bool):
	var active=playing and a.phase!="watch"
	if not active and fish_gain_time<=0: return
	var x=493
	var y=214
	if active:
		var tier=Fish.tier(a)
		var mult=Fish.combo(a)
		box(x,y,450,92,DEEP,fish_flash>0)
		txt("本次 +%.1f"%fish_gain,x+23,y+38,33,GOLD)
		txt("每秒 +%.2f"%Fish.points_per_second(a),x+427,y+38,25,MINT,2)
		var full=tier==Fish.MULTIPLIERS.size()-1
		var amount=1.0 if full else fmod(a.chain,2.0)/2.0
		fill(x+24,y+67,402,9,BLUE)
		fill(x+24,y+67,roundi(402*amount),9,GOLD if full else MINT)
		if fish_flash>0:
			var dy=roundi(fish_flash*24)
			var label=("满级！" if full else "加速！")+" × %.1f"%mult
			slab(x+86,y-76+dy,278,55,DEEP,8)
			txt(label,x+225,y-50+dy,33,GOLD,1)
			fish_spark(x+62,y-42+dy,14)
			fish_spark(x+386,y-55+dy,11)
	else:
		var dy=roundi(fish_gain_time*13)
		box(x+66,y+9+dy,318,67,DEEP)
		txt("本次得分  +%.1f"%fish_gain,x+225,y+41+dy,29,MINT,1)


func fish_icon(x:int,y:int,u:int):
	var palette={"x":Color("452441"),"y":Color("ffca37"),"o":Color("ff782b"),"w":LIGHT}
	for j in FISH_PIXELS.size():
		var line=FISH_PIXELS[j]
		for i in line.length():
			if line[i]!=" ": fill(x+i*u,y+j*u,u,u,palette[line[i]])

func coding_screen(t:float):
	fill(0,0,420,236,Color("111d36"))
	fill(0,0,420,27,Color("2c4264"))
	for i in 3: slab(10+16*i,9,11,10,[CORAL,GOLD,MINT][i],2)
	fill(65,0,127,27,Color("182942"))
	fill(65,0,127,3,CYAN)
	txt("订单服务.gd",128,14,16,LIGHT,1)
	txt("main",395,14,15,MINT,2)
	fill(0,27,37,209,Color("182942"))
	var line_no=int(t/1.4)%SOURCE.size()
	var first=clampi(line_no-5,0,SOURCE.size()-9)
	for j in 9:
		var index=first+j
		var line=SOURCE[index]
		var y=39+j*20
		if index==line_no: fill(37,y-9,383,20,Color("264363"))
		txt(index+1,29,y,15,CYAN if index==line_no else Color("8099bc"),2)
		var snippet=line[0]
		if index==line_no:
			snippet=snippet.left(int(fmod(t,1.4)*32))
			if fmod(t,.6)<.36:
				fill(49+FONT.get_string_size(snippet,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x,y-7,3,16,LIGHT)
		if snippet: txt(snippet,48,y,18,Color(line[1]))
	fill(0,218,420,18,Color("3374ae"))
	txt("云帆研发   /   自动保存",10,227,14,LIGHT)
	txt("UTF-8",370,227,14,LIGHT,2)

func aquarium(t:float):
	fill(0,0,420,236,Color("69d6ff"))
	slab(327,9,44,42,Color("fff6a5"),9)
	for i in 3:
		var cx=[8,149,250][i]+int(7*sin(t*.2+i))
		var cy=[19,8,34][i]
		slab(cx+14,cy,36,19,LIGHT,5)
		slab(cx,cy+11,76,12,Color("e1fbff"),4)
	for i in 14:
		var h=mini(44,int(15+8*sin(i*1.5)+i*2))
		fill(392-i*9,70-h,28,h,Color("399c83"))
		fill(392-i*9,65-h,28,7,Color("8bd45f"))
	fill(352,28,15,31,LIGHT)
	fill(352,40,15,8,CORAL)
	fill(349,23,21,7,RED)
	fill(355,16,9,7,INK)
	for i in 9: fill(0,65+i*19,420,19,Color("15d7eb").lerp(Color("13428f"),float(i)/8))
	for i in 21:
		var x=i*20
		var y=67+roundi(3*sin(t*3+i*.8))
		fill(x,y,20,6,LIGHT)
		fill(x,y+8,20,3,CYAN)
		fill(x,78+(i*19)%29,11,3,Color("9bffff91"))
	for i in 15:
		var x=28*i
		slab(x,214+i%3*4,28,24-i%3*4,Color("326792"),5)
		if i in [0,1,2,4,11,12,13,14]:
			for j in 7+i%4:
				fill(x+8+roundi(sin(t*1.6+j*.7+i)*6),227-j*7,9,8,Color("6cda83") if j>4 else Color("23ad9a"))
	for i in 8:
		var y=209-int(t*25+i*39)%111
		var x=53+((i*47)%305)+int(6*sin(t+i))
		slab(x,y,9,9,Color("d6ffff"),2)
		fill(x+2,y+2,5,5,Color("239ccf"))
	var bob=roundi(4*sin(t*3))
	fill(201,35,3,128+bob,DEEP)
	fill(202,79+bob,2,78,LIGHT)
	slab(188,54+bob,29,31,INK,7)
	slab(191,57+bob,23,24,CORAL,6)
	fill(191,68+bob,23,7,LIGHT)
	fill(200,153+bob,5,16,INK)
	slab(187,164+bob,18,9,INK,3)
	fill(186,155+bob,6,13,INK)
	fill(190,166+bob,12,3,LIGHT)
	fish_icon(238+roundi(cos(t*2)*31),132+roundi(sin(t*2.7)*12),5)
	for i in 3:
		fill(277+i*15,117+i*5+roundi(sin(t*5)*3),6,12,GOLD)

func draw_manager(a:Dictionary):
	var x=1091
	var y=119+roundi(3*sin(a.elapsed*2.2))
	var frame=Rect2(139,5,282,499)
	var sheet=CREW
	match a.phase:
		"suspect":
			# Adjust his shoulder without signalling the outcome of a roll.
			var shrug=sin(PI*(1.0-a.left))
			x-=roundi(8*shrug)
			y-=roundi(6*shrug)
		"turn":
			var age=a.turn_time-a.left
			var quick=a.kind=="quick"
			var lead=.11 if quick else .22
			x-=roundi(11*smoothstep(0,lead,age))
			y-=roundi(4*sin(PI*age/a.turn_time))
			# Only the rare snap skips the initial sideways glance.
			if a.kind=="snap":
				frame=Rect2(622,5,282,499)
				x-=roundi(14*age/a.turn_time)
				y+=roundi(7*age/a.turn_time)
			elif age<lead:
				sheet=MANAGER
				frame=Rect2(647,14,460,825)
			elif a.kind=="feint":
				sheet=MANAGER
				frame=Rect2(90,14,460,825)
				x+=roundi(12*smoothstep(lead,a.turn_time,age))
			else:
				frame=Rect2(622,5,282,499)
				x-=roundi(12*smoothstep(lead,a.turn_time,age))
		"watch":
			x-=26
			y+=7
			frame=Rect2(1107,5,282,499)
			if a.result=="caught":
				sheet=MANAGER
				frame=Rect2(1236,14,460,825)
	draw_texture_rect_region(sheet,Rect2(x,y,435,770),frame)

func fish_scene(a:Dictionary,playing:bool):
	var t=a.elapsed
	draw_texture_rect(DESK,Rect2(0,72,1536,864),false)
	draw_set_transform(Vector2(510,356))
	if playing: aquarium(t)
	else: coding_screen(t)
	draw_set_transform(Vector2.ZERO)
	# The houseplant is in front of the monitor.
	for strip in [[1004,509,10,60],[986,526,18,43],[973,542,13,27]]:
		var region=Rect2(strip[0],strip[1],strip[2],strip[3])
		draw_texture_rect_region(DESK,Rect2(region.position*Vector2(1536.0/1672,864.0/941)+Vector2(0,72),region.size*Vector2(1536.0/1672,864.0/941)),region)
	draw_manager(a)
	var shift=roundi(2*sin(t*(4 if playing else 7)))
	var dst=Rect2(22,204+shift,655,675)
	if a.phase in ["turn","watch"] and not playing:
		# Side-eye during the turn, a satisfied grin once the screen is clear.
		var grin=a.phase=="watch" and a.left<1.3 and a.left>.24
		draw_texture_rect_region(PROUD,dst,Rect2(928 if grin else 41,6,823,865))
		fish_spark(428,262,roundi(15+4*sin(t*7)))
		fish_spark(465,302,roundi(10+3*sin(t*9)))
		fish_spark(112,380,roundi(12+4*sin(t*8)))
	else:
		var player_pose=2 if a.result=="caught" else int(playing)
		draw_texture_rect_region(CREW,dst,Rect2([41,534,1026][player_pose],529,460,478))

func fish_gauge(a:Dictionary):
	var away=Fish.open_phase(a.phase)
	var odds=Fish.chance(a)
	# Keep the fill and number in lockstep, including the first frame after a feint.
	var color=MINT.lerp(GOLD,minf(1,odds/32.0)).lerp(CORAL,clampf((odds-32)/38.0,0,1))
	var x=959
	var y=129
	box(x,y,116,426,DEEP)
	txt("回头率" if away else ("回头中" if a.phase=="turn" else "检查中"),x+58,y+32,24,LIGHT,1)
	txt("%d%%"%odds,x+58,y+70,33,color if a.phase!="watch" else LIGHT,1)
	slab(x+31,y+96,54,202,Color("050f29"),5)
	var h=roundi(192*odds/100.0)
	fill(x+36,y+293-h,44,h,color)
	fill(x+39,y+293-h,6,h,Color("ffffff55"))
	for i in 9:
		var k=y+293-i*24
		fill(x+17,k,9,3,LIGHT)
		fill(x+90,k,9,3,LIGHT)
		if i in range(1,8): fill(x+36,k,44,2,Color("0a11293d"))
	var label={"away":"看同事","suspect":"起疑","turn":"探身" if a.kind=="snap" else "侧身","watch":"看屏幕"}[a.phase]
	txt(label,x+58,y+322,22,LIGHT,1)
	# Preview the reward even when the player has released the button.
	var earning=odds>0 and fish_keys!=0
	slab(x+10,y+346,96,67,GOLD if earning else NAVY,4)
	txt("得分加成",x+58,y+363,20,INK if earning else LIGHT,1)
	txt("+%d%%"%odds,x+58,y+393,30,INK if earning else MINT,1,90)

func fish_clock(seconds:int) -> String: return "%02d:%02d"%[floori(seconds/60.0),seconds%60]

func fish_hud(a:Dictionary,playing:bool):
	fill(0,0,1536,74,DEEP)
	box(12,7,321,62,PAPER)
	icon("case",48,37,2)
	txt("云帆科技",80,37,28)
	fill(214,19,3,35,EDGE)
	txt("研发部",267,37,24,BLUE,1)
	box(340,5,1105,67,NAVY)
	fish_icon(366,18,4)
	txt("开发进度",448,37,28,LIGHT)
	slab(581,18,638,38,LIGHT,6)
	slab(585,22,630,30,DEEP,4)
	if a.score>0.0:
		var width=roundi(a.score*4.68)
		fill(589,26,width,22,MINT)
		fill(589,26,width,5,Color("c8fff3"))
	fill(1063,23,2,28,BLUE)
	txt("%.1f / 100"%(floorf(a.score*10)/10.0),1199,37,23,LIGHT,2,129)
	icon("bolt",1268,37,3)
	txt("× %.1f"%Fish.combo(a),1356,37,34,GOLD,1)
	if panel=="fish_end": return
	var active=hit("fish_pause",1453,5,75,66)
	box(1453,5,75,66,GOLD if active else PAPER)
	for j in 2: fill(1475+20*j,23,10,29,DEEP)
	var caption="领导在看同事，可以按住了"
	var bg=DEEP
	if a.phase=="watch":
		bg=Color("136354")
		caption="认真工作中，保持松手"
	elif not playing and a.phase=="turn":
		caption="嘿，代码写得正起劲"
	elif fish_bluff>0:
		if playing:
			bg=Color("14614e")
			caption="赌对了！  连击保留 ×%.1f"%Fish.combo(a)
		else: caption="假回头，回头率不变"
	elif playing:
		var next=Fish.tier(a)+1
		var step="已满级" if next==Fish.MULTIPLIERS.size() else "下档 ×%.1f"%Fish.MULTIPLIERS[next]
		caption="连击 %.1f 秒    "%a.chain+step
	elif a.phase=="suspect": caption="看看领导的眼神"
	slab(661,681,422,68,LIGHT,10)
	slab(665,685,414,60,bg,8)
	txt(caption,872,714,33,GOLD if playing else LIGHT,1,390)
	box(393,761,340,83,GOLD if playing else PAPER,playing)
	fish_icon(421,781,4)
	txt("正在钓鱼" if playing else "编写代码",590,801,35,INK,1)
	box(744,767,420,72,NAVY)
	txt("按住左键或空格 · 松开切回代码",954,802,24,LIGHT,1,392)

func draw_fish():
	var a=fish_round
	var playing=fish_keys!=0 or a.result in ["win","caught"]
	fish_scene(a,playing)
	if panel!="fish_end": fish_gauge(a)
	if panel=="fish": fish_streak(a,playing)
	fish_hud(a,playing)
	match panel:
		"fish_ready":
			dialog(Yunfan.DEVELOPMENT_NAME+"    /    "+("自由试玩" if fish_trial else "云帆科技"),"case",482,856,false)
			txt("完成新功能，提交验收",768,top+23,33,GREEN,1)
			txt("按需求编写并测试代码，开发进度满 100 后自动提交。",768,top+82,25,INK,1)
			txt("按住鼠标左键或空格推进任务，松开切回代码。",768,top+127,24,INK,1)
			txt("领导会随时检查。请提前切回代码，等检查结束再继续。",768,top+172,24,RED,1)
			var hint="自由试玩    ·    不占用工作时间    ·    不写入存档"
			if not fish_trial: hint="耗时 2 小时    ·    成功交付 %d 份    ·    未通过检查扣 8 点口碑"%(1+run.aid()+int(s.office.assistant))
			txt(hint,768,top+240,22,BLUE,1)
			button("fish_leave","返回",450,top+292,210,65)
			button("fish_go","开始开发    Enter",674,top+292,412,65,GOLD,"bolt")
		"fish_pause":
			dialog("已暂停","cup",355,738,false)
			txt("开发进度 %.1f / 100    ·    最长连击 %.1f 秒"%[floorf(a.score*10)/10.0,a.best],768,top+15,27,INK,1)
			txt("继续时先恢复工作，等领导移开视线再按。",768,top+65,24,BLUE,1)
			button("fish_leave","结束试玩" if fish_trial else "保存回标题",460,top+101,255,58)
			button("fish_go","继续    Esc",733,top+101,343,58,GOLD)
			button("music","音乐 "+("开" if music else "关"),460,top+173,255,55)
			button("sound","音效 "+("开" if sound else "关"),733,top+173,343,55)
		"fish_end": fish_ending(a)

func fish_ending(a:Dictionary):
	hits.clear()
	var won=a.result=="win"
	var tone=Color("177662") if won else Color("b52e30")
	if not won:
		fill(0,0,1536,864,Color("d5212130"))
		draw_rect(Rect2(7,7,1522,850),Color("ef332dcc"),false,14)
		box(1024,117,79,97,LIGHT)
		txt("!",1063,164,71,RED,1)
	else:
		fish_spark(461,509,24)
		fish_spark(1088,485,19)
		fish_spark(1124,535,10)
	dialog_x=356
	dialog_w=824
	box(dialog_x,562,dialog_w,278,PAPER,false,8)
	slab(dialog_x+5,567,dialog_w-10,63,tone,5)
	var caught_text="领导突然回头，未通过检查" if a.get("snap_caught",false) else "未通过检查，开发任务失败"
	txt("开发任务完成！" if won else caught_text,768,598,36,LIGHT,1)
	var avoided=maxi(0,a.checks-int(a.phase=="watch"))
	txt("用时 %s    开发进度 %d / 100    通过 %d 次检查"%[fish_clock(ceili(a.elapsed)),int(a.score),avoided],768,657,24,INK,1,768)
	if fish_trial:
		txt("最长连击 %.1f 秒    ·    自由试玩不影响职业进度"%a.best,768,702,24,BLUE,1)
		button("fish_leave","回标题",468,756,237,64)
		button("fish_again","再来一局    Enter",721,756,347,64,GOLD)
	else:
		var r=fish_summary
		txt("交付 +%d    应发工资 %+d 元    现金 %+d 元    绩效 %+d"%[r.units,r.due,r.net,r.xp],768,692,23,INK,1)
		txt("心情 %+d    体力 %+d    口碑 %+d    "%[r.mood,r.energy,r.rep]+("已被辞退" if r.dismissed else ("耗时 2 小时" if won else "领导信任 %+d"%r.trust)),768,727,23,tone,1)
		primary("fish_leave","继续    /    "+run.time_label(),757,"flag")
