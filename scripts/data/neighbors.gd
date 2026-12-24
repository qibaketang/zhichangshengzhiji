extends RefCounted

# Indices match City.GARDEN .. City.TICKET and never change across saves.
const City=preload("res://scripts/data/city.gd")
const Goods=preload("res://scripts/data/retail.gd")
const NAMES=["周海生","乔一川","燕宁","罗秀梅","宋扬"]
const ROLES=["公园巡护员","球房老板","调饮师","饭店掌勺","彩票店店员"]
const COLORS=["91daa6","8cdbcf","d2b0ff","ffb180","ffd468"]
const FAVORS=["露宿多恢复 10 体力","每日首局桌游免茶位费","调饮合格三杯，收工恢复 10 体力","每天第一碗面半价","签名漫画 ·《明天还上班吗》"]
const HOURS=[[0,24],[10,24],[17,24],[8,22],[8,22]]
const STORY_NAMES=["缺了半根尾羽","茶罐里的棋子","没寄出的晚安","老样子","第十二页"]
const LIKES=[[7,15],[5,13],[3,6],[4,25],[14,2]]
const BIO=[
	"开了三十年渡船。退休后拿着望远镜在岸上数鸟，嘴上说是巡园。",
	"以前跟着省队打巡回赛。把父亲留下的茶楼改成了球房，老茶客照来。",
	"做过深夜电台主持。电台停播后，把听众寄来的唱片搬进蓝鲸。",
	"从码头推车卖面起家。店里第一张桌子，至今还缺半只脚。",
	"白天看店，晚上画漫画。他把别人不要的旧票根订成了小册子。"]
const HELLO=[
	"风大，往树底下站吧。想找点能卖的东西，还是只想歇会儿？",
	"开一桌？球杆在墙上，棋子在茶罐里。别拿那罐泡茶啊。",
	"欢迎来蓝鲸。今晚缺个调饮的搭档，你是想试试，还是来听唱片？",
	"围裙还有一条。想挣份工钱，还是先坐下吃碗面？",
	"我正给新票画个小封套。想刮一张就挑一张，别拿饭钱试手气啊。"]
const RETURN=[
	"又来啦？今天那只缺了根尾羽的白鹭，也回来了。",
	"老位置给你空着呢。打两杆，还是先陪我下盘棋？",
	"你上回坐的靠窗位还空着。今晚要不要换张唱片？",
	"进来吧，门口风大。今天汤里多放了两颗白胡椒。",
	"你来得正好。替我看看，海里的鲸鱼画成紫色会不会太怪？"]
