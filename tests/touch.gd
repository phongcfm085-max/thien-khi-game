extends SceneTree
class InputTest:
	extends "res://scripts/main.gd"
	func save_settings():
		pass

var node=InputTest.new()
var errors=0
var assertions=0

func check(good,what):
	assertions+=1
	if not good:
		push_error("Failed: "+what)
		errors+=1
	else:
		print("PASS ",what)

func finger(id:int,point:Vector2,down:bool):
	var event=InputEventScreenTouch.new()
	event.index=id
	event.position=point
	event.pressed=down
	node._input(event)

func tap(pos:Vector2):
	finger(0,pos,true)
	finger(0,pos,false)

func _initialize():
	run.call_deferred()

func run():
	root.add_child(node)
	node.audio.enable(false)
	node.started=true
	node.guide_seen=true
	node.set_physics_process(false)
	await process_frame
	await process_frame
	check(node.buttons.has("start"),"Title screen")
	tap(node.buttons.start.get_center())
	await process_frame
	await process_frame
	check(node.page=="game","Start by touch")
	var from=node.b.pos
	finger(0,node.stick_home(),true)
	var drag=InputEventScreenDrag.new()
	drag.index=0
	drag.position=node.stick_home()+Vector2(52,0)
	node._input(drag)
	finger(1,node.skill_center("bolt"),true)
	for i in 66:
		node._physics_process(1.0/60)
	check(node.b.pos.x>from.x+32 and node.b.damage_dealt>0,"Hold a spell while running")
	finger(1,Vector2.ZERO,false)
	check(node.stick_id==0 and node.pressed.is_empty(),"Only the second finger releases")
	finger(0,Vector2.ZERO,false)
	check(node.analog==Vector2.ZERO and node.stick_id==-99,"Joystick releases")
	tap(node.skill_center("dash"))
	node._physics_process(1.0/60)
	check(node.b.action=="dash","Tap dash")
	for i in 13:
		node._physics_process(1.0/60)
	var aim_point=node.b.pos+Vector2(170,-45)
	finger(2,node.skill_center("nova"),true)
	var aim_drag=InputEventScreenDrag.new()
	aim_drag.index=2
	aim_drag.position=node.skill_center("nova")+(aim_point-node.b.pos)*90.0/(node.Battle.REACH+360.0)
	node._input(aim_drag)
	finger(2,aim_drag.position,false)
	check(node.b.action=="nova" and node.b.aim.distance_to(aim_point)<1.0,"Drag ultimate to chosen map location")
	for i in 230:
		node._physics_process(1.0/60)
	var dash_start=Vector2.ZERO
	var dash_point=Vector2.ZERO
	for y in range(130,650,35):
		for x in range(100,1250,35):
			var candidate_start=Vector2(x,y)
			if node.b.map.blocked(candidate_start,8):
				continue
			for angle in 24:
				var candidate=candidate_start+Vector2.RIGHT.rotated(TAU*angle/24.0)*120.0
				if not node.b.map.blocked(candidate,8) and node.b.map.clear_way(candidate_start,candidate,7):
					dash_start=candidate_start
					dash_point=candidate
					break
			if dash_start!=Vector2.ZERO:
				break
		if dash_start!=Vector2.ZERO:
			break
	node.b.pos=dash_start
	node.b.velocity=Vector2.ZERO
	node.camera_step(0.0,true)
	finger(3,node.skill_center("dash"),true)
	var dash_drag=InputEventScreenDrag.new()
	dash_drag.index=3
	dash_drag.position=node.skill_center("dash")+(dash_point-node.b.pos)*90.0/153.0
	node._input(dash_drag)
	finger(3,dash_drag.position,false)
	check(node.b.action=="dash" and node.b.dash_dest.distance_to(dash_point)<1.0,"Drag dash to chosen map location")
	await process_frame
	await process_frame
	tap(node.buttons.pause.get_center())
	var clock=node.b.ticks
	node._physics_process(1.0/60)
	check(node.page=="pause" and node.b.ticks==clock,"Pause freezes combat")
	await process_frame
	await process_frame
	tap(node.buttons.map.get_center())
	check(node.page=="map","Open map")
	node.escape()
	node.escape()
	check(node.page=="game","Back to battle")
	node.b.invincible=0
	node.b.hurt_hero(900,Vector2.ZERO)
	for i in 92:
		node._physics_process(1.0/60)
	await process_frame
	await process_frame
	check(node.page=="lost","Defeat screen")
	tap(node.buttons.start.get_center())
	check(node.page=="game" and node.b.hp==150 and node.b.killed==0,"Clean retry")
	await process_frame
	await process_frame
	tap(node.buttons.map.get_center())
	check(node.page=="map","Quest opens map")
	node.escape()
	check(node.page=="game","Dismiss map")
	node.escape()
	await process_frame
	await process_frame
	tap(node.buttons.skills.get_center())
	await process_frame
	await process_frame
	var old_orb_slot=node.skill_center("orb")
	tap(node.buttons["slot/orb"].get_center())
	await process_frame
	await process_frame
	tap(node.buttons["slot/fire"].get_center())
	check(node.skill_order[2]=="orb" and node.skill_center("fire")==old_orb_slot,"Swap spells on the touch bar")
	node.escape()
	node.escape()
	finger(4,node.skill_center("orb"),true)
	for i in 60:
		node._physics_process(1.0/60)
	check(node.b.shots.is_empty() and node.aim_charge>0.95,"Hold orb without firing early")
	finger(4,node.skill_center("orb"),false)
	for i in 8:
		node._physics_process(1.0/60)
	check(node.b.shots.size()==1 and node.b.shots[0].orb and node.b.cooldown.fire==0.0,
		"Release charged orb without using Fireball cooldown")
	node.change("start")
	node.b.enemies.clear()
	var walk_start=node.b.pos
	var stick=node.stick_home()
	finger(5,stick,true)
	drag.index=5
	drag.position=stick+Vector2(52,0)
	node._input(drag)
	var barrage=node.skill_center("barrage")
	finger(6,barrage,true)
	aim_drag.index=6
	aim_drag.position=barrage+Vector2(0,-90)
	node._input(aim_drag)
	for i in 45:
		node._physics_process(1.0/60)
	check(node.b.pos.x>walk_start.x+64 and node.b.cast_direction.dot(Vector2.UP)>0.99 and node.b.move_row==1,
		"Second finger aims the red lane upward while the first keeps running right")
	check(node.b.cooldown.barrage>0 and node.b.cooldown.bolt==0 and node.b.mp<92.0,
		"Held Skill 1 repeats and leaves the basic attack separate")
	finger(6,aim_drag.position,false)
	finger(5,drag.position,false)
	for i in 24:
		node._physics_process(1.0/60)
	var meteor=node.skill_center("meteor")
	finger(7,meteor,true)
	aim_drag.index=7
	aim_drag.position=meteor+Vector2(-40,-30)
	node._input(aim_drag)
	var landing=node.aim_world
	finger(7,aim_drag.position,false)
	check(node.b.action=="meteor" and node.b.aim.distance_to(landing)<1.0 and node.b.cooldown.nova==0,
		"Meteor has its own draggable slot and keeps Explosion ready")
	print(assertions," touch checks, ",errors," failures")
	node.queue_free()
	await process_frame
	quit(1 if errors else 0)

