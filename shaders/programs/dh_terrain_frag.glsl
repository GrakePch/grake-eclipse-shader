#version 460 compatibility

#define GAMMA 2.2

uniform sampler2D lightmap;
uniform sampler2D depthtex0;  // Depth map
uniform mat4 gbufferModelViewInverse;
uniform float viewHeight;
uniform float viewWidth;
uniform float alphaTestRef;
uniform vec3 fogColor;
uniform vec3 shadowLightPosition;      // shadow light (sun or moon) position in view space
uniform int moonPhase;                 // 0 - 7
uniform int worldTime;                 // 0 - 24000

in vec4 blockColor;
in vec2 lightMapCoords;
in vec3 viewSpacePosition;
in vec3 geoNormal;

/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 outColor0;

#include "/lib/common.glsl"
#include "/programs/functions.glsl"

void main() {
    vec4 outputColorData = pow(blockColor, vec4(GAMMA));
    vec3 outputColor = outputColorData.rgb;
    float transparency = outputColorData.a;
    if(transparency < alphaTestRef)
        discard;

    // Light brightness
    vec3 shadowLightDirection = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    if(!isSunAboveZero(worldTime)) {
        vec4 axisEarth = getAxisEarth(sunPathRotation);
        float moonOrbitAngle = getMoonOrbitAngle(worldTime, moonPhase);
        shadowLightDirection = (rotationMatrix(axisEarth.xyz, moonOrbitAngle) * vec4(shadowLightDirection, 0.0)).xyz;
    }
    vec3 worldGeoNormal = mat3(gbufferModelViewInverse) * geoNormal;
    float lightBrightness = clamp(dot(shadowLightDirection, worldGeoNormal), 0.2, 1.0);
    vec3 lightColor = pow(texture(lightmap, lightMapCoords).rgb, vec3(GAMMA));

    float progressEclipse = tickPassEclipse(worldTime, moonPhase) / 4200.; // 4200 ticks is the appoximate half duration of an eclipse
    lightBrightness *= mix(.03, 1., min(1.0, abs(progressEclipse)));

    outputColor *= lightBrightness * lightColor;

    // Depth test with non-DH fragments
    vec2 texCoord = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
    float depth = texture(depthtex0, texCoord).r;
    if(depth != 1.0)
        discard;

    // Fog
    float distanceFromCamera = distance(vec3(0), viewSpacePosition);
    float maxFogDistance = 2000;
    float minFogDistance = 1000;
    float fogBlendValue = clamp((distanceFromCamera - minFogDistance) / (maxFogDistance - minFogDistance), 0, 1);
    
	vec3 fogColorNight = vec3(0.04, 0.04, 0.08);
	vec3 fogColorWithEclipse = mix(fogColorNight, fogColor, min(1.0, abs(progressEclipse)));
    outputColor = mix(outputColor, pow(fogColorWithEclipse, vec3(GAMMA)), fogBlendValue);

    outColor0 = pow(vec4(outputColor, transparency), vec4(1.0 / GAMMA));
}