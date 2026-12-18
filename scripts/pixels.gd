extends RefCounted
# Original pixel sprites. Each row describes one scan line. The feet are the pivot.
const HEAD = [
"...........kk...k.......",
".......kkkkbbkkkbk......",
".....kkbhhhbbbbbbkk.....",
"...kkbhhhnnnnhbbbbbk....",
"..kbbhhnhhhhhhhhbbbbkk..",
"...kbhhhbbbbbbhhbbbbbk..",
"..kbhbbbcbbbbbbbcbbbk...",
"..kbbbbcccbbbcbbbcbbbk..",
".kbbcbccbcbbccbbbcbbbk..",
"..kbcccbscccscccbbcck...",
"..kcccbspssspssccbcck...",
"..kcccspppppppppsccck...",
"...kcspcccptppcccpck....",
"..kscptkkppppppkkpckk...",
"..kpsptkwppppppkwpspk...",
"..kssppkkppppppkkppsk...",
"...kkprrpppppppprrpk....",
".....ksppppccppppsk.....",
"......kkssppppsskk......",
"........kksssskk........"]
# Right-facing outdoor walk. Mirror the complete pose for westbound travel.
const SIDE=[
"..........kk....k.......",
".......kkkkbbkkkbkk.....",
".....kkbhhhbbbbbbbk.....",
"....kbbhhnnnnhbbbbbk....",
"...kbbhnhhhhhhhbbbbkk...",
"...kbhhhbbbbbbhhbbbbbk..",
"..kbhbbbccccbbbbbcbbk...",
"..kbbbccccccbbbcccbk....",
"..kbccccbcccscccsck.....",
"...kcccbcccpsccppck.....",
"...kccccccpspcppppk.....",
"...kccccccpspppccpk.....",
"...kcccssspppppttpk.....",
"....kcsptpsppppkkpk.....",
"....kcspppsppppkwppk....",
".....kcssspppppkkppk....",
".....kccssppppprrpk.....",
"......kkksspppppcck.....",
"........kksspppppk......",
".........kksssskk......."]
const SIDE_BODY=[
"........kkdwwkk.........",
".......kdwwwwwfk........",
"......kmmwwwwwdfk.......",
"......kdwwdddwydk.......",
"......kdwdwwwkydk.......",
"......kddwdddkydk.......",
"......kmkyyydkddk.......",
"......kkyyyydkkdk.......",
"......kyooodkkkkk.......",
"......koyyyokvvek.......",
"......koyyyokveek.......",
"......kkkkkkkeekk......."]
const BACK=[
"..kcccbcccccccccbccck...",
"..kcccccbccbccbccccck...",
"...kccccccccccccccck....",
"..kscccccccccccccccsk...",
"..kpscccccccccccccspk..",
"...kkcccccccccccccck....",
".....kcccbccccbccck.....",
"......kkcccccccckk......",
"........kksssskk........"]
const BODY=[
"......kkwwksskwkkk......",
".....kmdwwwkkwwydwk.....",
"....kmwwwdkffkydwwwk....",
"....kwwwwwwffydwwwdk....",
"....kdmkdwwfyfwwkmdk....",
"....kppkdwdyffwwkppk....",
"....kskkdyydkfwdkspk....",
"....kkoyyyddddddkkkk....",
"....kyoookkkkkkkk.......",
"....koyyokvvvveek.......",
"....koyookvvkevek.......",
"....kkkkkevkkkeek.......",
"......kkkke..kkkk.......",
".....kceekk..keeeck.....",
".....kkkkkk..kkkkkk....."]
const PALETTE={
	"k":"1c1930","b":"513043","c":"322235","h":"825046","n":"ae6850",
	"p":"ffdbac","t":"ffedc6","s":"ec9a77","r":"f68a74","w":"fff9e9",
	"d":"acd1e5","m":"6285ac","f":"1d66b4","v":"3e4768","e":"242843",
	"o":"a75037","y":"f0a347"}
