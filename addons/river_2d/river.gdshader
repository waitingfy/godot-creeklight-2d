shader_type canvas_item;
render_mode unshaded;
uniform sampler2D background : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D detail : filter_linear, repeat_enable;
uniform sampler2D lighting : filter_linear, repeat_enable;
uniform sampler2D wave_field : filter_linear, repeat_disable;
uniform vec2 wave_texel;
uniform bool rippling;
uniform vec4 shallow : source_color;
uniform vec4 deep : source_color;
uniform float depth;
uniform float width;
uniform float margin;
uniform float distance_downstream;
uniform float path_length;
uniform float animation;
uniform float foam;
uniform float sparkle;
uniform float refraction;
uniform float opacity;
uniform float scale_waves;
uniform bool debug_flow;

varying vec2 pos;
varying vec3 basis;

void vertex() {
    pos = VERTEX;
    basis = COLOR.rgb * 2.0;
}

float height(vec2 uv) {
    vec2 x = texture(wave_field,uv).rg*255.0;
    return (dot(x,vec2(256.0,1.0))-32768.0)/16384.0;
}

// Stationary sand lip and staggered rows of little river stones.
vec3 gravel(vec3 sand,vec2 p,float size,float seed) {
    float id = floor(p.x/size);
    vec3 rnd = fract(sin(vec3(id+seed)*vec3(34.452,83.62,51.7))*1763.42);
    vec2 xy = vec2(fract(p.x/size)-0.50, p.y/size + (rnd.x-0.5)*0.20);
    xy.y += xy.x*(rnd.z-0.5)*0.56;
    xy.y *= 1.35;
    float r = mix(0.10,0.445,rnd.y);
    float d = (length(xy)-r)*size;
    vec3 rock = mix(vec3(0.67,0.59,0.55),vec3(0.89,0.81,0.72),rnd.z);
    rock *= mix(vec3(0.73,0.74,0.86),vec3(1.0),smoothstep(-0.04,0.02,xy.x*0.45-xy.y+r*0.5));
    rock = mix(rock,vec3(0.41,0.32,0.31),smoothstep(-1.7,-0.42,d));
    return mix(sand,rock,(1.0-smoothstep(-0.6,0.65,d))*smoothstep(0.14,0.38,rnd.y));
}

