extends SceneTree
## Touch-only route for recording a normal encounter, no modifications to combat.
class Play:
	extends "res://scripts/main.gd"
	var frame_index=0
	var ending=0
	var swaps=0
	var used={}
	var last=""
	var used_fist=false
	var used_sun=false
	var countered=false
	var held_at=-1
	var first_swap=-1
	var previous=-1

	func save_settings(): pass

	func _ready():
		super()
		guide_seen=true
		mobile=true
		audio.enabled=DisplayServer.get_name()!="headless"
		shake_on=true
		weather=true
		best=0.0

	func tap(key:String,point=Vector2.ZERO):
		pointer_down(2,skill_center(key))
		if not point.is_zero_approx(): drag(2,origin+point*zoom)
		release(2)

	func walk(dir:Vector2):
		if dir.is_zero_approx():
			if stick_id==0: release(0)
		else:
			if stick_id!=0: pointer_down(0,stick_home())
			drag(0,stick_home()+dir*56)

	func swap():
		if not buttons.has("swap"): return
		var old=b.ace.active
		pointer_down(8,buttons.swap.get_center())
		release(8)
		if b.ace.active!=old: swaps+=1

	func controls():
		var n=frame_index-100
		var dir=Vector2.ZERO
		var attack=false
		var foe=b.nearest(2500,false)
		var free=b.action in ["idle","run","jab"]
		var distance=b.pos.distance_to(foe.p) if foe else 1000.0
		if n<40:
			pass
		elif n<92:
			dir=Vector2.RIGHT*0.40
		elif n<125:
			dir=Vector2.LEFT
			attack=true
		elif n<179:
			attack=true
			dir=Vector2(0.70,-0.22)
		elif n<298:
			if n==179:
				pointer_down(1,skill_center("ember"))
			if n==273:
				used_fist=b.ace.charge>=1.0 and b.action=="fist"
				release(1)
		elif n<398:
			dir=b.pos.direction_to(b.assist)
			if n==326: tap("dash",b.pos+dir*117)
			if n==368: tap("arc")
		elif n<520:
			if distance>95: dir=b.pos.direction_to(b.assist)
			if n==406: tap("fire")
			if n==460: tap("ward")
			if n>495 and foe and foe.kind!=2: attack=true
		elif swaps==0 or swaps==1:
			if swaps==0:
				swap()
				if swaps==1: first_swap=n
			elif n-first_swap>90 and b.ace.switch_ok(b): swap()
			if distance>176 and foe and foe.kind!=2: dir=b.pos.direction_to(b.assist)
			if n-first_swap<60 and distance<210 and foe and foe.kind!=2: attack=true
		elif b.heart!=Vector2.ZERO:
			if b.pos.distance_to(b.heart)>10: dir=b.pos.direction_to(b.assist)
		elif not foe:
			if b.pos.distance_to(Forest.BOSS)>230:
				dir=b.pos.direction_to(b.assist)
			else:
				dir=Vector2.RIGHT if n%120<60 else Vector2.LEFT
		elif foe.kind!=2:
			if distance>145: dir=b.pos.direction_to(b.assist)
			if distance<210: attack=true
		elif held_at>=0:
			if b.action=="sun":
				drag(1,origin+foe.p*zoom)
				if distance<174: dir=foe.p.direction_to(b.pos)
			if n-held_at>130:
				used_sun=b.ace.charge>=1.0 and b.action=="sun"
				release(1)
				held_at=-1
		elif not used_sun:
			if not countered and n<990:
				if distance>85: dir=b.pos.direction_to(foe.p)
				if foe.mode=="swing" and foe.windup-foe.timer<0.47 and not foe.struck and free and b.cooldown.ward<=0:
					tap("ward")
			elif distance>328: dir=b.pos.direction_to(b.assist)
			elif free and b.mp>=45:
				pointer_down(1,skill_center("nova"))
				held_at=n
		elif not b.ace.marks.is_empty() or b.cooldown.nova>8.72:
			pass
		elif not used.has("meteor"):
			if free and b.mp>=36:
				tap("meteor",foe.p)
			elif b.mp<36: attack=true
		else:
			if distance>158: dir=b.pos.direction_to(b.assist)
			if foe.mode=="swing" and not foe.struck and b.mp>=12 and b.cooldown.ward<=0 and free:
				tap("ward")
			elif b.mp>=14 and distance<95 and b.cooldown.arc<=0 and free:
				tap("arc")
			else: attack=true
		walk(dir)
		if attack and not pressed.has(3): pointer_down(3,skill_center("bolt"))
		if not attack and pressed.has(3): release(3)

	func _physics_process(dt):
		frame_index+=1
		if frame_index==12 and buttons.has("hero_pick"):
			pointer_down(9,buttons.hero_pick.get_center())
			release(9)
		if frame_index==100:
			pointer_down(9,buttons.start.get_center())
			release(9)
		if page=="game": controls()
		var guard_before=b.ace.guard
		super(dt)
		if guard_before>dt and b.ace.guard<=0 and b.ace.active: countered=true
		if b.ace.active:
			for id in b.cooldown:
				if b.cooldown[id]>0.0: used[id]=true
		if b.killed!=previous or b.action!=last:
			last=b.action
			previous=b.killed
			print("%d %s %s killed %d HP %d MP %d pos %s boss %d"%[frame_index-100,"Ace" if b.ace.active else "Mage",last,b.killed,b.hp,b.mp,b.pos,b.boss.hp if b.boss else 0])
		if page in ["won","lost"]:
			ending+=1
			if ending==70: audio.enable(false)
			if ending==84:
				var ok=page=="won" and used_fist and used_sun and swaps==2 and used.size()==8 and countered
				print("Showcase ",page," skill slots ",used.keys()," swaps ",swaps," full charges ",used_fist," ",used_sun," counter ",countered," time ",b.ticks)
				get_tree().quit(0 if ok else 1)
		if frame_index>60*40:
			push_error("Showcase timed out at %s HP %d MP %d"%[b.pos,b.hp,b.mp])
			get_tree().quit(1)

func _initialize():
	root.add_child.call_deferred(Play.new())
