extends RefCounted
# Native pixel art. Bake static fixtures once per storefront, animate actors and lights separately.
const Goods=preload("res://scripts/data/retail.gd")
const City=preload("res://scripts/data/city.gd")
const K="302940"
const W="fff8da"
const HONEY="ffcb7e"
const GLASS="386580"
const PAL=["f96a4b","f8c24c","82bf58","399b9e","fac487","9598d8","ea795f","fff1af"]
var art:Image
var swatches={}
var sprites={}
var backdrop
var racks=[]
var shop=-1
var main:String
var dark:String
var pop:String

func rect(x:int,y:int,w:int,h:int,color:String):
	if not swatches.has(color): swatches[color]=Color(color)
	art.fill_rect(Rect2i(x,y,w,h),swatches[color])

func cut(x:int,y:int,w:int,h:int,c:String,n:int=1):
	rect(x+n,y,w-2*n,h,c)
	rect(x,y+n,n,h-2*n,c)
	rect(x+w-n,y+n,n,h-2*n,c)

func edge(x:int,y:int,w:int,h:int,c:String):
	cut(x,y,w,h,K)
	cut(x+1,y+1,w-2,h-2,c)

func dot(x:int,y:int,c:String):
	rect(x,y,1,1,c)

func pack(id:int):
	if sprites.has(id): return sprites[id]
	var saved=art
	art=Image.create(24,24,false,Image.FORMAT_RGBA8)
	var a=Goods.ITEMS[id]
	var col=a[8]
	var shade=Color(col).darkened(.32).to_html(false)
	var light=Color(col).lightened(.48).to_html(false)
	var kind=a[7]
	match kind:
		"loaf","roll","cookie":
			for j in range(3):
				var x=2+j*5
				var y=7 if kind=="loaf" else (4 if j==1 else 9)
				cut(x,y,10,12,K,2)
				cut(x+1,y+1,8,10,shade,2)
				cut(x+1,y+1,7,8,col,2)
				rect(x+3,y+2,4,1,W)
				rect(x+2,y+3,2,2,light)
				if kind=="cookie":
					for n in 4: rect(x+2+n*3%6,y+3+n*2,2,1,"854834")
		"wich","rice","cake":
			for j in 9: rect(10-j,4+j,4+2*j,8,K)
			rect(3,13,18,6,W)
			for j in 9: rect(11-j,5+j,2+2*j,1,W)
			for j in 3: rect(6+j*4,11-j%2,2,1,"f3c98e")
			if kind=="rice":
				rect(8,13,8,7,K)
				rect(9,14,5,5,col)
				for j in 7: dot(8+j,9+(j*7)%4,"c9b5a4")
			else:
				rect(3,14,18,3,col)
				rect(3,18,18,1,shade)
				if kind=="wich":
					rect(4,13,16,2,"69a03e")
					rect(5,11,13,1,"ffa96d")
				else:
					edge(8,3,8,7,"fb4e4a")
					rect(10,2,5,2,"60974a")
					rect(10,5,2,2,W)
		"milk","pop","can","tea":
			edge(5,6,14,16,shade)
			rect(7,7,9,13,col)
			if kind=="milk":
				rect(6,3,12,4,K)
				rect(7,4,10,2,W)
				rect(7,7,7,5,W)
			elif kind=="can":
				rect(6,5,12,2,K)
				rect(7,6,10,1,W)
			else:
				rect(8,2,8,5,K)
				rect(9,3,6,2,col)
				rect(9,5,6,2,W)
			rect(6,10,12,7,light)
			cut(9,10,6,7,shade,2)
			rect(10,11,4,2,col)
			rect(7,8,1,11,W)
			rect(10,19,6,1,light)
		"box","bowl","oden":
			if kind=="oden":
				for j in 3:
					rect(6+j*5,2+j%2,1,10,K)
					edge(4+j*5,4+j%2,6,6,HONEY if j==1 else col)
			edge(2,8,20,12,shade)
			rect(4,10,16,8,col)
			rect(3,10,18,4,K)
			for j in 5:
				cut(4+j*3,7+(j*3)%2,4,5,[W,col,HONEY,"94cb42","f66141"][j])
			if kind=="box":
				rect(12,9,1,10,K)
				rect(5,15,5,3,W)
				rect(14,15,5,2,"feda83")
			else:
				rect(4,14,16,2,W)
				rect(7,20,10,1,K)
		"banana":
			for j in 2:
				for n in 15:
					var y=7+j*4+int(sin(n*PI/15)*6)
					rect(4+n,y,3,6,K)
				for n in range(1,14):
					var y=8+j*4+int(sin(n*PI/15)*6)
					rect(5+n,y,1,4,col)
					dot(5+n,y,W)
		"grape":
			rect(11,2,2,7,"774142")
			cut(12,3,7,4,"37895b")
			for j in 3:
				for i in 3-j:
					var x=3+6*i+j*3
					var y=6+5*j
					edge(x,y,7,7,shade)
					cut(x+1,y+1,4,4,col)
					dot(x+2,y+2,W)
		"apple","melon":
			cut(3,6,18,15,K,4)
			cut(4,7,16,13,"419758" if kind=="melon" else shade,3)
			cut(5,7,14,11,col,3)
			if kind=="apple":
				rect(11,3,2,7,K)
				cut(13,3,6,4,"479957")
				rect(6,10,2,4,W)
				rect(8,9,3,1,W)
			else:
				rect(3,4,18,5,K)
				rect(4,5,16,6,col)
				for j in 4: rect(6+j*3,8+(j%2)*4,1,2,K)
		_:
			var low=kind in ["mask","wipes","patch","choc"]
			var y=6 if low else 3
			edge(2,y,20,22-y,shade)
			rect(4,y+1,15,18-y,col)
			rect(5,y+2,1,16-y,light)
			rect(4,y+2,16,1,light)
			rect(4,19,16,1,light)
			cut(6,y+4,12,13-y,W,2)
			if kind=="choc":
				for j in 3:
					for k in 2: rect(6+j*4,10+k*4,3,3,"73402e")
			elif kind=="patch":
				rect(11,10,3,7,col)
				rect(9,12,7,3,col)
			elif kind=="mask":
				rect(7,12,10,2,shade)
				rect(8,14,3,1,shade)
				rect(14,14,3,1,shade)
			elif kind=="wipes":
				rect(9,4,7,8,K)
				rect(10,5,5,7,W)
			else:
				cut(9,9,6,6,"e99b36" if kind=="chips" else shade)
				rect(10,10,3,3,light)
	sprites[id]=ImageTexture.create_from_image(art)
	art=saved
	return sprites[id]

