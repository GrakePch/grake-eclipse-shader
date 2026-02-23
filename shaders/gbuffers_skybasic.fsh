#version 460 compatibility

uniform int renderStage;
uniform float viewHeight;
uniform float viewWidth;
uniform mat4 gbufferModelView;
uniform mat4 gbufferProjectionInverse;
uniform vec3 fogColor;
uniform vec3 skyColor;
uniform int moonPhase;                  // 0 - 7
uniform int worldTime;                  // 0 - 24000

in vec4 glcolor;

#include "/programs/functions.glsl"

float fogify(float x, float w) {
	return w / (x * x + w);
}

vec3 calcSkyColor(vec3 pos) {
	vec3 skyColorNight = vec3(0.);
	vec3 fogColorNight = vec3(0.04, 0.04, 0.08);
	float progressEclipse = tickPassEclipse(worldTime, moonPhase) / 4200.; // 4200 ticks is the appoximate half duration of an eclipse
	vec3 skyColorWithEclipse = mix(skyColorNight, skyColor, min(1.0, abs(progressEclipse)));
	vec3 fogColorWithEclipse = mix(fogColorNight, fogColor, min(1.0, abs(progressEclipse)));
	float upDot = dot(pos, gbufferModelView[1].xyz); //not much, what's up with you?
	return mix(skyColorWithEclipse, fogColorWithEclipse, fogify(max(upDot, 0.0), 0.25));
}

vec3 screenToView(vec3 screenPos) {
	vec4 ndcPos = vec4(screenPos, 1.0) * 2.0 - 1.0;
	vec4 tmp = gbufferProjectionInverse * ndcPos;
	return tmp.xyz / tmp.w;
}

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

void main() {
	if (renderStage == MC_RENDER_STAGE_STARS) {
		color = glcolor;
	} else {
		vec3 pos = screenToView(vec3(gl_FragCoord.xy / vec2(viewWidth, viewHeight), 1.0));
		color = vec4(calcSkyColor(normalize(pos)), 1.0);
	}
}