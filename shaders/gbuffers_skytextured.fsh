#version 460

#define GAMMA 2.2

uniform sampler2D gtexture;
uniform float alphaTestRef;
uniform float sunAngle;                 // Sun altitude angle = sunAngle * 2 * PI
uniform int moonPhase;                  // 0 - 7
uniform int worldTime;                  // 0 - 24000

in vec2 texCoord;
in vec3 foliageColor;
in vec4 feetPlayerPos;
in float isMoon;

/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 outColor0;

#include "/lib/common.glsl"
#include "/programs/functions.glsl"

bool isInAngularSquare(vec3 feetPlayerPos, vec3 axisEarth, vec3 vecToMoon, float widthInDeg);

void main() {
    vec4 outputColorData = pow(texture(gtexture, texCoord), vec4(GAMMA));
    vec3 albedo = outputColorData.rgb * pow(foliageColor, vec3(GAMMA));

    float transparency = outputColorData.a;
    if(transparency < alphaTestRef)
        discard;

    vec4 axisEarth = getAxisEarth(sunPathRotation);
    float moonOrbitAngle = getMoonOrbitAngle(worldTime, moonPhase);
    vec4 vecToMoon = rotationMatrix(axisEarth.xyz, moonOrbitAngle - sunAngle * 2 * PI) * vec4(-1, 0, 0, 0);
    vec4 vecToSun = rotationMatrix(axisEarth.xyz, -sunAngle * 2 * PI) * vec4(1, 0, 0, 0);

    int tPlusEclipse = tickPassEclipse(worldTime, moonPhase);
    float progressEclipse = clamp(tPlusEclipse / 4200., -1., 1.);  // 4200 ticks is the appoximate half duration of an eclipse (partial)
    float progressFullEclipse = clamp(tPlusEclipse / 30., -1., 1.); // 30 ticks is the appoximate half duration of an full sclipse
    float progressEclipseAbs = abs(progressEclipse); 
    float progressFullEclipseAbs = abs(progressFullEclipse); 

    if(isMoon < .5) { // Sun
        albedo = vec3(0.);
        transparency = 1.;

        // Render Sun
        if(isInAngularSquare(feetPlayerPos.xyz, axisEarth.xyz, vecToSun.xyz, 4.))
            albedo = vec3(1., 1., 0.85);
        else if(isInAngularSquare(feetPlayerPos.xyz, axisEarth.xyz, vecToSun.xyz, 6.))
            albedo = vec3(1., 1., 0.67);
        else if(isInAngularSquare(feetPlayerPos.xyz, axisEarth.xyz, vecToSun.xyz, 8.))
            albedo = vec3(1., 0.84, 0.29);

        // Simulate the occlusion of the sun by the moon
        if(isInAngularSquare(feetPlayerPos.xyz, axisEarth.xyz, vecToMoon.xyz, 8.1)) {
            albedo = vec3(0.);
        }

        // Bloom at black pixels
        if(albedo == vec3(0.)) {
            albedo = vec3(1., 1., 0.5);
            float intensity = progressEclipseAbs;
            float bloomRadius = mix(12., 16., progressEclipseAbs);
            float bloomCenterOffset = (progressEclipse < 0 ? progressEclipse + 1 : progressEclipse - 1) * 4.;
            vec3 vecBloomCenter = (rotationMatrix(axisEarth.xyz, radians(bloomCenterOffset)) * vecToSun).xyz;
            float mixProgress = angleBetween(normalize(feetPlayerPos.xyz), vecBloomCenter) / radians(bloomRadius);
            transparency = intensity * mix(1., 0., pow(mixProgress, .15));
        }
        albedo = pow(albedo, vec3(GAMMA));

        // Corona
        if (!isInAngularSquare(feetPlayerPos.xyz, axisEarth.xyz, vecToSun.xyz, 8.)) {
            albedo = vec3(1., 1., 0.5);
            float intensity = .5*min(1.0, (1.-progressFullEclipseAbs) * 5.);
            float mixProgress = angleBetween(normalize(feetPlayerPos.xyz), vecToSun.xyz) / radians(16.);
            transparency += intensity * mix(1., 0., pow(mixProgress, .15));
        }
    } else { // Moon
        // In the day, lower the brightness of the moon.
        albedo *= mix(1., .05, clamp((abs(worldTime - 18000) - 4000)/2000., 0., 1.));
        // Hide moon when close to the sun
        int tickCurrent = tickMonth(worldTime, moonPhase);
        if(tickCurrent >= 96000 && tickCurrent < 120000) {
            transparency = .0;
        } else if(tickCurrent < 96000) {
            transparency = (clamp((96000 - tickCurrent) / 1000., 0., 1.));
        } else if(tickCurrent >= 120000) {
            transparency = (clamp((tickCurrent - 120000) / 1000., 0., 1.));
        }
    }

    outColor0 = vec4(pow(albedo, vec3(1.0 / GAMMA)), transparency);

}

bool isInAngularSquare(vec3 feetPlayerPos, vec3 axisEarth, vec3 vecToTarget, float widthInDeg) {
    float radiusInRad = radians(widthInDeg / 2.);
    vec3 normalEM = cross(axisEarth, vecToTarget);
    return angleBetween(normalize(projectToPlane(feetPlayerPos, axisEarth)), vecToTarget) < radiusInRad &&
        angleBetween(normalize(projectToPlane(feetPlayerPos, normalEM)), vecToTarget) < radiusInRad;
}
