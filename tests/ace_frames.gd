extends SceneTree
## Export the game's actual frames as transparent PNGs. Use a graphics driver
## and pass an unused absolute .zip pathname after -- on the command line.
const DIRECTIONS=["xuong","phai","len","trai","cheo_xuong_phai","cheo_xuong_trai","cheo_len_phai","cheo_len_trai"]
const VECTORS=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]
const GROUPS={
	"dung_yen":"idle","di_cham":"walk","chay":"run","danh_thuong":"jab",
	"chay_danh":"run_jab","skill_1_tu_hoa_quyen":"fist","skill_1_phong_hoa_quyen":"fist_throw",
	"skill_2_hoa_toc":"rush","skill_3_loc_xich_viem":"spin","skill_4_tam_dieu":"flock",
	"skill_5_phan_hoa":"parry","skill_6_tu_dai_nhat":"sun","skill_6_tha_dai_nhat":"sun_throw",
	"skill_7_phuong_giang":"dive","trung_don":"hit","nga":"dead"
}
const VFX=["thieu_dot","vet_lua","dam_lua","bien_lua","mat_troi","phuong_hoang","loc_lua","bung_no"]
class RenderRow:
	extends "res://scripts/view.gd"
	var fx=-1
	var direction=0
	var act=""
	func _ready():
		setup_paint()
		b.ace.active=true

	func _draw():
		if act=="" and fx<0: return
		b.face=VECTORS[direction].normalized()
		b.velocity=b.face*96 if act=="run_jab" else Vector2.ZERO
		b.fired=act.ends_with("_throw")
		b.action="run" if act=="walk" else act.trim_prefix("run_").trim_suffix("_throw")
		b.ace.walk=act=="walk"
		for index in 8:
			var x=index*224+112
			if fx>=0:
				AceArt.effect(self,fx,index,Vector2(x,112),202)
			else:
				b.anim=index
				draw_set_transform(Vector2(x,184),0,Vector2.ONE*2.88)
				AceArt.sprite(self,AceArt.pose(b,hero_row(b.face),index),Vector2.ZERO)
				screen_transform()

var viewport=SubViewport.new()
var row=RenderRow.new()
var archive=ZIPPacker.new()
var total=0
var errors=0

func capture(path:String):
	row.queue_redraw()
	await RenderingServer.frame_post_draw
	var scene=viewport.get_texture().get_image()
	var seen={}
	for i in 8:
		var image=scene.get_region(Rect2i(224*i,0,224,224))
		var name=path+"/%02d.png"%(i+1)
		var rect=image.get_used_rect()
		if not rect.has_area() or rect.position.x<=0 or rect.position.y<=0 or rect.end.x>=224 or rect.end.y>=224:
			push_error("Check margins: %s %s"%[name,rect])
			errors+=1
		var png=image.save_png_to_buffer()
		seen[hash(png)]=true
		if archive.start_file(name)!=OK or archive.write_file(png)!=OK or archive.close_file()!=OK:
			push_error("Unable to export "+name)
			errors+=1
		total+=1
	if seen.size()!=8:
		push_error("Duplicate pose in "+path)
		errors+=1

func _initialize():
	export_rows.call_deferred()

func export_rows():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].ends_with(".zip") or FileAccess.file_exists(args[0]) or DisplayServer.get_name()=="headless":
		push_error("Use a graphics driver and a new ZIP path")
		quit(1)
		return
	if archive.open(args[0])!=OK:
		quit(1)
		return
	viewport.size=Vector2i(1792,224)
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(row)
	for group in GROUPS:
		row.act=GROUPS[group]
		var directions=[0,1,2,3]
		if row.act=="run": directions=[0,1,2,3,4,5,6,7]
		elif row.act in ["spin","flock","parry","sun","sun_throw","dive","hit","dead"]: directions=[1,3]
		for d in directions:
			row.direction=d
			await capture("Ace/"+group+"/"+DIRECTIONS[d])
	for i in VFX.size():
		row.fx=i
		await capture("VFX/"+VFX[i])
	if archive.close()!=OK: errors+=1
	print("%d PNGs, %d errors"%[total,errors])
	quit(0 if errors==0 else 1)
