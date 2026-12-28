extends RefCounted
## Positions are in original atlas pixels. The mobile imports are half size.
## All characters share the same ground pivot, independent of cape or staff.
const STRIDE=preload("res://assets/stride.png")
const CAST=preload("res://assets/spell_poses.png")
const FLAME=preload("res://assets/flames.png")
const RUN_CELL=Vector2(362,362)
const SPELL_CELL=Vector2(313.5,313.5)
const RUN_FOOT=[
	Vector2(196,302),Vector2(554,327),Vector2(919,305),Vector2(1273,327),
	Vector2(190,692),Vector2(553,696),Vector2(912,689),Vector2(1276,692),
	Vector2(181,1037),Vector2(548,1055),Vector2(908,1052),Vector2(1267,1056)]
# One footprint and one gem location for each of four views/choreographies.
const FOOT=[
	Vector2(160,278),Vector2(456,278),Vector2(750,280),Vector2(1074,278),
	Vector2(160,608),Vector2(466,608),Vector2(782,609),Vector2(1107,609),
	Vector2(163,920),Vector2(474,920),Vector2(775,921),Vector2(1101,921),
	Vector2(153,1230),Vector2(466,1212),Vector2(752,1230),Vector2(1120,1231)]
const GEM=[
	Vector2(216,114),Vector2(526,151),Vector2(875,129),Vector2(1210,165),
	Vector2(160,487),Vector2(408,470),Vector2(718,384),Vector2(1026,366),
	Vector2(222,797),Vector2(550,728),Vector2(806,665),Vector2(1197,752),
	Vector2(67,1144),Vector2(499,984),Vector2(864,1212),Vector2(1028,1163)]
const POSE_SCALE=[0.21,0.21,0.21,0.21,0.203,0.203,0.203,0.203,
	0.222,0.222,0.222,0.222,0.21,0.21,0.21,0.21]
const PROJECTILE=[
	[4,5,4,4], [0,1,2,3], [8,8,9,11], [0,1,2,3]]
const LIFT=[0,5,8,0]
const HIGH=[13,7,10,13]
const SLAM=[14,4,9,14]

const REST=preload("res://assets/rest.png")
const FIRING=preload("res://assets/firing.png")
const REST_FOOT=[Vector2(207,345),Vector2(569,345),Vector2(931,345),Vector2(1293,345),
	Vector2(194,705),Vector2(556,705),Vector2(918,705),Vector2(1280,705),
	Vector2(188,1067),Vector2(550,1067),Vector2(912,1067),Vector2(1274,1067)]
const FIRING_FOOT=[Vector2(193,299),Vector2(546,328),Vector2(900,308),Vector2(1261,328),
	Vector2(189,693),Vector2(541,697),Vector2(898,691),Vector2(1256,693),
	Vector2(178,1051),Vector2(540,1059),Vector2(899,1057),Vector2(1257,1059)]
const FIRING_GEM=[Vector2(324,167),Vector2(676,167),Vector2(1029,167),Vector2(1391,167),
	Vector2(189,535),Vector2(541,535),Vector2(898,535),Vector2(1256,535),
	Vector2(309,806),Vector2(671,806),Vector2(1030,806),Vector2(1388,806)]

const RECOVER=preload("res://assets/recover.png")
const RECOVER_FOOT=[
	Vector2(154,299),Vector2(455,297),Vector2(750,300),Vector2(1080,298),
	Vector2(163,611),Vector2(468,608),Vector2(766,611),Vector2(1080,609),
	Vector2(150,908),Vector2(458,907),Vector2(753,911),Vector2(1080,911),
	Vector2(177,1223),Vector2(477,1224),Vector2(752,1223),Vector2(1093,1223)]

static func paint(c:CanvasItem,tex:Texture2D,cell:Vector2,id:int,anchor:Vector2,
		at:Vector2,scale:float,flip:bool=false,color:Color=Color.WHITE):
	var corner=Vector2(id%4,id/4)*cell
	var pivot=anchor-corner
	var sz=cell*scale
	if flip:
		pivot.x=cell.x-pivot.x
		sz.x=-sz.x
	var dst=Rect2(at-pivot*scale,sz)
	var src=Rect2(corner*0.5,cell*0.5)
	c.draw_texture_rect_region(tex,dst,src,color)

