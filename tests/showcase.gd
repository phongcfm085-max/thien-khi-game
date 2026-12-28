extends SceneTree
## Touch-driven playthrough. Can also be recorded using Godot Movie Maker.
class Play:
	extends "res://scripts/main.gd"
	var frame_index=0
	var used={}
	var was_killed=-1
	var used_charge=false
	var used_nova=false
	var ending=0
	var used_rain=false
	var charging_at=-1
	func save_settings():
		pass

	func _ready():
		super()
		guide_seen=true
		mobile=true
		audio.enabled=DisplayServer.get_name()!="headless"
		shake_on=true
		weather=true
		best=0.0

	func tap_skill(key:String):
		pointer_down(2,skill_center(key))
		release(2)

	func walk(dir:Vector2):
		if dir.is_zero_approx():
			if stick_id==0:
				release(0)
		else:
			if stick_id!=0:
				pointer_down(0,stick_home())
			drag(0,stick_home()+dir.normalized()*60)

	func controls():
		var step=Vector2.ZERO
		var attack=false
		var foe=b.nearest(2500,false)
		var free=b.action in ["idle","run","bolt"]
		if b.killed!=was_killed:
			was_killed=b.killed
			print("At %.2f s, %d defeated, HP %d MP %d" % [b.ticks,b.killed,b.hp,b.mp])
		if frame_index==40:
			pointer_down(7,skill_center("meteor"))
			drag(7,origin+Vector2(382,553)*zoom)
		elif frame_index==58:
			release(7)
			used_rain=b.action=="meteor"
		if frame_index<195:
			return
		if b.heart!=Vector2.ZERO:
			step=b.pos.direction_to(b.assist)
		elif not foe:
			step=b.pos.direction_to(b.assist)
		else:
			var distance=b.pos.distance_to(foe.p)
			var visible=b.nearest(b.REACH)
			if not visible or distance>178:
				step=b.pos.direction_to(b.assist)
			if not used_charge and foe.kind==1 and visible and free:
				pointer_down(1,skill_center("ember"))
				charging_at=frame_index
				used_charge=true
			if charging_at>=0:
				if frame_index-charging_at>=83:
					release(1)
					charging_at=-1
			elif foe.kind==2:
				if not used_nova and distance<225 and free and b.mp>=72:
					tap_skill("nova")
					used_nova=b.action=="nova"
				elif b.action in ["idle","run","bolt"] and visible:
					attack=true
					if used_nova and b.mp>=14 and b.cooldown.arc<=0 and distance<190:
						tap_skill("arc")
					elif used_nova and b.mp>=24 and b.cooldown.fire<=0:
						tap_skill("fire")
				if foe.mode=="swing" and not foe.struck and b.mp>=20 and b.cooldown.ward<=0 and used_nova:
					tap_skill("ward")
			elif visible and b.action!="ember" and b.shots.is_empty():
				if b.killed==4 and free and b.mp>=24 and b.cooldown.fire<=0:
					tap_skill("fire")
				else:
					attack=true
		if frame_index==257 and not step.is_zero_approx():
			pointer_down(5,skill_center("dash"))
			drag(5,origin+(b.pos+step*110)*zoom)
			release(5)
		walk(step)
		if attack and not pressed.has(3):
			pointer_down(3,skill_center("bolt"))
		elif not attack and pressed.has(3):
			release(3)

	func _physics_process(dt):
		frame_index+=1
		if frame_index==1:
			change("start")
		if page=="game":
			controls()
		super(dt)
		for id in b.cooldown:
			if b.cooldown[id]>0.0:
				used[id]=true
		if page in ["won","lost"]:
			ending+=1
			if ending==72:
				audio.enable(false)
			if ending==85:
				var ok=page=="won" and used_rain and used_charge and used_nova and used.size()==b.COOLDOWN.size()
				print("Used ",used.keys())
				print("Showcase ",page," rain=",used_rain," charge=",used_charge," nova=",used_nova," time=",b.ticks," damage=",b.damage_dealt)
				get_tree().quit(0 if ok else 1)
		if frame_index>60*38:
			push_error("Showcase timed out at %s, HP %d MP %d" % [b.pos,b.hp,b.mp])
			get_tree().quit(1)
func _initialize():
	root.add_child.call_deferred(Play.new())
