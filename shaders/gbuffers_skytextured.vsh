#version 460

/* https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt */

in vec3 vaPosition; // vertex position (x, y, z) 
in vec2 vaUV0;      // texture (u, v) 
in vec4 vaColor;    // tint color (r, g, b, a)

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform float sunAngle;                 // Sun altitude angle = sunAngle * 2 * PI
uniform int moonPhase;                  // 0 - 7
uniform int worldTime;                  // 0 - 24000

out vec2 texCoord;
out vec3 foliageColor;
out vec4 feetPlayerPos;
out float isMoon;

#include "/lib/common.glsl"
#include "/programs/functions.glsl"

void main() {
    texCoord = vaUV0;
    foliageColor = vaColor.rgb;

    vec4 modelPos = vec4(vaPosition, 1.0);

    feetPlayerPos = gbufferModelViewInverse * modelViewMatrix * modelPos;

    vec4 axisEarth = getAxisEarth(sunPathRotation);
    vec4 vecToSun = rotationMatrix(axisEarth.xyz, -sunAngle * 2 * PI) * vec4(1, 0, 0, 0);
    float moonOrbitAngle = getMoonOrbitAngle(worldTime, moonPhase);
    isMoon = 0.;
    if(dot(feetPlayerPos.xyz, vecToSun.xyz) < 0.0) { // Get the sky hemisphere centered at the moon
        isMoon = 1.;
        feetPlayerPos = rotationMatrix(axisEarth.xyz, moonOrbitAngle)
                      * rotationMatrix(vecToSun.xyz, radians(90.))
                      * feetPlayerPos;
    }

    gl_Position = projectionMatrix * gbufferModelView * feetPlayerPos;
}