var cache={}
func person(index:int, back:bool, step:int, blink:bool, level:int=0, side:bool=false) -> Texture2D:
	var key=[index,back,step,blink,level,side]
	if cache.has(key): return cache[key]
	var pal=PALETTE.duplicate()
	if index in [0,4]:
		if level>=1: pal.f="d84642"
		if level>=2: pal.merge({"w":"7bb5df","d":"4869a8","m":"394377","f":"f9c651"},true)
		if level>=3: pal.merge({"w":"465080","d":"303259","m":"292943","f":"ff7471"},true)
		if level>=4: pal.merge({"w":"36405d","d":"242741","m":"202134","f":"ffc83f","o":"92364b"},true)
		if level==5: pal.merge({"w":"286077","d":"20495d","f":"ffdc90"},true)
		if level==6: pal.merge({"w":"643962","d":"452447","f":"ffcc52"},true)
		if level==7: pal.merge({"w":"f8e1bd","d":"b97a45","m":"34233c","f":"ba3e41"},true)
	match index:
		1: pal.merge({"b":"be6044","h":"f09053","c":"863c39","n":"ffcb73","w":"9eeccc","d":"33a59d","f":"ed7047"},true)
		2: pal.merge({"b":"2d355c","c":"20213f","h":"454d79","n":"666a9c","w":"ffcc5e","d":"dc8454","f":"f9f2ce"},true)
		3: pal.merge({"b":"62394b","h":"a44958","n":"db7061","w":"ff9488","d":"ae4c68","f":"fff4dc"},true)
	if level==1 and index in [1,2,3]:
		pal.merge([{},{"b":"703957","h":"bc5b85","n":"ed9a91","c":"4e304b","w":"ffd57a","d":"e48b64"},
			{"b":"643731","h":"a85342","c":"422331","n":"f28b60","w":"92ece4","d":"6394ce"},
			{"b":"402655","h":"653a74","n":"be66aa","c":"282145","w":"abadff","d":"6c60ae"}][index],true)
	elif level==2 and index in [1,2,3]:
		pal.merge([{},{"b":"273f60","h":"385f84","n":"6dacc3","c":"252841","w":"ffe7dd","d":"c4859d"},
			{"b":"7d7787","h":"aba8b2","n":"dbd4ce","c":"544c68","w":"6685aa","d":"38446d"},
			{"b":"986034","h":"db9c55","n":"ffdd7a","c":"653635","w":"70ddd1","d":"377e92"}][index],true)
	var rows=HEAD.duplicate()
	if back:
		rows.resize(11)
		rows.append_array(BACK)
	elif blink:
		for j in [13,14,15]:
			rows[j]=rows[j].substr(0,7)+("ccppppppcc" if j==15 else "pppppppppp")+rows[j].substr(17)
	rows.append_array(BODY)
	if side:
		rows=SIDE.duplicate()
		rows.append_array(SIDE_BODY)
		if blink: rows[14]="....kcspppsppppccppk...."
	var im=Image.create(26,37,false,Image.FORMAT_RGBA8)
	if index in [1,4]:
		# Long hair behind the shoulders.
		im.fill_rect(Rect2i(3,9,19,14),Color(pal.k))
		im.fill_rect(Rect2i(4,9,17,13),Color(pal.b))
		im.fill_rect(Rect2i(4,20,17,2),Color(pal.c))
		rows[0]=".........kkkkkk........."
		rows[1]="......kkkhhhhhbkkk......"
		rows[2]="....kkhhnnnnnnhhbbkk...."
	if index==3:
		im.fill_rect(Rect2i(18,3,7,8),Color(pal.k))
		im.fill_rect(Rect2i(19,4,5,6),Color(pal.b))
		im.fill_rect(Rect2i(20,4,3,2),Color(pal.h))
		im.fill_rect(Rect2i(19,8,4,2),Color(pal.y))
		rows[0]="........................"
		rows[1]=".......kkkkkkkkk........"
	for y in rows.size():
		for x in rows[y].length():
			var code=rows[y][x]
			if code==".": continue
			var ix=x+1
			var iy=y
			if back and y>=20 and y<=26 and x>=8 and x<=15: code="d" if y==26 else "w"
			if y>28 and step!=0 and not side:
				var lift=(x<12)==(step>0)
				if lift and y>30: iy-=2
				if y>31: ix+=-1 if x<12 else 1
			im.set_pixel(ix,iy,Color(pal[code]))
	if side:
		for leg in [-1,1]:
			var stride=leg*step
			var base=13+leg*2
			var foot=base+stride*4
			for line in 4:
				var a=base+roundi(stride*line*1.25)
				im.fill_rect(Rect2i(a-2,30+line,5,1),Color(pal.k))
				im.fill_rect(Rect2i(a-1,30+line,3,1),Color(pal.v if leg==1 else pal.e))
			var sole=33-(1 if stride<0 else 0)
			im.fill_rect(Rect2i(foot-2,sole,7,3),Color(pal.k))
			im.fill_rect(Rect2i(foot-1,sole,4,2),Color(pal.v))
		var hand=13-3*step
		im.fill_rect(Rect2i(hand-2,25,5,4),Color(pal.k))
		im.fill_rect(Rect2i(hand-1,25,3,3),Color(pal.p))
		if index==2: im.fill_rect(Rect2i(15,12,7,1),Color(pal.k))
	if index==2 and not back and not side:
		for x in [6,14]:
			im.fill_rect(Rect2i(x,12,6,1),Color(pal.k))
			im.fill_rect(Rect2i(x,16,6,1),Color(pal.k))
			im.fill_rect(Rect2i(x,13,1,3),Color(pal.k))
			im.fill_rect(Rect2i(x+5,13,1,3),Color(pal.k))
		im.fill_rect(Rect2i(12,13,2,1),Color(pal.k))
	if index in [0,4] and level>=2 and not back and not side:
		im.fill_rect(Rect2i(11,20,4,1),Color("fff5e7"))
		im.fill_rect(Rect2i(10,21,2,2),Color("fff5e7"))
		im.fill_rect(Rect2i(14,21,2,2),Color("fff5e7"))
		im.fill_rect(Rect2i(16,24,2,1),Color("fff5e7"))
	var tex=ImageTexture.create_from_image(im)
	cache[key]=tex
	return tex

