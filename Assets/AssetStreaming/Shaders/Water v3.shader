Shader "Water v3"
{
    Properties
    {
        _MainTex("Main Texture", 2D) = "white" {}
        _WaterColor("Water Color", Color) = (1,1,1,0)
        _WaterSpeed("Water Speed", Vector) = (0,0,0,0)
        _RSpecularGGloss("R(Specular), G(Gloss)", Color) = (0,0,0,0)
        _FoamColors("Foam Colors", 2D) = "white" {}
        _FoamTint("Foam Tint", Color) = (0,0,0,0)
        _Mask("Mask (UV2)", 2D) = "white" {}
        _FoamSpeed("Foam Speed", Vector) = (0,0,0,0)
        _Foam1("Foam 1", 2D) = "white" {}
        _TileFoam1("Tile Foam 1", Vector) = (1,1,0,0)
        _Foam2("Foam 2", 2D) = "white" {}
        _TileFoam2("Tile Foam 2", Vector) = (1,1,0,0)
        _EmissionColor("Emission", Color) = (0,0,0,0)
        _EmisisonIntensity("Emisison Intensity", Float) = 1
        [HideInInspector] _texcoord( "", 2D ) = "white" {}
        [HideInInspector] _texcoord2( "", 2D ) = "white" {}
        [HideInInspector] __dirty( "", Int ) = 1
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" "IsEmissive" = "true" }
        LOD 200
        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForwardOnly" }
            Cull Back
            ZWrite On
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_instancing
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile _ DIRLIGHTMAP_COMBINED
            #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            #pragma multi_compile _ SHADOWS_SHADOWMASK
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _ADDITIONAL_LIGHT_SHADOWS
            #pragma multi_compile_fragment _ _SHADOWS_SOFT
            #pragma multi_compile_fragment _ _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Fog.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex);
            TEXTURE2D(_FoamColors); SAMPLER(sampler_FoamColors);
            TEXTURE2D(_Mask); SAMPLER(sampler_Mask);
            TEXTURE2D(_Foam1); SAMPLER(sampler_Foam1);
            TEXTURE2D(_Foam2); SAMPLER(sampler_Foam2);
            CBUFFER_START(UnityPerMaterial)
                float4 _MainTex_ST;
                float4 _Mask_ST;
                float4 _WaterSpeed;
                float4 _FoamSpeed;
                float4 _TileFoam1;
                float4 _TileFoam2;
                half4 _WaterColor;
                half4 _FoamTint;
                half4 _EmissionColor;
                half4 _RSpecularGGloss;
                half _EmisisonIntensity;
            CBUFFER_END
            struct Attributes
            {
                float3 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
                float2 uv : TEXCOORD0;
                float2 uv2 : TEXCOORD1;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                half3 normalWS : TEXCOORD1;
                half4 tangentWS : TEXCOORD2;
                float4 uv : TEXCOORD3;
                DECLARE_LIGHTMAP_OR_SH(lightmapUV, vertexSH, 4);
                half3 vertexLight : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Varyings Vert(Attributes input)
            {
                Varyings output = (Varyings)0;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                VertexPositionInputs position = GetVertexPositionInputs(input.positionOS);
                VertexNormalInputs frame = GetVertexNormalInputs(input.normalOS, input.tangentOS);
                output.positionCS = position.positionCS;
                output.positionWS = position.positionWS;
                output.normalWS = frame.normalWS;
                output.tangentWS = half4(frame.tangentWS, input.tangentOS.w * GetOddNegativeScale());
                output.uv = float4(input.uv, TRANSFORM_TEX(input.uv2, _Mask));
                OUTPUT_LIGHTMAP_UV(input.uv2, unity_LightmapST, output.lightmapUV);
                OUTPUT_SH(output.normalWS, output.vertexSH);
                output.vertexLight = VertexLighting(output.positionWS, output.normalWS);
                return output;
            }
            half4 Frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                half3 normal = NormalizeNormalPerPixel(input.normalWS);
                half3 view = GetWorldSpaceNormalizeViewDir(input.positionWS);
                half3 albedo;
                half3 emission = 0.0h;
                half alpha = 1.0h;
                float2 foamUV = _TileFoam1.xy * (input.uv.xy + _Time.y * _FoamSpeed.xy);
                float2 waterUV = _TileFoam2.xy * (input.uv.xy + _Time.y * _WaterSpeed.xy);
                half foam = SAMPLE_TEXTURE2D(_Foam1, sampler_Foam1, foamUV).g
                    + SAMPLE_TEXTURE2D(_Foam2, sampler_Foam2, waterUV).r;
                half2 mask = SAMPLE_TEXTURE2D(_Mask, sampler_Mask, input.uv.zw).rg;
                albedo = _FoamTint.rgb * SAMPLE_TEXTURE2D(_FoamColors, sampler_FoamColors, mask * foam).rgb
                    + _WaterColor.rgb * SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, foamUV).rgb;
                emission = _EmissionColor.rgb * _EmisisonIntensity; // BiRP Lambert did not use specular/gloss.
                half3 bakedLighting = SAMPLE_GI(input.lightmapUV, input.vertexSH, normal);
                half4 shadowMask = SAMPLE_SHADOWMASK(input.lightmapUV);
                    Light mainLight = GetMainLight(TransformWorldToShadowCoord(input.positionWS), input.positionWS, shadowMask);
                    MixRealtimeAndBakedGI(mainLight, normal, bakedLighting);
                    half3 direct = LightingLambert(mainLight.color * mainLight.distanceAttenuation * mainLight.shadowAttenuation, mainLight.direction, normal);
                #if defined(_ADDITIONAL_LIGHTS)
                    uint additionalLightCount = GetAdditionalLightsCount();
                    for (uint lightIndex = 0u; lightIndex < additionalLightCount; lightIndex++)
                    {
                        Light light = GetAdditionalLight(lightIndex, input.positionWS, shadowMask);
                        direct += LightingLambert(light.color * light.distanceAttenuation * light.shadowAttenuation, light.direction, normal);
                    }
                #endif
                    half4 color = half4(albedo * (bakedLighting + direct + input.vertexLight) + emission, alpha);
                half fogFactor = InitializeInputDataFog(float4(input.positionWS, 1.0), 0.0h);
                color.rgb = MixFog(color.rgb, fogFactor);
                return color;
            }
            ENDHLSL
        }
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            Cull Back
            ZWrite On
            ColorMask R
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex DepthOnlyVertex
            #pragma fragment DepthOnlyFragment
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
            float4 _MainTex_ST;
            float4 _Mask_ST;
            float4 _WaterSpeed;
            float4 _FoamSpeed;
            float4 _TileFoam1;
            float4 _TileFoam2;
            half4 _WaterColor;
            half4 _FoamTint;
            half4 _EmissionColor;
            half4 _RSpecularGGloss;
            half _EmisisonIntensity;
        CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/Shaders/DepthOnlyPass.hlsl"
            ENDHLSL
        }
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }
            Cull Back
            ZWrite On
            ZTest LEqual
            ColorMask 0
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
            float4 _MainTex_ST;
            float4 _Mask_ST;
            float4 _WaterSpeed;
            float4 _FoamSpeed;
            float4 _TileFoam1;
            float4 _TileFoam2;
            half4 _WaterColor;
            half4 _FoamTint;
            half4 _EmissionColor;
            half4 _RSpecularGGloss;
            half _EmisisonIntensity;
        CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }
    }
}
