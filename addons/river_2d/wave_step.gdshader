shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D state : filter_nearest, repeat_disable;
uniform vec2 texel;
uniform bool start;
uniform vec4 impulses[8];
uniform int count;
vec2 decode(vec4 x) {
    return (vec2(dot(x.rg,vec2(256.0,1.0)),dot(x.ba,vec2(256.0,1.0)))*255.0-32768.0)/16384.0;
}
vec2 pack16(float x) {
    float y = round(clamp(x,-2.0,1.999)*16384.0)+32768.0;
    return vec2(floor(y/256.0),mod(y,256.0))/255.0;
}
void fragment() {
    vec2 q = vec2(0.0);
    if (!start) {
        q = decode(texture(state,UV));
        vec2 dx = vec2(texel.x,0.0);
        vec2 dy = vec2(0.0,texel.y);
        float lap = decode(texture(state,UV+dx)).x + decode(texture(state,UV-dx)).x
              + decode(texture(state,UV+dy)).x + decode(texture(state,UV-dy)).x - 4.0*q.x;
        q.y = (q.y + 0.39*lap)*0.976;
    }
    for (int i=0; i<8; i++) {
        if (i>=count) break;
        vec4 hit = impulses[i];
        vec2 r = (UV-hit.xy)/texel/max(1.3,hit.w);
        float k = dot(r,r);
        q.y += hit.z*0.20*(1.0-k)*exp(-k);
    }
    q.x = (q.x+q.y)*0.997;
    COLOR = vec4(pack16(q.x),pack16(q.y));
}
