shader_type spatial;
uniform vec4 col : source_color = vec4(0.7);
uniform int kind = 3;
uniform float slope = 0.0;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
 return mix(mix(h(i), h(i+vec2(1.0,0.0)), f.x), mix(h(i+vec2(0.0,1.0)), h(i+vec2(1.0,1.0)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5; float s = 0.0; for(int i = 0; i < 4; i++){ s += a*n(p); p *= 2.03; a *= 0.5; } return s; }
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
 bool flr = abs(wn.y) > 0.7;
 vec2 uv = flr ? wp.xz : (abs(wn.x) > 0.7 ? wp.zy : wp.xy);
 vec3 c = col.rgb;
 float st = fbm(uv*2.5);
 float hh = mod(wp.y + slope*wp.z + 0.01, 2.8);
 float rough = 0.95; float spec = 0.2; float bump = 0.3;
 if(kind == 0){
  c *= 0.8+0.35*st;
  if(flr){ c *= 0.95; bump = 0.1; }
  c *= 1.0-0.35*smoothstep(0.55,0.85,fbm(vec2(uv.x*3.0, uv.y*0.4)));
  c = mix(c, c*vec3(0.7,0.6,0.4), smoothstep(0.45,0.75,fbm(uv*1.6+9.0))*smoothstep(1.5,2.8,hh));
  c *= 0.75+0.25*smoothstep(0.0,0.6,hh);
  c = mix(c, vec3(0.5,0.46,0.4)*(0.8+0.4*fbm(uv*12.0)), smoothstep(0.67,0.71,fbm(uv*1.9+21.0)));
  if(!flr) bump = 0.7;
 } else if(kind == 4){
  c *= 0.65+0.6*fbm(uv*3.0);
  c *= 0.55+0.6*fbm(uv*0.7+4.0);
  if(flr){ float w = smoothstep(0.55,0.68,fbm(uv*0.8+5.0)); c *= 1.0-0.4*w; rough = 0.9-0.6*w; spec = 0.5; c *= 1.0-0.5*step(0.93,fbm(uv*9.0)); }
  else {
   c *= 1.0-0.5*smoothstep(0.5,0.8,fbm(vec2(uv.x*5.0, uv.y*0.3)));
   c = mix(c, vec3(0.3,0.16,0.1), 0.25*smoothstep(0.6,0.85,fbm(vec2(uv.x*9.0, uv.y*0.2+2.0)))*smoothstep(0.6,2.0,hh));
   c = mix(c, vec3(0.28,0.25,0.22), 0.5*smoothstep(0.66,0.7,fbm(uv*1.7+11.0)));
   c *= 0.55+0.45*smoothstep(0.0,0.7,hh)*(1.0-0.4*smoothstep(2.3,2.8,hh));
  }
  bump = 0.5;
 } else if(kind == 5){
  vec2 t = uv/0.25; vec2 cell = floor(t); vec2 f = fract(t);
  float r = h(cell);
  c = r < 0.33 ? vec3(0.74,0.55,0.53) : (r < 0.66 ? vec3(0.55,0.68,0.58) : vec3(0.78,0.74,0.62));
  float d = abs(f.x-0.5)+abs(f.y-0.5);
  c = mix(c, c*0.7, step(d,0.3)*step(0.22,d));
  c = mix(c, vec3(dot(c, vec3(0.33))), 0.5)*0.75*(0.7+0.5*fbm(uv*3.0));
  c = mix(c, vec3(0.3,0.3,0.28), clamp(step(f.x,0.04)+step(f.y,0.04),0.0,1.0));
  c *= 1.0-0.5*step(0.96,r);
  rough = 0.3; spec = 0.6; bump = 0.1;
 } else if(kind == 2){
  float pl = floor(uv.y/0.12);
  c *= (0.7+0.5*fbm(vec2(uv.x*0.6 + h(vec2(pl))*5.0, uv.y*30.0))) * (0.85+0.3*h(vec2(pl,1.0)));
  rough = 0.4; spec = 0.5;
 } else { c *= 0.75+0.5*fbm(uv*6.0); }
 float e = 0.015; float s0 = fbm(uv*28.0);
 vec2 g = vec2(fbm((uv+vec2(e,0.0))*28.0)-s0, fbm((uv+vec2(0.0,e))*28.0)-s0)*bump*0.7;
 NORMAL_MAP = vec3(0.5-g.x, 0.5-g.y, 1.0);
 ALBEDO = c; ROUGHNESS = rough; SPECULAR = spec;
}
