#version 460 compatibility

/* https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt */

uniform mat4 gbufferModelViewInverse;
uniform mat4 shadowProjection;
uniform mat4 shadowProjectionInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;

uniform int moonPhase;                  // 0 - 7
uniform int worldTime;                  // 0 - 24000

out vec2 texCoord;
out vec3 foliageColor;

#include "/lib/common.glsl"
#include "/programs/functions.glsl"

void main() {
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    foliageColor = gl_Color.rgb;

    vec4 feetPlayerPos = shadowModelViewInverse * shadowProjectionInverse * ftransform();
    vec4 axisEarth = getAxisEarth(sunPathRotation);
    if(!isSunAboveZero(worldTime)) {
        float moonOrbitAngle = getMoonOrbitAngle(worldTime, moonPhase);
        feetPlayerPos = rotationMatrix(axisEarth.xyz, -moonOrbitAngle) * feetPlayerPos; // Rotate moon's shadow around earth-axis by 180 degrees
    }
    vec4 shadowClipPos = shadowProjection * shadowModelView * feetPlayerPos;

    gl_Position = shadowClipPos;

    // depth pixel closer to the player gets higher resolution
    float distanceFromPlayer = length(gl_Position.xy);
    gl_Position.xy = gl_Position.xy / (.1 + distanceFromPlayer);
}