#version 460

/* https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt */

in vec3 vaPosition; // vertex position (x, y, z) 
in vec2 vaUV0;      // texture (u, v) 
in vec4 vaColor;    // tint color (r, g, b, a)

uniform mat4 modelViewMatrix;
uniform mat4 projectionMatrix;

uniform vec3 chunkOffset;

out vec2 texCoord;
out vec3 foliageColor;

void main() {
    texCoord = vaUV0;
    foliageColor = vaColor.rgb;

    vec4 modelPos = vec4(vaPosition + chunkOffset, 1.0);
    gl_Position = projectionMatrix * modelViewMatrix * modelPos;
}