extends RefCounted
## Forest Clearing 01. The original 40 × 22 tile plan is fitted to the painted map.
const CELLS = Vector2i(40, 22)
const TILE_SIZE = 32
const SIZE = Vector2(1344, 756)
const START = Vector2(222, 598)
const SHRINE = Vector2(1148, 161)
const CHEST = Vector2(1209, 143)
const BOSS = Vector2(675, 277)
const LIGHTS = [Vector2(260,520), Vector2(485,584), Vector2(759,653), Vector2(281,348)]
const ROCKS = [
	[59,121,41,48], [135,163,23,14], [171,78,83,24], [268,88,22,16],
	[301,159,24,17], [334,94,25,17], [430,90,50,24],
	[521,100,24,20], [570,156,42,46], [627,161,28,22], [665,181,24,16],
	[739,117,47,26], [880,171,17,22], [976,191,53,27], [1084,114,36,32],
	[1130,81,24,21], [1265,134,35,27], [1250,215,76,30], [1100,190,29,27],
	[341,248,35,16], [24,269,18,15], [28,352,57,23], [115,402,32,18],
	[299,385,9,9], [513,333,21,18], [469,296,39,19], [425,449,51,23],
	[338,471,23,17], [373,497,14,16], [448,502,43,25], [510,491,34,30],
	[559,513,21,13], [24,536,38,26], [118,579,48,27], [241,558,9,8],
	[325,722,42,28], [466,626,10,8], [715,595,25,19], [714,559,21,15],
	[758,557,32,39], [831,569,38,21], [877,552,24,13], [895,532,19,16],
	[776,689,10,8], [913,719,44,22], [900,488,32,21], [956,457,23,18],
	[1066,400,23,19], [1313,322,23,18], [1247,583,23,20],
	[577,317,19,12], [551,367,20,14], [644,323,12,10], [700,323,12,10],
	[759,317,17,12], [785,374,19,13], [826,330,22,20], [881,339,39,22],
	[594,484,16,14], [1148,157,19,12], [1209,144,14,9]
]
const WALLS = [
	Rect2(0,182,200,63), Rect2(260,183,60,57), Rect2(319,151,41,67),
	Rect2(354,141,61,46), Rect2(414,122,63,44),
	Rect2(0,290,202,68), Rect2(259,298,80,54),
	Rect2(329,278,46,50), Rect2(369,205,37,105),
	Rect2(401,193,43,51), Rect2(444,178,35,44), Rect2(477,141,44,59),
	Rect2(517,378,17,43),Rect2(518,432,15,48),Rect2(525,472,49,16),
	Rect2(805,391,16,65),Rect2(695,470,105,21),
]
const LOGS = [
	[47,245,126,279,13], [391,643,482,676,15], [544,170,578,207,12],
	[998,253,1059,228,15], [1201,278,1268,302,12], [1192,718,1264,689,12]
]
const SHORE = [
	Vector2(1087,354),Vector2(1144,328),Vector2(1208,321),Vector2(1255,342),
	Vector2(1267,385),Vector2(1311,407),Vector2(1309,521),Vector2(1282,547),
	Vector2(1175,618),Vector2(1102,622),Vector2(1027,592),Vector2(1019,554),
	Vector2(1045,520),Vector2(1100,491),Vector2(1119,421),Vector2(1084,389)]
const STONES = Rect2(1083,448,109,29)
const STEP = 14
var coast = PackedVector2Array(SHORE)
var grid = AStarGrid2D.new()
const PATCHES = preload("res://scripts/forest_patches.gd").PATCHES
const RESTORE_DELAY = 90.0
const REGROW_DURATION = 16.0
var broken_patches = {}
var rock_patches = {}

func shatter(point:Vector2, radius:float) -> PackedVector2Array:
	var debris = PackedVector2Array()
	for index in PATCHES.size():
		var anchor:Vector2 = PATCHES[index][0]
		if point.distance_to(anchor) >= radius:
			continue
		if not broken_patches.has(index):
			debris.append(anchor)
		broken_patches[index] = RESTORE_DELAY
	if not debris.is_empty():
		refresh_grid()
	return debris

