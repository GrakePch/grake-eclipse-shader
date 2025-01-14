# References
- Samuel Gerkin
  - [Shader Basics](https://www.youtube.com/watch?v=RjyNVmsTBmA)  
  - [PBR & Shadowmapping](https://www.youtube.com/watch?v=HHMJevNEYPc)

# File dependencies
```
gbuffers_basic.vsh -> lit_vert.glsl
gbuffers_basic.fsh -> lit_frag.glsl

gbuffers_terrain.vsh -> lit_vert.glsl
gbuffers_terrain.fsh -> lit_frag.glsl

dh_terrain.vsh -> dh_terrain_vert.glsl
dh_terrain.fsh -> dh_terrain_frag.glsl

gbuffers_line.vsh
gbuffers_line.fsh

gbuffers_skybasic.vsh
gbuffers_skybasic.fsh

gbuffers_skytextured.vsh -> basic_vert.glsl
gbuffers_skytextured.fsh -> basic_frag.glsl

shadow.vsh -> shadow_vert.glsl
shadow.fsh -> shadow_frag.glsl -> basic_frag.glsl
```