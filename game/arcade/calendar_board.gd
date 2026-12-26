extends RefCounted

# Eight columns. The first two rows are months, followed by days and optional weekdays.
const PIECES := [[0,1,2,8,9],[0,1,2,9],[0,1,2,8],[0,1,8,9],[0,1,9,10],[0,1,2,3],[0,1,2,8],[0,1,2,9],[0,1,8],[0,1,2,8,9],[0,1,8],[0,1,2]]
# Keep the eight-bit row stride for all layouts.
const BEGINNER := [[0,1,2,8,9],[0,1,2,8,9],[0,1,2,8],[0,1,2,8],[0,1,2,9],[0,1,8],[0,1,8],[0,1]]
var grid := Vector2(8,6)
var mini := false
var dates := []
var pieces: Array
var cells := {}
var options := {}
var target := 0
var count := 10
var result := {}
var dead := {}

static func turn(shape: Array, flip: bool) -> Array:
	var out := []
	var x := 8
	var y := 8
	for p in shape:
		var a: int = 7-(p%8 if flip else p/8)
		var b: int = p/8 if flip else p%8
		x = mini(a,x)
		y = mini(b,y)
		out.append(a+8*b)
	for i in out.size(): out[i] -= x+8*y
	out.sort()
	return out

func _init(level := 1):
	pieces = [BEGINNER,PIECES.slice(0,10),PIECES][level]
	count = pieces.size()
	mini = level==0
	if mini:
		grid = Vector2(7,5)
		for row in 5:
			for x in (range(1,6) if row in [0,4] else range(7)):
				dates.append(row*8+x)
	else:
		for i in 12: cells[1+i%6+8*(i/6)] = str(i+1)+"月"
		dates = range(16,47)
	for i in 31: cells[dates[i]] = str(i+1)
	if level==2:
		grid.y = 7
		for i in 7: cells[48+i] = "周"+"日一二三四五六"[i]
	for pos in cells: options[pos] = []
	for i in count:
		var shape: Array = pieces[i]
		var seen := []
		for k in 8:
			shape = turn(shape,k==4)
			if shape in seen: continue
			seen.append(shape)
			for base in 56:
				var mask := 0
				for p in shape:
					if base%8+p%8>=8 or not cells.has(base+p):
						mask = 0
						break
					mask |= 1<<(base+p)
				if mask: options[base+shape[0]].append([i,mask,base,shape])

func date(d: Dictionary) -> void:
	target = 1<<dates[d.day-1]
	if mini: return
	var m: int = d.month-1
	target |= 1<<(1+m%6+8*(m/6))
	if cells.has(48):
		# Start with Monday when Sunday-first would strand a single corner.
		var start := 1 if (d.day==25 and d.weekday==1) or (d.day==31 and d.weekday==5) else 0
		for i in 7: cells[48+i] = "周"+"日一二三四五六"[(i+start)%7]
		target |= 1<<(48+(d.weekday+7-start)%7)

func solve(fixed: Dictionary) -> bool:
	result.clear()
	dead.clear()
	var free := 0
	for p in cells: free |= 1<<p
	free ^= target
	var left := (1<<count)-1
	for i in fixed:
		if free & fixed[i][1] != fixed[i][1]: return false
		free ^= fixed[i][1]
		left ^= 1<<i
	return _fill(free,left)

func _fill(free: int,left: int) -> bool:
	if not free: return not left
	# Reject isolated squares before branching.
	var neighbors := (free<<8)|(free>>8)|((free&0x7f7f7f7f7f7f7f)<<1)|((free&0xfefefefefefefe)>>1)
	if free & ~neighbors: return false
	var key := Vector2i(free & 0xfffffff,free>>28)
	if dead.has(key) and dead[key].has(left): return false
	var pos := 0
	var bits := free & -free
	while bits>1:
		bits >>= 1
		pos += 1
	var tried := []
	for move in options[pos]:
		var i: int = move[0]
		if not left & (1<<i) or free & move[1]!=move[1]: continue
		if move[1] in tried: continue
		tried.append(move[1])
		if _fill(free^move[1],left^(1<<i)):
			result[i] = move
			return true
	if not dead.has(key): dead[key] = {}
	dead[key][left] = true
	return false
