extends "res://scripts/panels.gd"

const BAY=preload("res://assets/bay.png")
const STORY=[
	["去年夏天  /  晴湾港","那天，我们凑齐了第一笔创业资金。","老朋友拍着我的肩膀说，明年就把办公室搬进对面那栋楼。"],
	["昨天  /  最后一封邮件","账户余额归零。合伙人带走了所有的钱。","公司倒了，电话再也没打通。还款通知却一封也没少。"],
	["今天  /  早上八点","我翻出那件面试穿的白衬衫，点开了招聘软件。","先赚到第一笔钱。总有一天，我要靠自己站在那栋楼的顶层。"]]
var started=false
var existing=false
var legacy={}
var locked=false
var page=0
var draft=Career.new()
var field=LineEdit.new()

func init_field():
	field.placeholder_text="输入姓名"
	field.max_length=6
	field.position=Vector2(463,267)
	field.size=Vector2(247,58)
	field.alignment=HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font",FONT)
	field.add_theme_font_size_override("font_size",26)
	field.add_theme_color_override("font_color",INK)
	field.add_theme_color_override("caret_color",INK)
	field.add_theme_color_override("selection_color",Color("69d7ea"))
	field.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	field.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	field.select_all_on_focus=true
	field.text_submitted.connect(func(_name): field.release_focus())
	field.visible=false
	add_child(field)

func logo(word,x,y,sz,colour):
	for d in [[0,13],[-6,7],[6,7],[-6,0],[6,0],[0,-6],[-5,-5],[5,-5]]:
		txt(word,x+d[0],y+d[1],sz,INK)
	txt(word,x,y+5,sz,Color("b66249") if colour==GOLD else Color("8cc4db"))
	txt(word,x,y,sz,colour)

func draw_front():
	hits.clear()
	draw_texture_rect(BAY,Rect2(0,0,1536,864),false)
	for i in 32:
		var a=maxf(0,sin(clock*2.4+i*36))
		var x=552+(83*i)%430
		var y=453+(i*41)%93
		fill(x-6*a,y,14*a,3,Color(1,1,0.93,a))
		fill(x,y-4*a,3,10*a,Color(1,1,0.93,a))
	for i in 12:
		var t=clock*0.36+i*9.5
		var x=fmod(100+clock*46+i*169.0,1550)
		var y=10+fmod(i*71.7+clock*32,840)+sin(t)*20
		fill(x,y,9,4,Color("f7ac76"))
		fill(x+4,y-3,7,4,Color("ffe9ae"))
	match panel:
		"title","restart":
			var bob=round(sin(clock*1.8)*3)
			logo("都市职场",91,174+bob,108,LIGHT)
			logo("逆袭记",145,307+bob,132,GOLD)
			slab(128,399,367,44,INK)
			txt("晴 湾 市   /   云 帆 试 点",310,420,22,LIGHT,1)
			icon("star",88,332,4)
			icon("star",566,247,2)
			button("pilot","云帆科技    /    生存试点",120,454,392,64,GOLD,"bolt")
			if existing or legacy:
				button("resume" if existing else "begin","继续旅程" if existing else "新的旅程",134,526,355,56,PAPER,"flag",locked)
				button("begin" if existing else "inherit","新的旅程" if existing else "继承旧档",134,589,355,56,PAPER,"case",locked)
			else: button("begin","标准旅程",134,548,355,77,PAPER,"flag",locked)
			button("fish_demo",Yunfan.DEVELOPMENT_NAME,31,739,152,55,GOLD,"bolt")
			button("office_demo","职场风云",194,739,152,55,PAPER,"case")
			button("stroll","街区漫游",357,739,152,55,PAPER,"pin")
			button("survival","旧约交租",520,739,152,55,PAPER,"coin")
			button("preview","晋升体验",683,739,152,55,PAPER,"star")
			button("music","音乐 "+("开" if music else "关"),134,659,170,61,PAPER,"cup")
			button("quit","退出",318,659,171,61,PAPER,"moon")
			slab(122,805,385,38,Color("1c203dda"),3)
			txt("v0.14.0   /   五种体验均不写入存档",314,824,20,LIGHT,1)
			if locked:
				box(359,721,818,80,NAVY)
				txt("存档版本不兼容或文件损坏。已停止写入，请保留原档。",768,760,24,GOLD,1)
			if panel=="restart": auxiliary()
		"story":
			if page==1: fill(0,0,1536,864,Color("1a163c80"))
			var line=STORY[page]
			button("skip","跳过剧情",1318,34,180,58)
			box(109,546,1318,266,NAVY,true,10)
			icon("flag",158,591,3)
			txt(line[0],198,589,25,GOLD)
			txt(line[1],157,661,34,LIGHT)
			txt(line[2],158,724,25,Color("c6e3ef"),0,960)
			for i in 3: fill(158+i*40,770,27,5,GOLD if i==page else BLUE)
			button("page","创建角色" if page==2 else "下一页  >",1181,708,201,65,GOLD)
		"creator": creator_panel()

func creator_panel():
	dialog("云帆科技   /   试点入职登记" if draft is Yunfan else "晴湾市   /   新居民登记","flag",702,1116,false)
	var d=draft.s
	var p=draft.plan()
	fill(767,191,3,443,Color("d9b484"))
	slab(255,201,152,197,Color("74cadd"))
	fill(260,342,142,51,Color("5a94bf"))
	draw_texture_rect(px.person(4 if d.gender else 0,false,0,fmod(clock,4.0)>3.8),Rect2(268,210,130,185),false)
	txt("姓名",452,228,25)
	txt("最多六个字",705,228,20,BLUE,2)
	box(450,260,264,70,LIGHT,field.has_focus())
	for i in 2: button("female" if i else "male",["男","女"][i],450+i*137,345,127,53,GOLD if d.gender==i else LIGHT)
	txt("开局压力",255,455,26)
	for i in 3:
		button("mode"+str(i),Career.PLANS[i][0],255+i*157,490,145,60,GOLD if d.mode==i else LIGHT)
	txt("现金  ¥ "+money(d.money),255,589,24,GREEN)
	txt("欠款  ¥ "+money(d.debt),713,589,24,RED,2)
	txt("日租 %d 元  ·  2 日还 %d  ·  7 日发薪"%[draft.daily_rate(),draft.scheduled(2)[2]],255,631,21,BLUE,0,459)
	txt("基础能力",823,222,30)
	txt("剩余 %d 点"%d.points,1268,222,24,GREEN,2)
	ability_rows(d,823,293,true)
	txt("未分配的点数可留到游戏中使用。",823,631,21,BLUE)
	rule(667)
	button("title","返回标题",254,689,210,63)
	button("auto","均衡分配",823,689,190,63)
	button("depart","出发去晴湾",1031,689,239,63,GOLD,"flag")
