shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float lane = p.x*.71+p.z*.69;
	float fall = p.y+TIME*6.8;
	float stria = sin(lane*14.+.36*sin(fall*1.1))+.52*cos(37.*lane-.22*fall);
	float streak = smoothstep(.52,1.49,stria+sin(fall*1.38+lane*5.)*.43);
	float mist = 1.-smoothstep(-20.,-5.,p.y);
	ALBEDO = mix(vec3(.193,.536,.716),vec3(.825,.965,.999),.28+.54*streak+.18*mist);
}
