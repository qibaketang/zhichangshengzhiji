extends RefCounted

const City=preload("res://scripts/data/city.gd")
const Room=preload("res://scripts/data/store_room.gd")
const CAPACITY=12
# Stable save ID = row index. Name, price, satiety, stamina, mood, health, minutes, sprite, accent.
const ITEMS=[
	["奶油面包",8,23,6,0,0,10,"loaf","ee9f46"],
	["牛角可颂",11,24,4,5,0,10,"roll","e98934"],
	["鸡蛋三明治",14,34,9,1,1,12,"wich","ffc753"],
	["草莓蛋糕",18,19,4,15,0,12,"cake","fb7891"],
	["鲜牛奶",7,10,7,0,1,5,"milk","78bfff"],
	["冷萃咖啡",12,0,17,2,0,5,"can","95604a"],
	["蜜桃气泡水",6,0,3,8,0,5,"pop","fa87a1"],
	["柠檬茶",8,3,9,4,0,5,"tea","ffb931"],
	["热乎盖饭",22,48,17,5,1,20,"bowl","cd563d"],
	["鲜虾定食",38,68,27,12,4,30,"box","f98251"],
	["海苔饭团",10,26,7,0,0,8,"rice","308377"],
	["关东煮",16,32,12,5,0,15,"oden","ee8c38"],
	["原味薯片",7,10,2,7,0,5,"chips","f6a321"],
	["黑巧克力",9,8,7,6,0,5,"choc","a94d55"],
	["黄油曲奇",12,21,5,6,0,8,"cookie","e89967"],
	["每日坚果",15,18,9,1,2,8,"nuts","517c48"],
	["蒸汽眼罩",14,0,11,6,0,10,"mask","9079dd"],
	["薄荷湿巾",5,0,2,4,0,2,"wipes","51c7b1"],
	["暖宝宝",10,0,6,3,1,5,"heat","f78341"],
	["舒缓贴",21,0,9,0,4,10,"patch","5b83bd"],
	["全麦吐司",16,35,6,0,2,10,"loaf","b66f3e"],
	["原味酸奶",9,12,6,4,1,5,"milk","85bc4e"],
	["烤鳗鱼便当",31,58,24,8,2,20,"box","b85226"],
	["燕麦能量棒",13,17,13,0,0,5,"choc","79b650"],
	["花香泡脚包",25,0,16,8,3,20,"heat","ab74b0"],
	["红富士苹果",6,11,3,1,1,5,"apple","e74345"],
	["香蕉",6,14,6,0,0,5,"banana","ffce37"],
	["阳光青提",15,15,6,7,2,8,"grape","94cc42"],
	["鲜切西瓜",10,18,4,6,0,8,"melon","fa5253"],
	["田园沙拉",19,23,8,3,4,12,"bowl","699f38"]]
const SHELVES=[
	[0,1,2,3,20],[4,5,6,7,21],[8,9,10,11,22],
	[12,13,14,15,23],[16,17,18,19,24],[25,26,27,28,29]]
const PROMOS=[1,7,10,12,16,2,11]
const CLERKS=["小葵","阿杰","林姨"]

static func fresh() -> Dictionary:
	return {"shop":City.STORE,"basket":{},"bag":{}}

static func count(lines:Dictionary) -> int:
	var n=0
	for qty in lines.values(): n+=qty
	return n

static func valid(state:Dictionary) -> bool:
	if not state.has_all(["zone","retail"]): return false
	var data=state.retail
	if not data is Dictionary or data.get("shop") not in City.SHOPS: return false
	for key in ["basket","bag"]:
		var lines=data.get(key)
		if not lines is Dictionary or lines.size()>CAPACITY: return false
		for id in lines:
			if not id is int or id not in range(ITEMS.size()): return false
			if not lines[id] is int or lines[id] not in range(1,CAPACITY+1): return false
			if key=="basket" and (state.zone!="store" or (id>=20 and data.shop!=City.SUPERMARKET)): return false
	return count(data.bag)<=CAPACITY and count(data.basket)<=CAPACITY