func prepare(id:int):
	if id==shop: return
	shop=id
	var large=shop==City.SUPERMARKET
	main=["1e9c87","367fc1","d44b34"][id-City.STORE]
	dark=["165462","23447d","873447"][id-City.STORE]
	pop=["f29742","eeb849","56b37b"][id-City.STORE]
	art=Image.create(512,288,false,Image.FORMAT_RGBA8)
	floor_tiles()
	backwall()
	var width=128 if large else 170
	for i in (4 if large else 3):
		var x=i*width
		match i:
			0: bakery(x+6,width-10)
			1: fridge(x+5,width-10)
			2: hot_case(x+5,width-10)
			3: fruit(x+5,width-10)
	# Tiled skirting, long shadows and cold cabinet light.
	rect(0,111,512,3,"6a494b")
	rect(0,114,512,2,"bc8668")
	for i in 3:
		var x=90+166*i
		cut(x-68,179,139,21,"c79571",4)
		cut(x-65,177,134,20,"ac795d",3)
		cut(x-62,180,126,15,"76555c",2)
	for i in 6:
		var x=width+10+i*18
		rect(x,116,9,2,"ffefc9")
		rect(x+2,119,6,1,"fff3d3")
	# Entrance rug, anti-slip strips, inset floor arrows and edge of glass storefront.
	edge(201,224,110,40,dark)
	rect(204,226,104,31,main)
	for j in 13: rect(206,227+2*j,100,1,dark)
	for j in 3:
		for k in 5:
			rect(242+j*12+k,236+k,3,2,W)
			rect(250+j*12-k,236+k,3,2,W)
	for x in [0,324]:
		rect(x,253,188,35,K)
		rect(x,255,188,4,W)
		rect(x,259,188,3,main)
		rect(x,262,188,26,GLASS)
		for j in 4:
			rect(x+3+j*47,263,41,25,"7ebaca")
			for k in 14: rect(x+4+j*47+k,281-k,5,3,"c3e5db")
	plant(19,242)
	plant(492,242)
	baskets(166,243)
	backdrop=ImageTexture.create_from_image(art)
	racks=[]
	for j in 3:
		art=Image.create(128,52,false,Image.FORMAT_RGBA8)
		if j<2: island(j)
		else: counter()
		racks.append(ImageTexture.create_from_image(art))
	art=null

