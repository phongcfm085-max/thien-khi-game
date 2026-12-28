extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Forest=preload("res://scripts/forest.gd")
const DT=1.0/60
var fails=0
var count=0
func expect(value:bool,title:String):
	count+=1
	if not value:
		fails+=1
		push_error("FAIL — "+title)
	else:
		print("PASS — "+title)

func run_frames(b,steps:int,move:Vector2=Vector2.ZERO,fire=false):
	for n in steps:
		b.tick(DT,move,fire)
		b.sounds.clear()

func _init():
	var b=Battle.new(90)
	for p in [Forest.CHEST+Vector2(0,32),Forest.SHRINE+Vector2(0,32),Forest.BOSS,Vector2(230,110),Vector2(1162,461)]:
		var path=b.map.route(b.pos,p)
		expect(not path.is_empty() and not b.map.blocked(p) and path[-1].distance_to(p)<16, "Map route "+str(p))
	for e in b.enemies:
		expect(not b.map.blocked(e.p) and b.map.route(b.pos,e.p).size()>0, "Reachable enemy "+str(e.p))
	expect(b.map.blocked(Vector2(1150,414)) and not b.map.blocked(Vector2(1150,462)), "Pond and stones")
	expect(b.map.slide(Vector2(979,568),Vector2(198,0)).x<1040, "Fast dash cannot cross water")
	expect(b.map.slide(Vector2(222,397),Vector2(0,-275)).y<=125, "Two flights of stairs")
	b.press("nova")
	run_frames(b,62)
	expect(b.killed==0 and b.mp==28 and b.action=="nova","Charge phase and cost")
	run_frames(b,53)
	expect(b.killed==3 and b.action=="fall","Blast and exhaustion")
	var feet=b.pos
	run_frames(b,61,Vector2.RIGHT)
	expect(b.pos.is_equal_approx(feet),"No movement while exhausted")
	run_frames(b,35)
	expect(b.action=="rise","Recovery animation")
	run_frames(b,22)
	expect(b.action=="idle" and b.cooldown.nova>5,"Recovery and cooldown")
	b.press("nova")
	run_frames(b,12)
	expect(b.action!="nova","Not enough mana")
	b.press("dash")
	run_frames(b,4,Vector2.RIGHT)
	b.hurt_hero(55,Vector2.ZERO)
	expect(b.hp==150 and b.pos.x>feet.x+20,"Dash dodges attack")
	run_frames(b,30)
	b.hurt_hero(32,Vector2.ZERO)
	expect(b.hp==118 and b.action=="hit","Hit and damage")
	run_frames(b,90)
	b.pos=Forest.CHEST+Vector2.DOWN*35
	b.press("use")
	expect(b.opened and b.interaction()=="","Chest opens once")
	b.pos=Forest.SHRINE+Vector2.DOWN*32
	b.press("use")
	expect(b.hp==150 and b.mp==100 and b.shrine_cd>0,"Shrine heals and recharges")
	b=Battle.new(2)
	run_frames(b,330,Vector2.ZERO,true)
	expect(b.killed==3, "Basic attacks and auto aim")
	b=Battle.new(3)
	b.press("fire")
	run_frames(b,63)
	expect(b.killed>=1 and b.mp<100 and b.cooldown.fire>0,"Area fireball and cooldown")
	b=Battle.new(1)
	b.pos=Vector2(350,562)
	run_frames(b,2400)
	expect(b.state=="lost" and b.hp==0,"Mobs can defeat an idle player")
	b=Battle.new(4)
	b.enemies.clear()
	b.pos=Vector2(640,385)
	b.boss=b.spawn(2,Vector2(690,374))
	b.phase=1
	run_frames(b,44)
	expect(b.boss.mode=="swing" and not b.boss.struck and b.hp==150,"Boss telegraph before damage")
	run_frames(b,58)
	expect(b.hp<150,"Boss deals damage")
	b.hurt_enemy(b.boss,306,true)
	expect(b.phase==2,"Second boss phase")
	b=Battle.new(7)
	var cast_point=Vector2(397,557)
	expect(b.cast_world("nova",cast_point) and b.aim.is_equal_approx(cast_point) and b.target.is_empty(),"Manually aimed ultimate uses selected ground point")
	expect(b.mp==28 and b.invincible>1.7,"Aimed ultimate spends mana and protects its charge")
	run_frames(b,110)
	expect(b.damage_dealt>=160 and b.effects.any(func(f): return f.name=="scorch"),"Wide ultimate damages a group and makes a large impact")
	b=Battle.new(8)
	b.pos=Vector2(500,550)
	b.face=Vector2.RIGHT
	b.enemies.clear()
	var arc_one=b.spawn(0,Vector2(610,535))
	var arc_two=b.spawn(0,Vector2(670,560))
	b.press("arc")
	run_frames(b,32)
	expect(arc_one.hp<54 and arc_two.hp<54,"Arc skill hits multiple enemies in front")
	b=Battle.new(11)
	b.pos=Vector2(340,550)
	var dash_goal=Vector2(479,550)
	expect(b.move_dash_to(dash_goal),"Point-directed dash starts")
	run_frames(b,14)
	expect(b.pos.x>dash_goal.x-5 and b.pos.x<dash_goal.x+5 and b.action=="idle","Point-directed dash reaches its destination")
	b=Battle.new(12)
	b.raise_ward()
	run_frames(b,10)
	b.hurt_hero(70,Vector2.ZERO)
	expect(b.hp==150 and b.shield==25,"Shield absorbs most incoming damage")
	run_frames(b,10)
	b.hurt_hero(110,Vector2.ZERO)
	expect(b.hp==65 and b.shield==0,"Damage over shield remainder reaches player")
	b=Battle.new(14)
	for n in 210:
		b.tick(DT,Vector2.ZERO,true)
		b.sounds.clear()
	expect(b.damage_dealt>=54 and b.cooldown.bolt>0,"Holding basic spell repeatedly fires on cooldown")
	check_orb()
	check_rain()
	print(count," checks, ",fails," failures")
	quit(1 if fails else 0)


