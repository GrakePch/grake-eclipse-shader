
// https://shaderlabs.org/wiki/Shader_Tricks
// Creates a TBN matrix from a normal and a tangent
mat3 tbnNormalTangent(vec3 normal, vec3 tangent) {
    vec3 bitangent = cross(tangent, normal);
    return mat3(tangent, bitangent, normal);
}

// Bidirectional Reflectance Distribution Function
vec3 brdf(vec3 lightDir, vec3 viewDir, float roughness, vec3 normal, vec3 albedo, float metallic, vec3 reflectance) {

    float alpha = pow(roughness, 2);

    vec3 H = normalize(lightDir + viewDir);

    //dot products
    float NdotV = clamp(dot(normal, viewDir), 0.001, 1.0);
    float NdotL = clamp(dot(normal, lightDir), 0.001, 1.0);
    float NdotH = clamp(dot(normal, H), 0.001, 1.0);
    float VdotH = clamp(dot(viewDir, H), 0.001, 1.0);

    // Fresnel
    vec3 F0 = reflectance;
    vec3 fresnelReflectance = F0 + (1.0 - F0) * pow(1.0 - VdotH, 5.0); //Schlick's Approximation

    //phong diffuse
    vec3 rhoD = albedo;
    rhoD *= (vec3(1.0) - fresnelReflectance); //energy conservation - light that doesn't reflect adds to diffuse

    //rhoD *= (1-metallic); //diffuse is 0 for metals

    // Geometric attenuation
    float k = alpha / 2;
    float geometry = (NdotL / (NdotL * (1 - k) + k)) * (NdotV / ((NdotV * (1 - k) + k)));

    // Distribution of Microfacets
    float lowerTerm = pow(NdotH, 2) * (pow(alpha, 2) - 1.0) + 1.0;
    float normalDistributionFunctionGGX = pow(alpha, 2) / (3.14159 * pow(lowerTerm, 2));

    vec3 phongDiffuse = rhoD; //
    vec3 cookTorrance = (fresnelReflectance * normalDistributionFunctionGGX * geometry) / (4 * NdotL * NdotV);

    vec3 BRDF = (phongDiffuse + cookTorrance) * NdotL;

    vec3 diffFunction = BRDF;

    return BRDF;
}

mat4 mat4RotZ(float radians) {
    return mat4(
        cos(radians), -sin(radians), 0.0, 0.0,
        sin(radians), cos(radians), 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0,
        0.0, 0.0, 0.0, 1.0
    );
}

vec3 rotateZ(vec3 v, float radians) {
    mat3 rotationMatrix = mat3(
        cos(radians), -sin(radians), 0.0,
        sin(radians), cos(radians), 0.0,
        0.0, 0.0, 1.0
    );
    return rotationMatrix * v;
}

// https://www.neilmendoza.com/glsl-rotation-about-an-arbitrary-axis/
mat4 rotationMatrix(vec3 axis, float radians) {
    axis = normalize(axis);
    float s = sin(radians);
    float c = cos(radians);
    float oc = 1.0 - c;
    
    return mat4(oc * axis.x * axis.x + c,           oc * axis.x * axis.y - axis.z * s,  oc * axis.z * axis.x + axis.y * s,  0.0,
                oc * axis.x * axis.y + axis.z * s,  oc * axis.y * axis.y + c,           oc * axis.y * axis.z - axis.x * s,  0.0,
                oc * axis.z * axis.x - axis.y * s,  oc * axis.y * axis.z + axis.x * s,  oc * axis.z * axis.z + c,           0.0,
                0.0,                                0.0,                                0.0,                                1.0);
}

float angleBetween(vec3 nv1, vec3 nv2) {
    return acos(dot(nv1, nv2));
}


bool isSunAboveZero(int worldTime) {
    return worldTime < 12786 || worldTime >= 23215;
}

vec4 getAxisEarth(float sunPathRotationDeg) { 
    return rotationMatrix(vec3(1., 0., 0.), radians(sunPathRotationDeg)) * vec4(0., 0., 1., 0.);
}

// Get Orbit Angle of the Moon from the default angle.
float getMoonOrbitAngle(int worldTime, int moonPhase) {
    float dayProgress = worldTime / 24000.;
    float moonOrbitProgress = (dayProgress + moonPhase) / 8.;
    float moonOrbitAngle = radians(360. * (moonOrbitProgress - 1./16. + 1./64.)); // Add a small bias for aesthetic reasons: eclipse ends before sunset.
    return moonOrbitAngle;
}

int tickMonth(int worldTime, int moonPhase) {
    return worldTime + moonPhase * 24000;
}

int tickPassEclipse(int worldTime, int moonPhase) {
    int now = tickMonth(worldTime, moonPhase);
    int eclipse = 24000 * 4 + 24000 / 2 - 24000 / 8;
    return now - eclipse;
}

vec3 projectToPlane(vec3 v, vec3 n) {
    vec3 vPerp = dot(v, n) * n; // Componnent of v that is perpendicular to the plane defined by n.
    return v - vPerp;
}
