shader_type spatial;
render_mode specular_schlick_ggx;
varying vec3 world;
varying vec2 disk;
void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	disk = VERTEX.xz/1.29;
}
void fragment(){
	float r = length(disk);
	float ripples = sin(23.*r-5.*TIME)*.52+sin(11.*world.x+16.*world.z+2.*TIME)*.28;
	float glint = smoothstep(.74,.79,ripples);
	float edge = smoothstep(.70,1.,r);
	float fresnel = pow(1.-max(dot(NORMAL,VIEW),0.),2.);
	vec3 deep = mix(vec3(.042,.239,.293),vec3(.112,.543,.549),edge);
	ALBEDO = mix(deep,vec3(.502,.796,.865),fresnel)+vec3(.24,.29,.29)*glint;
	ROUGHNESS = .22+.057*ripples;
	METALLIC = .29;
}
