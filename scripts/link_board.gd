extends RefCounted

# Each tile is a four-bit N/E/S/W mask. Follow actual connections, including
# alternative solutions. A known path is used only for generation and hints.
const PATHS=[
	[5,6,1,2,3,8,9],
	[5,0,1,6,7,12,13,14,9],
	[5,10,11,12,7,2,3,4,9],
	[5,6,11,12,7,8,3,4,9],
	[5,0,1,2,7,12,13,8,9],
	[5,10,11,6,1,2,3,8,9]]
const OFFSETS=[-5,1,5,-1]
var tiles=[]
var solution=[]
var lit=[]
var path=[]
var hints=0
var turns=0

func port(delta:int) -> int: return 1<<OFFSETS.find(delta)
func rotate(mask:int) -> int: return ((mask<<1)&15)|(mask>>3)

func start(seed_value:int,level:int,skill:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	hints=1+int(skill/2.0)
	turns=0
	path=PATHS[rng.randi_range(0,PATHS.size()-1)].duplicate()
	if rng.randi_range(0,1):
		for i in path.size(): path[i]=(2-int(path[i]/5.0))*5+path[i]%5
	solution.resize(15)
	solution.fill(0)
	for j in path.size():
		var at=path[j]
		var incoming=8 if j==0 else port(path[j-1]-at)
		var outgoing=2 if j==path.size()-1 else port(path[j+1]-at)
		solution[at]=incoming|outgoing
	tiles=solution.duplicate()
	var indexes=path.duplicate()
	for i in mini(4+int(level/2.0),path.size()):
		var at=indexes.pop_at(rng.randi_range(0,indexes.size()-1))
		tiles[at]=rotate(tiles[at])
		if rng.randi_range(0,1) and solution[at] not in [5,10]:
			tiles[at]=rotate(tiles[at])
	# Prevent a solved board on creation, even with a shortcut.
	if connected(): tiles[5]=rotate(tiles[5])
	connected()

func turn(at:int) -> bool:
	if at not in range(tiles.size()) or tiles[at]==0: return false
	tiles[at]=rotate(tiles[at])
	turns+=1
	return connected()

func assist() -> bool:
	if hints<=0: return false
	for at in path:
		if tiles[at]!=solution[at]:
			tiles[at]=solution[at]
			hints-=1
			return connected()
	return connected()

func connected() -> bool:
	lit.clear()
	if not (tiles[5]&8): return false
	var at=5
	var incoming=8
	while at not in lit:
		if not (tiles[at]&incoming): break
		lit.append(at)
		var out=tiles[at]^incoming
		if at==9 and out==2: return true
		var direction=[1,2,4,8].find(out)
		if direction==-1: break
		if (at%5==0 and out==8) or (at%5==4 and out==2): break
		at+=OFFSETS[direction]
		if at<0 or at>=15: break
		incoming=1<<((direction+2)%4)
	return false