func regrow(delta:float, occupied:PackedVector2Array):
	var changed = false
	for index in broken_patches.keys():
		broken_patches[index] = maxf(0.0, broken_patches[index]-delta)
		if broken_patches[index] > 0.0:
			continue
		var is_occupied = false
		for rock_index in rock_patches:
			if rock_patches[rock_index] != index:
				continue
			for point in occupied:
				if inside_rock(point, ROCKS[rock_index], 12.0):
					is_occupied = true
					break
			if is_occupied:
				break
		if not is_occupied:
			broken_patches.erase(index)
			changed = true
	if changed:
		refresh_grid()

func clearing_alpha(index:int) -> float:
	return smoothstep(0.0, REGROW_DURATION, broken_patches.get(index, 0.0))

func inside_rock(point:Vector2, rock:Array, radius:float) -> bool:
	var dx:float = point.x-rock[0]
	var dy:float = point.y-rock[1]
	if absf(dx)>rock[2]+radius or absf(dy)>rock[3]+radius:
		return false
	return Vector2(dx/(rock[2]+radius), dy/(rock[3]+radius)).length_squared()<1.0

func refresh_grid():
	for x in range(96):
		for y in range(54):
			var c=Vector2i(x,y)
			grid.set_point_solid(c,blocked(grid.get_point_position(c),10.0))

func _init():
	for i in ROCKS.size():
		var point = Vector2(ROCKS[i][0], ROCKS[i][1])
		if point.distance_to(CHEST)<28 or point.distance_to(SHRINE)<28:
			continue
		for j in PATCHES.size():
			if Geometry2D.is_point_in_polygon(point, PackedVector2Array(PATCHES[j][3])):
				rock_patches[i] = j
				break
	grid.region = Rect2i(0,0,96,54)
	grid.cell_size = Vector2(STEP, STEP)
	grid.offset = Vector2(7,7)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	refresh_grid()

func water(p:Vector2) -> bool:
	return p.x > 1015 and Geometry2D.is_point_in_polygon(p,coast) and not STONES.has_point(p)

func blocked(p: Vector2, radius:float = 8.0) -> bool:
	if p.x < 34 or p.x > 1295 or p.y < 75 or p.y > 695 or water(p):
		return true
	for r in WALLS:
		if r.grow(radius).has_point(p):
			return true
	for i in ROCKS.size():
		if broken_patches.has(rock_patches.get(i, -1)):
			continue
		if inside_rock(p, ROCKS[i], radius):
			return true
	for l in LOGS:
		if absf(p.x-l[0]) > 130 or absf(p.y-l[1]) > 80:
			continue
		if Geometry2D.get_closest_point_to_segment(p,Vector2(l[0],l[1]),Vector2(l[2],l[3])).distance_to(p)<l[4]+radius:
			return true
	return false

func slide(p:Vector2, motion:Vector2, radius:float=8.0) -> Vector2:
	if motion.is_zero_approx():
		return p
	var steps = maxi(1,ceili(motion.length()/5.0))
	var d = motion/steps
	for i in steps:
		if not blocked(p+d,radius):
			p += d
		else:
			if d.x and not blocked(p+Vector2(d.x,0),radius):
				p.x += d.x
			if d.y and not blocked(p+Vector2(0,d.y),radius):
				p.y += d.y
	return p

func clear_way(a:Vector2,b:Vector2,rad:float) -> bool:
	var n = ceili(a.distance_to(b)/10.0)
	for i in range(1,n):
		if blocked(a.lerp(b,float(i)/n),rad):
			return false
	return true

func snap_cell(p: Vector2) -> Vector2i:
	var c = Vector2i(p/STEP)
	var best = c
	var dist = INF
	for dx in range(-2,3):
		for dy in range(-2,3):
			var k = c + Vector2i(dx,dy)
			if grid.is_in_boundsv(k) and not grid.is_point_solid(k):
				var test = grid.get_point_position(k).distance_squared_to(p)
				if test < dist:
					dist = test
					best = k
	return best

func route(a:Vector2,b:Vector2) -> PackedVector2Array:
	if clear_way(a,b,8):
		return PackedVector2Array([b])
	var path = grid.get_point_path(snap_cell(a),snap_cell(b))
	if path.size() > 1:
		path.remove_at(0)
	return path