func floor_tiles():
	rect(0,0,512,288,"c09979")
	for row in 10:
		for k in 18:
			var x=k*32-(row%2)*16
			var y=row*20+110
			var tone=["f3d8ac","f8dfb5","f8e4bf","fae8c5"][(k*3+row*7+k*row)%4]
			if row in [1,5]: tone="d7e1cd" if shop!=11 else "ffcb97"
			rect(x,y,31,19,tone)
			rect(x,y,31,1,"fff2d2")
			rect(x,y,1,19,"fff4d8")
			rect(x+3,y+1,9,1,"fff3ce")
			rect(x+1,y+17,5,2,"e5cba8")
			dot(x+17,y+14,"e8cba4")
	for j in 9:
		for k in 11:
			rect(23+j*54+k,129-k,3,1,"fff4da")
	for x in [12,494]:
		rect(x,120,5,121,main)
		rect(x+1,120,1,121,W)
		for j in 10: rect(x,128+j*12,5,1,dark)

func backwall():
	rect(0,0,512,111,"e9b478")
	for i in 65:
		rect(i*8,0,7,110,"f7cb8a")
		rect(i*8,0,1,110,"ffdfa3")
	rect(0,0,512,38,dark)
	rect(0,0,512,30,main)
	for x in range(0,512,16):
		rect(x,0,1,30,dark)
		rect(x+1,0,1,30,"ffffff")
	rect(0,30,512,3,W)
	rect(0,33,512,2,pop)
	for x in [14,145,274,405]:
		edge(x,35,92,6,"e8a961")
		rect(x+3,36,86,3,"ffffdd")
		rect(x+8,41,76,1,W)
		rect(x+16,42,60,1,"ffe69b")

func bars(x,y,w):
	rect(x,y,w,5,K)
	rect(x,y,w,3,"a7c5c9")
	rect(x,y,w,1,W)
	for k in range(x+3,x+w-6,12):
		rect(k,y+1,6,3,GOLD_COLOR)
		rect(k+1,y+2,3,1,"cb563a")

const GOLD_COLOR="ffe577"

func stock(x:int,y:int,width:int,seed:int,bottles=false):
	for j in int(width/8.0):
		var xx=x+j*8
		var k=(seed+j/2*3)%8
		var col=PAL[k]
		var h=9+(k+seed)%4
		var yy=y-h
		rect(xx,yy+1,7,h-1,K)
		if bottles:
			rect(xx+2,yy-1,3,3,W)
			rect(xx+2,yy-2,3,1,col)
		rect(xx+1,yy+1,5,h-1,col)
		rect(xx+1,yy+2,1,h-3,W)
		rect(xx+1,yy+4,5,4,W)
		rect(xx+2,yy+5,3,2,col)
		rect(xx+2,y-1,4,1,"ac6844")

func fridge(x:int,w:int):
	edge(x,47,w,65,"294869")
	rect(x+2,48,w-4,12,"5c9fb9")
	var size=(w-3)/3
	for j in 3:
		var xx=x+2+j*size
		rect(xx,61,size-1,49,"a8dee0")
		rect(xx+2,62,size-5,45,"34638a")
		rect(xx+2,61,size-5,2,"e3ffff")
		for n in 3:
			var y=75+n*15
			stock(xx+3,y,size-6,j*3+n,true)
			bars(xx+2,y,size-5)
		for k in 19:
			rect(xx+4+k,89-k,2,1,"c0ecf2")
			if k<13: dot(xx+4+k,92-k,"cbffff")
		rect(xx+size-4,77,2,13,K)
		rect(xx+size-4,78,1,10,W)
	rect(x+2,108,w-4,3,GLASS)
	for j in range(x+6,x+w-5,4): rect(j,109,2,2,K)

func bakery(x:int,w:int):
	edge(x,47,w,65,"a2523c")
	rect(x+2,60,w-4,49,"704243")
	for i in 3:
		var y=74+i*15
		rect(x+4,y-12,w-8,11,"934933")
		for j in int((w-8)/12):
			var xx=x+5+j*12
			var high=6+(j+2*i)%4
			cut(xx,y-high,11,high,"d97831",2)
			cut(xx+1,y-high,9,high-2,HONEY,2)
			rect(xx+3,y-high+1,4,2,"fff5b0")
			for k in 3: rect(xx+3+k*2,y-high+3,1,2,"e18833")
		bars(x+3,y,w-6)
	for j in 3:
		rect(x+3+j*(w-8)/2,59,2,48,HONEY)
	rect(x+1,59,w-2,3,HONEY)
	rect(x+2,60,w-4,1,W)
	rect(x+2,108,w-4,3,"b47348")

