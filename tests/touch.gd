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
	aim_drag.position=node.origin+aim_point*node.zoom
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
	dash_drag.position=node.origin+dash_point*node.zoom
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
	test_skills()
	print(assertions," touch checks, ",errors," failures")
	node.queue_free()
	await process_frame
	quit(1 if errors else 0)


func step(frames:int):
	for i in frames:
		node._physics_process(1.0/60)

func test_skills():
	node.begin()
	check(node.SKILL_LABELS.size()==7 and not node.SKILL_LABELS.has("bolt") and node.SKILL_LABELS.ember=="Skill 1","Basic attack sits outside seven numbered spells")
	var home=node.stick_home()
	var start=node.b.pos
	finger(0,home,true)
	node.drag(0,home+Vector2(51,0))
	var orb=node.skill_center("ember")
	finger(1,orb,true)
	node.drag(1,orb+Vector2(-44,0))
	step(75)
	check(node.b.charge==1 and node.b.shots.is_empty() and node.b.pos.x>start.x+36,"Walk while holding charge at full power")
	finger(1,orb,false)
	step(1)
	check(node.b.shots.size()==1 and node.b.shots[0].v.x<0 and node.b.shots[0].locked.is_empty(),"Manual aim beats auto-target when released")
	check(node.stick_id==0 and not node.b.charge_held,"Release leaves movement finger active")
	finger(0,home,false)
	node.begin()
	var basic=node.skill_center("bolt")
	finger(1,basic,true)
	node.drag(1,basic+Vector2(0,-64))
	step(14)
	check(node.b.shots.size()==1 and node.b.shots[0].v.y<0,"Basic attack supports drag aiming")
	finger(2,orb,true)
	step(16)
	check(node.b.action=="ember" and node.b.charge_held,"Skill 1 takes priority over held basic attack")
	node.release(2,true)
	step(18)
	check(node.b.action=="bolt" and node.b.cooldown.ember==0 and node.b.mp==100,"Touch cancellation resumes basic attack without spending MP")
	finger(1,basic,false)
	node.begin()
	finger(1,orb,true)
	step(20)
	node.change("pause")
	node.change("continue")
	step(24)
	check(node.b.shots.is_empty() and not node.b.charge_held and node.b.mp==100,"Pause clears charge and refunds MP")
	var goal=node.b.pos+Vector2(155,-49)
	finger(2,node.skill_center("meteor"),true)
	node.drag(2,node.origin+goal*node.zoom)
	finger(2,node.origin+goal*node.zoom,false)
	step(26)
	check(node.b.meteors.size()==24 and node.b.meteors[0].p.distance_to(goal)<0.5 and node.b.cooldown.nova==0,"Dragged rain has its own target and cooldown")
	var left=node.b.meteors[0].left
	node.change("pause")
	step(10)
	check(node.b.meteors[0].left==left,"Pausing freezes all warning clocks")
	node.begin()
	var key=InputEventKey.new()
	key.keycode=KEY_1
	key.pressed=true
	node._input(key)
	step(40)
	key.pressed=false
	node._input(key)
	step(2)
	check(node.b.shots.size()==1 and node.b.shots[0].orb,"Number key holds and releases Skill 1")
