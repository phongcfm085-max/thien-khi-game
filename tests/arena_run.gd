extends SceneTree
class Play:
	extends "res://scripts/main.gd"
	var n=0
	var gifts=0
	var ending=0
	var blue=false
	func save_settings(): pass
	func _ready():
		super()
		mobile=true
		guide_seen=true
		audio.enabled=DisplayServer.get_name()!="headless"
	func tap(key):
		pointer_down(4,skill_center(key))
		release(4)
	func hit_button(key):
		if buttons.has(key):
			pointer_down(6,buttons[key].get_center())
			release(6)
	func _physics_process(dt):
		n+=1
		if n==10: hit_button("hero_pick")
		if n==60: hit_button("arena")
		if page=="boon" and n%45==0:
			hit_button("gift0")
			gifts+=1
		if page=="game":
			var foe=b.nearest(1300,false)
			if foe:
				var gap=b.pos.distance_to(foe.p)
				var direction=b.pos.direction_to(foe.p)
				if stick_id!=0: pointer_down(0,stick_home())
				drag(0,stick_home()+direction*(55 if gap>170 else 0))
				if b.action in ["idle","run","jab"]:
					if b.ace.feather>0 and b.cooldown.ember<=0 and b.mp>=22:
						tap("ember")
					elif foe.mode=="swing" and b.cooldown.ward<=0 and b.mp>=12: tap("ward")
					elif b.wave>1 and gap<115 and b.cooldown.arc<=0 and b.mp>=14: tap("arc")
					elif b.wave==3 and b.cooldown.meteor<=0 and b.mp>=36: tap("meteor")
					elif not pressed.has(3): pointer_down(3,skill_center("bolt"))
			for f in b.ace.bolts:
				if f.blue: blue=true
		super(dt)
		if page in ["lost","won"]:
			ending+=1
			if ending<72: return
			print("Arena ",page," wave ",b.wave," defeated ",b.killed," gifts ",gifts," blue ",blue)
			get_tree().quit(0 if page=="won" and gifts==2 and blue else 1)
		if n>5000: get_tree().quit(1)
func _initialize(): root.add_child.call_deferred(Play.new())
