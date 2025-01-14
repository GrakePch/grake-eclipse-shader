#version 460 compatibility

/* https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt */

out vec2 texCoord;
out vec3 foliageColor;

void main() {
    texCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    foliageColor = gl_Color.rgb;

    gl_Position = ftransform();

    // depth pixel closer to the player gets higher resolution
    float distanceFromPlayer = length(gl_Position.xy);
    gl_Position.xy = gl_Position.xy / (.1 + distanceFromPlayer);
}