func hot_case(x:int,w:int):
	edge(x,47,w,65,"b5563c")
	rect(x+2,60,w-4,50,"734041")
	rect(x+3,61,w-6,2,"ffeb9c")
	for i in 2:
		var y=81+i*19
		for j in int((w-8)/18):
			var xx=x+5+j*18
			edge(xx,y-13,17,13,"bb5841")
			rect(xx+2,y-11,6,8,W)
			rect(xx+9,y-11,6,8,["ef9955","e27d3e","fdbf50"][(j/2+i)%3])
			rect(xx+9,y-10,3,4,"79b447")
			rect(xx+5,y-8,2,2,"e86641")
			if (i+j/2)%2:
				rect(xx+2,y-11,6,8,"fbd56a")
				rect(xx+7,y-11,7,7,"fdf6d6")
				rect(xx+10,y-11,2,7,"326754")
				rect(xx+3,y-10,2,4,"ac5238")
			dot(xx+13,y-10,W)
			rect(xx+1,y-2,15,1,HONEY)
		bars(x+3,y,w-6)
	for j in 4: rect(x+4+j*(w-10)/3,63,2,42,"efa66b")
	rect(x+2,105,w-4,6,"bd7350")

func fruit(x:int,w:int):
	edge(x,47,w,65,"50773e")
	for i in 3:
		for j in 3:
			var size=(w-6)/3
			var xx=x+3+j*size
			var yy=62+i*16
			edge(xx,yy,size,16,"bd7848")
			for k in 10:
				var fx=xx+2+k%5*6
				var fy=yy+1+k/5*5
				cut(fx,fy,7,6,K)
				cut(fx+1,fy,5,5,["e9653e","98d645","f6bb42","8597df"][(i+j*3)%4])
				dot(fx+2,fy+1,W)
			rect(xx+1,yy+12,size-2,2,HONEY)

func island(j:int):
	edge(1,3,126,47,dark)
	rect(3,4,122,43,"99604b")
	rect(3,4,122,7,"ffdb95")
	for i in 2:
		var y=24+i*16
		if j==0:
			for n in 10:
				var x=6+11*n
				var c=PAL[(n/2+i*2+1)%8]
				var h=11 if n<6 else 9
				rect(x,y-h,10,h,K)
				rect(x+1,y-h+1,8,h-2,c)
				rect(x+1,y-h+1,8,1,W)
				cut(x+2,y-8,6,6,GOLD_COLOR if i==0 else "8b533d")
				rect(x+2,y-8,5,2,"fff2ce")
				rect(x+1,y-h+3,1,5,W)
		else:
			for n in 7:
				var x=6+16*n
				var c=["6fa2dd","b190d1","e27884","6ab7ad"][(n/2+i)%4]
				if n<4 and i:
					cut(x+2,y-12,10,12,K,2)
					rect(x+4,y-14,5,2,c)
					rect(x+3,y-10,8,9,c)
					rect(x+5,y-7,5,4,W)
				else:
					edge(x,y-10,15,10,c)
					rect(x+2,y-8,10,4,W)
					rect(x+4,y-7,6,2,c)
					rect(x+8,y-3,5,1,W)
		bars(4,24+i*16,120)
	rect(2,45,124,4,main)
	for x in [2,123]:
		rect(x,4,3,42,HONEY)
		rect(x,4,1,42,W)
	edge(41,0,46,11,main)
	rect(46,9,36,1,pop)

func counter():
	edge(1,12,126,38,dark)
	rect(3,13,122,9,"ffd195")
	rect(3,13,122,1,W)
	rect(4,23,120,24,main)
	for k in 6: rect(42+k*7,15,4,2,"d49564")
	rect(4,25,120,3,W)
	rect(4,29,120,2,pop)
	for k in 12: rect(6+k*10,32,1,14,dark)
	edge(6,5,30,15,"657895")
	rect(9,7,24,9,"133552")
	for j in 4: rect(11+j*5,9,3,4,"70e3c3")
	edge(18,18,8,5,"6f738d")
	edge(75,16,15,7,"36456d")
	rect(78,17,8,2,"f26953")
	edge(94,0,29,22,"874440")
	for j in 2:
		for k in 4:
			rect(96+k*6,2+j*9,5,7,PAL[k+j*3])
			rect(97+k*6,4+j*9,3,3,W)
		rect(95,9+j*9,26,1,HONEY)

func baskets(x,y):
	for i in 4:
		edge(x,y-i*4-11,25,12,main)
		rect(x+1,y-i*4-10,23,1,W)
	for i in 5: rect(x+3+i*4,y-19,2,4,dark)

func plant(x,y):
	edge(x-8,y-16,17,16,"e7894c")
	rect(x-7,y-14,14,3,HONEY)
	for j in 13:
		var xx=x+int(9*sin(j*1.6))
		var yy=y-31+j
		cut(xx-5,yy,10,7,"287257",2)
		cut(xx-4,yy,7,5,"73ad49",2)
		rect(xx-3,yy+1,4,1,"ced858")
