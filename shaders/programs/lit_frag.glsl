#version 460

#define GAMMA 2.2

uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D normals;
uniform sampler2D specular;
uniform sampler2D shadowtex0;          // depth of the first hit from the sun/moon
uniform sampler2D shadowtex1;          // depth of the first hit from the sun/moon, ignoring transparent objects.
uniform sampler2D shadowcolor0;        // color of the first hit object from the sun/moon

uniform mat4 gbufferModelViewInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

uniform vec3 shadowLightPosition;      // shadow light (sun or moon) position in view space
uniform vec3 sunPosition;              // sun position in view space
uniform vec3 cameraPosition;           // camera position in world space

uniform float viewHeight;
uniform float viewWidth;
uniform float alphaTestRef;
uniform float sunAngle;
uniform int moonPhase;                 // 0 - 7
uniform int worldTime;                 // 0 - 24000

in vec2 texCoord;
in vec3 foliageColor;
in vec2 lightMapCoords;
in vec3 viewSpacePosition;
in vec3 geoNormal; // Geometry normal
in vec4 tangent;

/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 outColor0;

#include "/lib/common.glsl"
#include "/programs/functions.glsl"

vec3 lightingCalculations(vec3 albedo);

void main() {
    vec4 outputColorData = pow(texture(gtexture, texCoord), vec4(GAMMA));
    vec3 albedo = outputColorData.rgb * pow(foliageColor, vec3(GAMMA));
    float transparency = outputColorData.a;
    if(transparency < alphaTestRef)
        discard;

    vec3 outputColor = lightingCalculations(albedo);

    outColor0 = pow(vec4(outputColor, transparency), vec4(1.0 / GAMMA));
}

vec3 lightingCalculations(vec3 albedo) {
    vec3 worldGeoNormal = mat3(gbufferModelViewInverse) * geoNormal;
    vec3 worldTangent = mat3(gbufferModelViewInverse) * tangent.xyz;

    // https://shaderlabs.org/wiki/LabPBR_Material_Standard
    // LabPBR Normal
    vec4 normalData = texture(normals, texCoord) * 2.0 - 1.0;
    vec3 normalNormalSpace = vec3(normalData.xy, sqrt(1.0 - dot(normalData.xy, normalData.xy)));
    mat3 TBN = tbnNormalTangent(worldGeoNormal, worldTangent);
    vec3 normalWorldSpace = TBN * normalNormalSpace;

    // LabPBR Smoothness, Metallicity, Reflectance
    vec4 specularData = texture(specular, texCoord);
    float perceptualSmoothness = specularData.r;
    float roughness = pow(1.0 - perceptualSmoothness, 2.0);
    float metallic;
    vec3 reflectance;
    if(specularData.g * 255 > 229) {
        metallic = 1.0;
        reflectance = albedo;
    } else {
        metallic = 0.0;
        reflectance = vec3(specularData.g);
    }

    // Space conversion
    vec3 fragFeetPlayerSpace = (gbufferModelViewInverse * vec4(viewSpacePosition, 1.0)).xyz;
    vec3 fragWorldSpace = fragFeetPlayerSpace + cameraPosition;
    vec4 adjustedFragFeetPlayerSpace = vec4(fragFeetPlayerSpace + .03 * worldGeoNormal, 1.0);  // To solve shadow acne

    vec4 axisEarth = getAxisEarth(sunPathRotation);
    float moonOrbitAngle = getMoonOrbitAngle(worldTime, moonPhase);
    if(!isSunAboveZero(worldTime)) {
        adjustedFragFeetPlayerSpace = rotationMatrix(axisEarth.xyz, -moonOrbitAngle) * adjustedFragFeetPlayerSpace;
    }

    vec4 fragShadowViewSpace = shadowModelView * adjustedFragFeetPlayerSpace;
    vec4 fragHomogeneousSpace = shadowProjection * fragShadowViewSpace;
    vec3 fragShadowNdcSpace = fragHomogeneousSpace.xyz / fragHomogeneousSpace.w; // NDC: normalized device coordinates
    float distanceFromPlayerShadowNdcSpace = length(fragShadowNdcSpace.xy);
    vec3 distortedShadowNdcSpace = vec3(fragShadowNdcSpace.xy / (.1 + distanceFromPlayerShadowNdcSpace), fragShadowNdcSpace.z);
    vec3 fragShadowScreenSpace = distortedShadowNdcSpace * .5 + .5;

    // Directions
    vec3 shadowLightDirection = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    if(!isSunAboveZero(worldTime)) {
        shadowLightDirection = (rotationMatrix(axisEarth.xyz, moonOrbitAngle) * vec4(shadowLightDirection, 0.0)).xyz;
    }
    vec3 viewDirection = normalize(cameraPosition - fragWorldSpace);

    // 0: in shadow, 1: not in shadow
    float isUnderSunMoon = step(fragShadowScreenSpace.z, texture(shadowtex0, fragShadowScreenSpace.xy).r);
    float isUnderSunMoonOpaque = step(fragShadowScreenSpace.z, texture(shadowtex1, fragShadowScreenSpace.xy).r);
    vec3 firstHitColor = texture(shadowcolor0, fragShadowScreenSpace.xy).rgb;
    // return texture(shadowcolor0, gl_FragCoord.xy / vec2(viewWidth, viewHeight)).rgb;// DEBUG SHADOW MAP

    vec3 shadowMultiplier = vec3(1.0);
    if(isUnderSunMoon == 0.0) {
        if(isUnderSunMoonOpaque == 0.0) {
            shadowMultiplier = vec3(0.0);
        } else { // If fragment is in the shadow of a transparent object.
            shadowMultiplier = firstHitColor;
        }
    }

    // Lighting from sky and blocks
    vec3 blockLight = pow(texture(lightmap, vec2(lightMapCoords.x, 1. / 32.)).rgb, vec3(GAMMA));
    vec3 skyLight = pow(texture(lightmap, vec2(1. / 32., lightMapCoords.y)).rgb, vec3(GAMMA));

    float progressEclipse = tickPassEclipse(worldTime, moonPhase) / 4200.; // 4200 ticks is the appoximate half duration of an eclipse
    skyLight *= mix(.01, 1., min(1.0, abs(progressEclipse)));

    // Ambient lighting
    vec3 ambientLightDirection = worldGeoNormal;
    vec3 ambientLight = (blockLight + .2 * skyLight) * clamp(dot(ambientLightDirection, normalWorldSpace), 0., 1.);

    vec3 outputColor = albedo * ambientLight + shadowMultiplier * skyLight * brdf(shadowLightDirection, viewDirection, roughness, normalWorldSpace, albedo, metallic, reflectance);

    return outputColor;
}
