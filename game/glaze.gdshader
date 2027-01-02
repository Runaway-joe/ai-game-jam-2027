shader_type spatial;
render_mode specular_disabled;
uniform vec4 pigment : source_color;

void fragment(){
	float ndv = clamp(dot(NORMAL,VIEW),0.,1.);
	float rim = 1.-smoothstep(.08,.44,ndv);
	float sky = clamp((INV_VIEW_MATRIX * vec4(NORMAL,0.)).y*.5+.5,0.,1.);
	// Reserve highlight room for ivory cloth, hair and the blade.
	ALBEDO = pigment.rgb*mix(vec3(.76,.78,.87),vec3(.94,.94,.96),sky);
	EMISSION = mix(vec3(.022,.043,.071),vec3(.165,.124,.069),sky)*rim;
}
void light(){
	float n = dot(NORMAL,LIGHT);
	float band = .13+.52*smoothstep(-.065,.085,n)+.29*smoothstep(.62,.79,n);
	// Local warm light is gentler than the sunlight, even at arm's length.
	float energy = LIGHT_IS_DIRECTIONAL ? 1.0 : .53;
	DIFFUSE_LIGHT += LIGHT_COLOR*ATTENUATION*band*energy/PI;
}