void fragment(){
    vec2 tangent = normalize(basis.xy-1.0);
    vec2 normal = vec2(-tangent.y,tangent.x);
    float half_width = width*0.5*basis.z;
    vec2 st = vec2(UV.x, UV.y*(half_width+margin));
    float side = abs(st.y)/max(0.01,half_width);
    float bank_side = step(0.0,UV.y);
    vec2 variation = texture(lighting,vec2(UV.x/454.0,0.09+bank_side*0.42)).gb - 0.5;
    float bank_wave = (variation.x*0.29+variation.y*0.31)*min(margin,20.0);
    float t = animation;
    // Advect at two fixed speeds, blending by distance from the bank.
    vec2 coord = st / scale_waves;
    float travel = distance_downstream / scale_waves;
    vec4 a = texture(detail,(coord-vec2(travel,0.0))*vec2(0.84,1.4)/410.0);
    vec4 b = texture(detail,(coord-vec2(travel*0.56,0.0))*vec2(0.84,1.4)/410.0);
    vec4 c = texture(detail,(coord.yx+vec2(t*2.2,-travel*0.84))*vec2(1.2,0.81)/188.0);
    float blend = smoothstep(0.15,0.96,side);
    vec4 wave = mix(a,b,blend);
    vec2 slope = (wave.rg-0.5)+(c.gr-0.5)*0.57;
    float impact = 0.0;
    if (rippling) {
        vec2 q = vec2(UV.x/path_length,st.y/max(half_width,0.01)*0.5+0.5);
        vec2 dx = vec2(wave_texel.x,0.0);
        vec2 dy = vec2(0.0,wave_texel.y);
        slope += 2.15*vec2(height(q-dx)-height(q+dx),height(q-dy)-height(q+dy));
        impact = smoothstep(0.012,0.155,height(q));
    }
    vec2 tilt = mat2(tangent,normal) * slope;
    float inset = (1.0-side)*half_width + bank_wave;
    float edge = inset+(wave.b-0.55)*min(5.8,half_width*0.15);
    float level = smoothstep(0.0,0.76,1.0-side)*depth;
    vec2 offset = tilt*refraction*(5.0+level*10.0)*smoothstep(0.0,7.0,inset);
    // Convert local offsets to screen UVs, including camera rotation/zoom.
    mat2 jacobian = mat2(dFdx(pos),dFdy(pos));
    vec3 bed = texture(background,SCREEN_UV+inverse(jacobian)*offset*SCREEN_PIXEL_SIZE).rgb;
    float boundary = inset + margin*(0.72+variation.y*0.34) - bank_wave*0.5;
    vec3 sand = mix(vec3(0.81,0.62,0.43),vec3(0.95,0.80,0.58),0.50+variation.y);
    if (margin>0.0 && inset < 18.0) {
        vec2 bank_uv = vec2(UV.x+bank_side*298.0,inset-bank_wave);
        sand = gravel(sand,bank_uv+vec2(12.0,margin*0.40),12.0,11.0);
        sand = gravel(sand,bank_uv+vec2(73.0,margin*0.08),24.0,73.0);
        sand = mix(sand,vec3(0.32,0.28,0.17),0.84*(1.0-smoothstep(0.0,2.5,boundary)));
        bed = mix(sand,bed,smoothstep(0.0,16.0,inset));
    }
    vec3 dye = mix(shallow.rgb,deep.rgb,clamp(level,0.0,1.0));
    vec3 color = mix(bed,dye,opacity*(0.77+level*0.21));
    vec3 cloud = texture(lighting,(pos+tilt*41.0 + vec2(8.0,-5.0)*t)/685.0).rgb;
    color = mix(color,vec3(0.88,0.95,1.0),0.45*smoothstep(0.44,0.78,cloud.g));
    color += vec3(0.78,0.96,1.0)*(0.16*tilt.y + 0.15*(wave.b-0.5));
    vec2 q = (pos+tilt*9.0+vec2(t*4.2,-t*1.3))/scale_waves;
    float net = texture(lighting,q/455.0).r;
    net += texture(lighting,q.yx/323.0).r*0.38;
    color += vec3(0.43,0.63,0.76)*net*(0.89-0.58*level)*smoothstep(0.12,0.78,wave.b);
    float sun = texture(detail,(coord+tilt*7.0-vec2(travel*0.64,t*2.2))/236.0).a;
    float peak = 0.27*wave.b+0.25*c.b+0.3*sun+0.18*wave.a;
    color += sparkle*(smoothstep(0.635,0.78,peak)*0.26+smoothstep(0.704,0.79,peak)*0.81);
    color += impact*vec3(0.48,0.59,0.61);
    float crest = 1.0-smoothstep(0.22,3.9,abs(edge-1.75));
    float bank = exp(-inset*0.087)*(0.6+wave.a*0.36);
    color = mix(color,vec3(0.92,1.0,1.0),clamp((0.70*crest+0.45*bank)*foam,0.0,1.0));
    if (debug_flow) {
        vec2 f = abs(fract((st-vec2(distance_downstream,0.0))/vec2(58.0,26.0)+0.5)-0.5);
        color = vec3(0.07,0.18,0.26)+vec3(0.16,0.67,0.83)*(1.0-smoothstep(0.01,0.06,f.y));
        color = mix(color,vec3(1.0,0.86,0.41),1.0-smoothstep(0.009,0.038,f.x));
    }
    if (margin > 0.0) {
        color = mix(sand,color,smoothstep(-1.2,1.35,edge));
    }
    COLOR = vec4(color,smoothstep(-0.85,1.15,boundary)*smoothstep(0.0,1.15,half_width+margin-abs(st.y)));
}