# Each story has its own two paths and a later callback. No cross-NPC prerequisites.
const STORIES=[
	["我从前开末班渡轮。船停了，岸边有只白鹭还天天来等。能帮我给它起个名吗？",
	"叫它「末班」","就叫「明早」",
	"末班好。知道还有人等，就敢慢慢开。","明早……嗯，今天没等到的船，明早再来。",
	"昨晚末班带回来一只小的。我在观鸟册上多画了条船，算它们的票。",
	"明早今天没来。我等到日头高了才发现，它在对岸搭了窝。",
	"亭子下面那张长椅我擦过了。以后来这儿过夜，拿我那条旧毯子盖着。"],
	["我爸生前每周摆一盘残局。明天正好满一年，你说我该把球桌挪开，还是请茶客们来打一局？",
	"把老棋盘摆回来","教茶客们打球",
	"那得先找齐棋子。少的那颗，拿瓶盖凑。","哈，先教他们别用杆子指人。",
	"那颗棋子找着了，在茶壶里。老街坊说，老爷子以前就拿它压茶叶。",
	"昨天梁伯一杆进了两个球。今晚又来了，背着孙女的书包，里头装的是杆。",
	"以后每天头一局算我的。跟我爸那时候一样，你来，就有人陪你玩。"],
	["我以前在电台读来信。停播那晚，最后一封没来得及念。你说要不要在这儿读一次？",
	"我来当第一个听众","录下来寄还给他",
	"好，那先把冰铲放下。我怕念到一半你听不清。","还好信封没扔。我找找那只旧话筒。",
	"那天坐角落的姑娘听完说，她也等过末班船。后来我们一起走回了家。",
	"回信到了，就四个字，‘已经到家’。原来这个节目他听了整整八年。",
	"今晚把最后一首留给你。以后帮完班，坐一会儿再走吧。"],
	["有个老顾客，点了三年光面，今天突然问能不能多加个蛋。店里想给手头紧的人留几碗面，叫什么好？",
	"就叫「老样子」","叫「下一碗」吧",
	"好。坐下说句老样子就行，谁也不知道。","听着像接力。今天这一碗，我来请。",
	"昨天他说，‘老样子，两碗’。原来是带着刚来晴湾的徒弟。",
	"今天有人多付了一碗的钱。问他留给谁，他指了指门外，说下一位。",
	"给你也留了一份。以后每天头一碗面收一半，别饿着肚子上班。"],
	["画到第十一页，主角刮中了五百万。后面空了仨月。要是你，下一格画什么？",
	"让他照常上班","让他坐船回家",
	"打卡机前面站着个百万富翁……有点意思。","那得画个很大的码头。还有来接他的人。",
	"我画他第一个到办公室，修好了大家一直嫌吵的饮水机。这一页卖出去啦！",
	"最后一格只画了厨房里多出来的一双筷子。编辑看完给她妈打了个电话。",
	"你出的主意，第一本当然送你。封底我签了名，别拿去刮啊。翻开街坊手记就能看最后一页。"]]
const HABITS=[
	["老伙计，别把塑料袋扔进海里。鱼看不懂上面印着‘不能吃’。","那座桥亮灯以后，我总要数一遍。少一盏，就惦记一晚上。","柠檬茶里搁两片冰，喝着跟以前船上的味道一样。"],
	["打球别老盯着洞口。先想好白球下一杆该停在哪儿。","我喜欢苦一点的巧克力。甜的容易粘手，蹭一杆子。","以前输了球，得坐十几个小时的硬座回去。最难熬的是头一站。"],
	["以前凌晨两点下班，最盼着冰箱里还剩块草莓蛋糕。","我收藏的第一张唱片有道划痕，到副歌总会多唱一句。","下雨天就把窗开条缝。雨落在遮阳棚上，正好赶上拍子。"],
	["上班的人总爱站着吃。坐下来，汤才不容易洒。","我家那丫头说，苹果削成兔子才甜。都上大学了，还信呢。","大锅里那块姜别捞，汤的底味全在它身上。"],
	["柜台抽屉里的曲奇，画完一页我才舍得吃一片。","有人把没中的票折成纸船。昨天我试了一下，真的能浮。","我爸总问我，漫画里的人为什么不老。我说我画得慢，得等等我。"]]

static func open(s:Dictionary,i:int) -> bool:
	return i in range(5) and s.hour>=HOURS[i][0] and s.hour<HOURS[i][1]

static func topic(s:Dictionary,i:int) -> String:
	if i not in s.met: return "还没认识，去打个招呼吧"
	if s.talked[i]==s.day: return "今天聊过了"
	match s.chapters[i]:
		0: return "有话想和你说"
		1: return "有了新消息"
		2: return "有礼物给你" if s.friends[i]>=5 else "交情到 5 再来聊聊"
		_: return "熟客 · 随时来坐坐"

