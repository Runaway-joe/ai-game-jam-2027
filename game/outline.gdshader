shader_type spatial;
render_mode unshaded,cull_front;
void vertex(){
	VERTEX+=normalize(NORMAL)*.0045;
}
void fragment(){
	ALBEDO=vec3(.028,.039,.074);
}
