extends "res://scripts/main.gd"
## A reproducible playthrough for Godot's Movie Maker mode, without damage
## overrides, custom stats, teleportation or changes to the physics clock.
const Driver=preload("res://tests/route.gd")
var driver=Driver.new()
var n=0
var ending=0
var ultimate_drag_used=false
var ultimate_drag_release=-1
func _ready():
	super()
	mobile=true
	audio.enabled=DisplayServer.get_name()!="headless"
	shake_on=true
	weather=true
	guide_seen=true
	best=0.0

func save_settings():
	pass

func _physics_process(dt):
	n+=1
	if n==79:
		change("start")
	if page=="game":
		var input=driver.controls(b,n)
		if input[2]=="nova" and b.killed>=3 and not ultimate_drag_used:
			var sum=Vector2.ZERO
			var seen=0
			for enemy in b.enemies:
				if enemy.hp>0:
					sum+=enemy.p
					seen+=1
			var aim_point=b.pos+Vector2(210,-70) if seen==0 else (sum/seen)+Vector2(112,-55)
			aim_point=aim_point.clamp(Vector2(68,79),Vector2(1276,685))
			pointer_down(91,skill_center("nova"))
			drag(91,skill_center("nova")+(aim_point-b.pos)*90.0/b.aim_range("nova"))
			ultimate_drag_release=n+24
			ultimate_drag_used=true
		elif ultimate_drag_release>=0 and n>=ultimate_drag_release:
			release(91)
			ultimate_drag_release=-1
		analog=input[0]
		if input[1]:
			pressed[2]="bolt"
		else:
			pressed.erase(2)
		if input[2] and not (input[2]=="nova" and b.killed>=3):
			b.press(input[2])
	super(dt)
	if page=="won" or page=="lost":
		ending+=1
		if ending==94:
			audio.enable(false)
		if ending==108:
			print("REPLAY COMPLETED ",page," ",b.ticks)
			get_tree().quit()
	if n>60*40:
		get_tree().quit(1)