static func greet(r,i:int) -> String:
	var s=r.s
	if not open(s,i): return "门上挂着营业牌。%02d:00 开门，%02d:00 打烊。还可以去附近转转。"%HOURS[i]
	if i==0 and s.hour>=21: return "换班前我还要巡一圈。今晚下雨，躲到亭子里也容易着凉。" if r.scene_index()==2 else "换班前我还要巡一圈。想在这儿过夜？海风凉，睡醒会累些。"
	if i not in s.met: return HELLO[i]
	if s.chapters[i]==1 and s.talked[i]!=s.day: return "正想找你呢。上回商量的那件事，后来有消息了。"
	if s.chapters[i]==2 and s.friends[i]>=5 and s.talked[i]!=s.day: return "给你留了点东西。过来聊聊？"
	if i==0 and r.scene_index()==2: return "雨水快漫过小路了。今晚露宿会比平常更伤身体，往亭子里靠靠。"
	if i==3 and s.has("pilot") and r.hunger()<20: return "听见肚子叫了。先把包放下，来碗热面？"
	if i==1 and s.mood<35: return "今天脸色不太好啊。要不下盘慢棋？我陪你。"
	if i==4 and s.money<20: return "口袋里就剩这点钱了？留着吃饭吧，陪我聊聊天也行。"
	if s.gifted[i]==s.day: return ["茶杯我洗好了，陪我坐会儿？","礼物我放在茶柜里了。再来一局？","刚才那份礼物，让我想起电台收听众来信的日子。","刚才忙，没顾上谢谢你。别站着了，过来坐。","我想好怎么回礼了。给你画一只走路带风的猫。"][i]
	return RETURN[i] if (s.day+i)%2 else HABITS[i][(s.day+i+1)%3]

static func can_talk(r,i:int) -> bool:
	return open(r.s,i) and City.at_place(r.s,City.GARDEN+i) and not r.busy() and not r.s.courier and not r.s.stall

static func chat(r,i:int,choice:int=-1) -> String:
	var s=r.s
	if not can_talk(r,i) or s.talked[i]==s.day or r.now_minute()+10>1440: return ""
	var line=""
	var story=STORIES[i]
	match s.chapters[i]:
		0:
			if choice not in [0,1]: return ""
			s.memories[i]=choice
			s.chapters[i]=1
			line=story[3+choice]
		1:
			s.chapters[i]=2
			line=story[5+s.memories[i]]
		2:
			if s.friends[i]>=5:
				s.chapters[i]=3
				line=story[7]
				r.unlock("friend"+str(i),NAMES[i]+"的心意")
	if not line: line=HABITS[i][(s.day+i)%3]
	s.talked[i]=s.day
	s.friends[i]=mini(10,s.friends[i]+1)
	s.mood=mini(100,s.mood+4)
	r.spend_minutes(10)
	r.log_item("和"+NAMES[i]+"闲聊 · 交情 %d/10"%s.friends[i])
	return line

static func gifts(s:Dictionary,i:int) -> Array:
	if s.has("retail"): return s.retail.bag.keys()
	# Standard mode has no inventory. Only the little gift stand at the venue is available.
	return LIKES[i]+[0,12]

static func give(r,i:int,item:int) -> String:
	var s=r.s
	if not can_talk(r,i) or item not in gifts(s,i) or s.gifted[i]==s.day or r.now_minute()+5>1440: return ""
	var product=Goods.ITEMS[item]
	if s.has("retail"):
		if s.retail.bag.get(item,0)<=0: return ""
		s.retail.bag[item]-=1
		if s.retail.bag[item]==0: s.retail.bag.erase(item)
	else:
		if s.money<product[1]: return ""
		r.cash(-product[1])
	var liked=item in LIKES[i]
	s.gifted[i]=s.day
	s.friends[i]=mini(10,s.friends[i]+(3 if liked else 1))
	r.spend_minutes(5)
	r.log_item("把"+product[0]+"送给"+NAMES[i]+" · 交情 %d/10"%s.friends[i])
	if liked: return ["以前出海，我总把这个藏在驾驶室里。你怎么知道的？","嘿，正合我意！打完这盘，咱俩分。","太会挑了。今晚的点歌单，你先写。","哎哟，你怎么知道我惦记这口？等我忙完就尝。","就是这个！有它陪着我，今晚又能赶出一页。"][i]
	return ["那我带着巡园去，谢啦。","放茶柜上吧，多谢了。","给我的？我收下啦。","来吃个饭还带东西，下次空手来。","谢谢！我得在漫画里给你留个位置。"][i]