static func pose(c:CanvasItem,id:int,at:Vector2,d:int,color:Color):
	paint(c,CAST,SPELL_CELL,id,FOOT[id],at,POSE_SCALE[id],d==3 and (id<4 or id>7),color)

static func tip(id:int,d:int) -> Vector2:
	return (GEM[id]-FOOT[id])*POSE_SCALE[id]*Vector2(-1 if d==3 and (id<4 or id>7) else 1,1)

static func step_index(d:int,phase:float) -> int:
	var row=[4,0,8,0][d]
	return row+floori(phase*0.5)%4

static func step_offset(d:int,phase:float) -> Vector2:
	# The extended steps are airborne. Counter the travelling foot while it
	# bears weight. Ease through the middle of each contact, including turns.
	var cycle=phase*PI*0.5
	var x=sin(cycle)*1.65 if d==1 or d==3 else 0.0
	return Vector2(-x if d==3 else x,-1.65*(1.0+sin(cycle)))

static func run(c:CanvasItem,d:int,phase:float,at:Vector2,color:Color):
	var id=step_index(d,phase)
	paint(c,STRIDE,RUN_CELL,id,RUN_FOOT[id],at+step_offset(d,phase),0.166,d==3,color)

static func dash(c:CanvasItem,d:int,at:Vector2,color:Color):
	if d==0 or d==2:
		var id=step_index(d,0.0)
		paint(c,STRIDE,RUN_CELL,id,RUN_FOOT[id],at-Vector2(0,5),0.166,false,color)
	else:
		pose(c,12,at-Vector2(0,3),d,color)

static func flame(c:CanvasItem,row:int,frame:int,at:Vector2,w:float,color:Color=Color.WHITE):
	# The centre of the molten rock, the blast core, the fireball and the
	# bottom of the ground vent are four different effect origins.
	var k=clampi(frame,0,3)
	var pivot=Vector2([157,471,783,1097][k],[246,479,784,1191][row])
	var unit=[285.0,262.0,244.0,253.0][row]
	paint(c,FLAME,SPELL_CELL,k+row*4,pivot,at,w/unit,false,color)

static func rest(c:CanvasItem,d:int,seconds:float,at:Vector2,color:Color):
	# Give the breath and brim adjustment different cadences. Both heels
	# stay planted while the hand moves up, blinks, then returns to the hip.
	var t=fposmod(seconds,5.8)
	var key=0
	if t>4.96:
		key=1
	elif t>4.64:
		key=3
	elif t>4.52:
		key=2
	elif t>4.37:
		key=3
	elif t>3.6 or (t>1.7 and t<2.72):
		key=1
	var id=[4,0,8,0][d]+key
	var breath=0.163+0.0013*sin(seconds*2.65)
	paint(c,REST,RUN_CELL,id,REST_FOOT[id],at,breath,d==3,color)

static func firing(c:CanvasItem,d:int,phase:float,at:Vector2,color:Color):
	var id=step_index(d,phase)
	paint(c,FIRING,RUN_CELL,id,FIRING_FOOT[id],at+step_offset(d,phase),0.166,d==3,color)

static func running_tip(d:int,phase:float) -> Vector2:
	var id=step_index(d,phase)
	return step_offset(d,phase)+(FIRING_GEM[id]-FIRING_FOOT[id])*0.166*Vector2(-1 if d==3 else 1,1)

static func recovery(c:CanvasItem,d:int,at:Vector2,action:String,s:float,color:Color):
	var key=mini(3,int(s/0.133))
	if action=="rise":
		key=3-mini(3,int(s/0.155))
	var id=[4,0,8,0][d]+key
	if action=="hit":
		id=[13,12,14,12][d]
		if (d==1 or d==3) and s>0.16:
			id=15
		if s<0.09:
			color*=Color(1.65,1.16,1.12)
	paint(c,RECOVER,SPELL_CELL,id,RECOVER_FOOT[id],at,0.197,d==3,color)
