#define GAMMA 2.2

uniform sampler2D gtexture;
uniform float alphaTestRef;

in vec2 texCoord;
in vec3 foliageColor;

/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 outColor0;

void main() {
    vec4 outputColorData = pow(texture(gtexture, texCoord), vec4(GAMMA));
    vec3 albedo = outputColorData.rgb * pow(foliageColor, vec3(GAMMA));
    float transparency = outputColorData.a;
    if(transparency < alphaTestRef)
        discard;

    outColor0 = pow(vec4(albedo, transparency), vec4(1.0 / GAMMA));
}
