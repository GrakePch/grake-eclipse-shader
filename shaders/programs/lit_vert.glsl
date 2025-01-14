#version 460

/* https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt */

in vec3 vaPosition; // vertex position (x, y, z) 
in vec2 vaUV0;      // texture (u, v) 
in vec4 vaColor;    // tint color (r, g, b, a)
in ivec2 vaUV2;     // lightmap (u, v)   
in vec3 vaNormal;   // normal (x, y, z)
in vec4 at_tangent; // xyz = tangent vector, w = handedness

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;
uniform mat4 gbufferModelViewInverse;
uniform mat3 normalMatrix;

uniform vec3 chunkOffset;
uniform vec3 cameraPosition;

out vec2 texCoord;
out vec3 foliageColor;
out vec2 lightMapCoords;
out vec3 viewSpacePosition;
out vec3 geoNormal; // Geometry normal
out vec4 tangent;

void main() {
    tangent = vec4(normalize(normalMatrix * at_tangent.xyz), at_tangent.w);

    geoNormal = normalMatrix * vaNormal;
    texCoord = vaUV0;
    foliageColor = vaColor.rgb;
    lightMapCoords = vec2(vaUV2) / 256.0 + 1.0 / 32.0;

    vec4 modelPos = vec4(vaPosition + chunkOffset, 1.0);
    viewSpacePosition = (modelViewMatrix * modelPos).xyz;
    gl_Position = projectionMatrix * vec4(viewSpacePosition, 1.0);
}