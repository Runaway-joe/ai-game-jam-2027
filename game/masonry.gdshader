shader_type spatial;
render_mode specular_disabled;
varying vec3 pos;
varying vec3 normal;
uniform bool turf=false;
uniform bool wall=false;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	bool top=normal.y>.6;
	vec2 p=top?pos.xz:vec2(pos.x+pos.z,pos.y);
	float stain=noise(p*1.4)*.62+noise(p*5.)*.25+noise(p*22.)*.13;
	vec2 grid=p+.5;
	if(!top){grid=p*vec2(.72,1.45);grid.x+=floor(grid.y)*.5;}
	float seed=hash(floor(grid));
	vec2 f=abs(fract(grid)-.5);
	float edge=.5-max(f.x,f.y)-.055*max(0.,stain-.42);
	float aa=clamp(length(fwidth(p))*.38,.002,.09);
	float seam=1.-smoothstep(.003-aa,.003+aa,edge);
	vec3 base=wall?vec3(.40,.405,.43):vec3(.51,.464,.39);
	if(!top&&!wall)base=vec3(.34,.201,.132);
	vec3 stone=base*(.66+.25*seed+.42*stain);
	stone+=.07*(1.-smoothstep(.01,.031+aa,edge));
	stone*=1.-seam*.42;
	float moss=smoothstep(.65,.79,stain+.22*seam+.19*noise(p*.3)-.13);
	if(turf&&top)moss=1.;
	if(top&&!wall&&!turf){
		float r=length(pos.xz);
		float band=min(abs(r-5.65),abs(r-5.86));
		float crest=abs(abs(fract(atan(pos.z,pos.x+.0001)*1.909859+.5)-.5)*.8+abs(r-5.75)-.26);
		float inlay=1.-smoothstep(.02,.04+aa,min(band,crest));
		stone=mix(stone,vec3(.89,.57,.19),inlay*smoothstep(.23,.48,stain));
	}
	ALBEDO=mix(stone,mix(vec3(.085,.17,.087),vec3(.39,.51,.16),stain),moss);
}