const ICONS={
"phone":["..kkkkkkkk..",".kwwwwwwwwk.",".kwkkkkkkwk.",".kwkllllkwk.",".kwkllbbkwk.",".kwklbbbkwk.",".kwkbbbbkwk.",".kwkbbbbkwk.",".kwkbbbbkwk.",".kwkbbbbkwk.",".kwkkkkkkwk.",".kwwwkkwwwk.",".kddddddddk.","..kkkkkkkk.."],

"coin":[
"....kkkkkk....","..kkllllllkk..",".klyyyyyyyylk.",".klyyoooyyydk.","klyyollloyyydk","klyyolyloyyydk","klyyolyloyyydk","klyyolyloyyydk","klyyollloyyydk",".klyyoooyyydk.",".klyyyyyyyddk.","..kkddddddkk..","....kkkkkk...."],
"bolt":[".......kkk..","......klyk..",".....klyk...","....klyyk...","...klyyk....","..klyyykkkk.","..kyyyyyydk.","..kkkkyydk..","....klydk...","....kydk....","...kydk.....","...kdk......","...kk......."],
"heart":["..kkk...kkk..",".krrrkkkrrrk.","krwwrrrrrrrrk","krwrrrrrrrrrk","krrrrrrrrrrrk","krrrrrrrrrrak",".krrrrrrrrak.",".karrrrrraak.","..karrrraak..","...karraak...","....kaoak....",".....kak.....","......k......"],
"sun":["......k......","..k..kyk..k..",".kyk..k..kyk.","..k.kkkkk.k..","...klyyyyk...","..klyyyyyyk..","kyklyyyyyykyk","..kyyyyyydk..","...kyyyydk...","..k.kkkkk.k..",".kyk..k..kyk.","..k..kyk..k..","......k......"],
"moon":[".....kkkkk...","...kkllyk....","..klyyyk.....",".klyyyk...y..",".klyyyk..yyy.","klyyyyk...y..","klyyyyk......","klyyyyyk....k",".kyyyyyykkkdk",".kdyyyyyyyydk","..kddyyyyydk.","...kkddddkk..",".....kkkk...."],
"case":[".....kkkkk.....","....kwwwwwk....","....kkkkkkk....",".kkkkkkkkkkkkk.","kyyyyyyyyyyyyok","kddddddddddddok","kddddkkkdddddok","koookyyykoooook","kdddklllkddddok","kdddkkkkkddddok","kddddddddddddok","koooooooooooook",".kkkkkkkkkkkkk."],
"note":["....kkkkkk....","..kkggggggkk..",".klkwwwwwwklk.","kgwkkkkkkkkwgk","kgwwwwwwwwwwgk","kgwwkkkkkkwwgk","kgwwwwwwwwwwgk","kgwwkkkkkkwwgk","kgwwwwwwwwwwgk","kgwwkkkwwywwgk","kgwwwwwwyyywgk","kgwwwwwyyyyygk","kgwwwwwwyywwgk","kggggggggggggk",".kkkkkkkkkkkk."],
"chart":[".kkkkkkkkkkkkk.",".kwwwwwwwwwwwk.",".kwgggwwwwwwwk.",".kwwwwwwwrrrwk.",".kwwwwwrrwrrwk.",".kwrrwrwwwrwwk.",".krwwrwwgggwwk.",".kwwwwwwgggwwk.",".kwwgggwgggwwk.",".kwwgggwgggwwk.",".kwwgggwgggwwk.",".kkkkkkkkkkkkk."],
"home":["......kkk......",".....krrrk.kk..","....krrarrkak..","...krrallrrkk..","..krrallllrrk..",".krrallllllrrk.","krrallllllllrrk","kkkllllwwlllkkk","..klbbwwwwbbk..","..klbbkookbbk..","..klllkoykllk..","..klllkookllk..","..kkkkkkkkkkk.."],
"cup":["....k..k......","...kwkkwk.....","....k..k......",".kkkkkkkkkkk..","kwwwwwwwwwwwk.","kkoooooooookkk","kwwwwwwwwwkwbk","kwwwwrrwwwkwbk","kbwwwwwwwbkkk.",".kbwwwwwbk....","..kkkkkkk.....","kbbbbbbbbbbk..",".kkkkkkkkkk..."],
"book":["..kkkkkkkkkk..",".kyyyyyyyyyyk.","krkkkkkkkkkrk.","kakwwwwwwwkrk.","kakwwwwwwwkrk.","kakwwkkwwwkrk.","kakwwwwwwwkrk.","kakwwwwwwwkrk.","kakkkkkkkkkrk.","kakrrrrrrrrrk.","kakrrrrrrrrrk.","kkkkkkkkkkkkk.","kbwwwwwwwwwbk.",".kkkkkkkkkkk.."],
"gear":[".....kkkkk.....","..kk.kbbbk.kk..",".kbbkkbbbkkbbk.",".kbggbbbbbbgbk.","..kgbbkkkbbgk..","kkgbbkkkkkbbgkk","kbbbbkwwwkbbbbk","kbbbgkwwwkgbbbk","kggbgkwwwkgbggk","kkgbbgkkkgbbgkk","..kgbbgggbbgk..",".kbggbbbbbggbk.",".kggkkgbgkkggk.","..kk.kgggk.kk..",".....kkkkk....."],
"star":["......k......",".....klk.....",".....kyk.....","....klyyk....","kkkklyyyykkkk","klyyyyyyyyydk",".klyyyyyyydk.","..klyyyyydk..","...kyyyyydk..","..klyyyyydk..","..kyydkdyydk.","..kykk.kkyk..","..kk.....kk.."],
"arrow":["kkkkkkkkkkkkk","klllllllllllk",".kyyyyyyyyyk.","..kyyyyyyyk..","...kyyyyydk..","....kyyydk...",".....kydk....","......k......"],
"flag":[".kk...........",".kykkkkk...kk.",".kkrrrrrkkkrk.",".kkrlrrrrrrrk.",".kkrlrrrrrrak.",".kkrrrrrraaak.",".kkrrrkkrrrak.",".kkkkk..kkkkk.",".kwk..........",".kwk..........",".kwk..........",".kwk..........","kkkkk........."],
"bus":["..kkkkkkkkkkkkkkkk....",".kyyyyyyyyyyyyyyyykk..","kyyyyyyyyyyyyyyyyyyyk.","kykkkkkkkkkkkkkkkkkyk.","kykwbbkbbbkbbkbbbbkyk.","kykbbbkbbbkbbkbbbbbkyk","kykgggkgggkggkgggggkyk","kykkkkkkkkkkkkkkkkkkyk","kyyyyyyyyyyyyyyyyyyyyk","krdddddddddddddddddwlk","kyykkkkkyyyyyykkkkkyyk",".kkkgggkkkkkkkkgggkkk.","...kgwgk......kgwgk...","....kkk........kkk...."],
"pin":["....kkkk....","..kkrrrrkk..",".krlrrrrrrk.",".krrkkkkrrk.","krrkwwwwkrrk","krrkwwwwkrrk",".krkwwwwkrk.",".krrkkkkrrk.","..krrrrrrk..","...krrrrk...","....krrk....",".....kk....."]
}
func icon(id:String) -> Texture2D:
	if cache.has(id): return cache[id]
	var rows=ICONS[id]
	var palette={"k":"26203a","l":"fff8ae","y":"ffcf3f","o":"9f4a28","d":"f59132","a":"bd3956","r":"ff6067","w":"fffced","b":"90ceef","g":"4682b4"}
	var im=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var code=rows[y][x]
			if code!=".": im.set_pixel(x,y,Color(palette[code]))
	var tex=ImageTexture.create_from_image(im)
	cache[id]=tex
	return tex