static func goods(s:Dictionary,shelf:int) -> Array:
	if shelf not in range(SHELVES.size()): return []
	if s.retail.shop==City.SUPERMARKET: return SHELVES[shelf]
	return SHELVES[shelf].slice(0,4) if shelf!=5 else []

static func special(s:Dictionary) -> int:
	return PROMOS[(s.day-1+2*(s.retail.shop-City.STORE))%PROMOS.size()]

static func price(s:Dictionary,id:int) -> int:
	var base=ITEMS[id][1]
	if s.retail.shop==City.SUPERMARKET: base-=maxi(1,roundi(base*.12))
	if id==special(s): base-=maxi(1,roundi(base*.2))
	return base

static func total(s:Dictionary) -> int:
	var n=0
	for id in s.retail.basket: n+=price(s,id)*s.retail.basket[id]
	return n

static func remove_one(lines:Dictionary,id:int):
	if lines[id]==1: lines.erase(id)
	else: lines[id]-=1

static func available(s:Dictionary) -> bool:
	return s.hour<24 and not s.result and not s.unread and s.pending<0 and not s.pilot.shift

static func pick(s:Dictionary,id:int) -> bool:
	if s.zone!="store" or not available(s) or id not in goods(s,Room.nearby(s)): return false
	var b=s.retail.basket
	if count(b)>=CAPACITY: return false
	b[id]=b.get(id,0)+1
	return true

static func checkout_reason(s:Dictionary) -> String:
	if Room.nearby(s)!=Room.TILL: return "请到收银台"
	if not available(s): return "当前无法结账"
	if not s.retail.basket: return "购物篮是空的"
	if count(s.retail.basket)+count(s.retail.bag)>CAPACITY: return "背包空间不足，先取出部分商品"
	if total(s)>s.money: return "还差 %d 元，可减少商品数量"%(total(s)-s.money)
	return ""

static func checkout(game) -> bool:
	var s=game.s
	if not valid(s) or checkout_reason(s): return false
	var sum=total(s)
	var n=count(s.retail.basket)
	for id in s.retail.basket:
		var qty=s.retail.basket[id]
		s.retail.bag[id]=s.retail.bag.get(id,0)+qty
		if id not in SHELVES[4]: s.pilot.food_cost+=price(s,id)*qty
	s.retail.basket.clear()
	game.cash(-sum)
	game.note=City.STOPS[s.retail.shop][0]+"  ·  %d 件商品已放入背包    -%d 元"%[n,sum]
	game.log_item(game.note)
	return true

static func use_reason(game,id:int) -> String:
	var s=game.s
	if not s.retail.bag.has(id): return "背包里没有这件商品"
	if not available(s): return "请先完成当前事务"
	var a=ITEMS[id]
	if game.now_minute()+a[6]>City.MIDNIGHT: return "今天来不及使用了"
	if a[2]>=18 and game.hunger()>=90: return "已经吃饱了"
	if not ((a[2] and game.hunger()<100) or (a[3] and s.energy<100) or (a[4] and s.mood<100) or (a[5] and s.pilot.health<100)): return "状态已满"
	return ""

static func snack(game) -> int:
	var best=-1
	for id in game.s.retail.bag:
		if ITEMS[id][2]>0 and not use_reason(game,id) and (best<0 or ITEMS[id][2]>ITEMS[best][2]): best=id
	return best

static func use_item(game,id:int) -> bool:
	if use_reason(game,id): return false
	var a=ITEMS[id]
	var s=game.s
	remove_one(s.retail.bag,id)
	game.spend_minutes(a[6])
	s.energy=mini(100,s.energy+a[3])
	s.mood=mini(100,s.mood+a[4])
	if id in SHELVES[4]: s.pilot.health=mini(100,s.pilot.health+a[5])
	else: game.add_food(a[2],a[5],0)
	game.note=a[0]+"   ·   饱腹 %d    体力 %d    心情 %d    健康 %d"%[game.hunger(),s.energy,s.mood,s.pilot.health]
	game.log_item(game.note)
	return true
