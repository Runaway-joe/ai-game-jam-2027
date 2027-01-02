shader_type sky;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float clouds(vec2 p){
	return noise(p)*.56+noise(p*2.1)*.27+noise(p*4.3)*.12+noise(p*9.)*.05;
}
void sky(){
	vec3 d=EYEDIR;
	float h=abs(d.y);
	vec3 sky_color=mix(vec3(.71,.83,1.),vec3(.072,.32,.78),smoothstep(0.,.67,h));
	if(d.y<0.)sky_color=mix(vec3(.81,.9,1.),vec3(.34,.53,.84),h);
	vec2 uv=d.xz/(h+.06)*2.1;
	float n=clouds(uv);
	float body=smoothstep(.5,.6,n);
	vec3 cloud=mix(vec3(.48,.64,.9),vec3(1.,.99,.96),smoothstep(.38,.61,clouds(uv+vec2(.08,-.12))));
	COLOR=mix(sky_color,cloud,body*smoothstep(.01,.13,h));
}