func check_orb():
	var damage=[]
	for frames in [1,85]:
		var b=Battle.new(203)
		b.enemies.clear()
		var e=b.spawn(1,b.pos+Vector2(200,0))
		expect(b.begin_charge(),"Skill 1 can start on press")
		run_frames(b,frames)
		expect(b.shots.is_empty() and b.cooldown.ember==0 and e.hp==126,"Holding does not fire or start cooldown")
		b.charge_held=false
		run_frames(b,12)
		expect(b.shots.size()==1 and b.shots[0].orb and b.cooldown.ember>0,"Release launches exactly one orb")
		run_frames(b,48)
		damage.append(126-e.hp)
		expect(b.effects.any(func(f):return f.name=="scorch") and b.shots.is_empty(),"Orb bursts on contact")
	expect(damage[0]>0 and damage[1]>damage[0],"Holding longer deals more damage")
	var b=Battle.new(204)
	b.mp=31
	expect(not b.begin_charge() and b.mp==31 and b.queue=="","Insufficient MP prevents charging")
	b.mp=100
	b.begin_charge()
	run_frames(b,36)
	b.move_dash_to(b.pos+Vector2(80,0))
	run_frames(b,30)
	expect(b.mp==100 and b.cooldown.ember==0 and b.shots.is_empty(),"Dashing cancels and refunds a held cast")
	b.begin_charge()
	run_frames(b,12)
	b.hurt_hero(5,b.pos-Vector2.RIGHT)
	run_frames(b,30)
	expect(b.hp==145 and b.mp==100 and not b.fired and b.shots.is_empty(),"A hit during charge cancels without a stray shot")

func check_rain():
	var b=Battle.new(205)
	b.enemies.clear()
	var point=Vector2(632,551)
	var inside=b.spawn(1,point+Vector2(48,0))
	var outside=b.spawn(1,point-Vector2(51,0))
	expect(b.cast_world("meteor",point) and b.mp==50 and b.cooldown.nova==0,"Rain uses its own mana and cooldown")
	run_frames(b,24)
	expect(b.meteors.size()==24 and b.meteors[0].p==point,"Rain marks the selected point and surrounding area")
	var unique={}
	for m in b.meteors:
		unique[m.p]=true
	expect(unique.size()==24 and b.meteors[0].left>b.FALL_TIME,"Each rock has a distinct mark before the fall")
	run_frames(b,39)
	expect(b.damage_dealt==0 and b.meteors[0].left>0 and b.meteors[0].left<b.FALL_TIME,"Falling meteors cause no early damage")
	run_frames(b,6)
	expect(inside.hp==58 and outside.hp==126 and b.meteors.size()==23,"First impact only hits inside the red boundary")
	expect(b.effects.any(func(f):return f.name=="crater" and f.p==point) and b.flash==0,"Individual impacts leave a crater without the Explosion flash")
	var old_pos=b.pos
	var next_mark=b.meteors[3].p
	run_frames(b,12,Vector2.RIGHT)
	expect(b.pos.x>old_pos.x and b.meteors.any(func(m):return m.p==next_mark),"Marks stay still when player resumes running")
	expect(not b.cast_world("nova",point) and b.cooldown.nova==0,"Separate cooldown does not waive the Explosion mana cost")
	b.drops.append({"p":b.pos,"name":"blue","time":0.45})
	run_frames(b,1)
	expect(b.cast_world("nova",point) and b.meteors.size()>0,"A mana pickup enables Explosion while the shower continues")
	run_frames(b,86)
	expect(b.meteors.size()>0 and b.effects.any(func(f):return f.name=="pillar"),"Explosion produces a single pillar during rain")
	run_frames(b,160)
	expect(b.meteors.is_empty() and b.effects.all(func(f):return f.name!="falling_hit"),"All meteors finish and expire")
	b=Battle.new(206)
	var bounded=true
	for corner in [Vector2(68,79),Vector2(1276,685),Vector2(68,685),Vector2(1276,79)]:
		for i in b.RAIN_PATTERN.size():
			bounded=bounded and Rect2(45,60,1254,645).has_point(b.mark_position(corner,i))
	expect(bounded,"Aim near any corner keeps all marks on the field")
