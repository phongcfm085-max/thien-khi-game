extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Driver=preload("res://tests/route.gd")
func _init():
	var b=Battle.new(2026)
	var driver=Driver.new()
	for n in 60*87:
		var input=driver.controls(b,n)
		if input[2]:
			b.press(input[2])
		b.tick(1.0/60,input[0],input[1])
		b.sounds.clear()
		if b.state!="playing":
			break
		if n%420==419:
			print("K ",b.killed," pos ",b.pos," dest ",b.focus_point()," dir ",b.assist," hp ",b.hp, " anim ",b.action)
	print(b.state," after ",b.ticks,"s. Damage dealt ",b.damage_dealt)
	quit(0 if b.state=="won" else 1)

