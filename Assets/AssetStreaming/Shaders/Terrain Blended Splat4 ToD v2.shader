Shader "Terrain Blended (Splat 4 + ToD) v2"
{
    Properties
    {
        _Control0 ("Control (RGBA)", 2D) = "black" {}
        _Splat3 ("Ch (A)", 2D) = "white" {}
        _Splat2 ("Ch (B)", 2D) = "white" {}
        _Splat1 ("Ch (G)", 2D) = "white" {}
        _Splat0 ("Ch (R)", 2D) = "white" {}
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "SplatCount" = "4" "RenderType" = "Opaque" "Queue" = "Geometry-100" }
        LOD 100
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
            #pragma multi_compile _ BATCHED_LIGHTMAP
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Fog.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/EntityLighting.hlsl"
            #if defined(BATCHED_LIGHTMAP) && !defined(LIGHTMAP_ON)
            TEXTURE2D_ARRAY(BatchedLightmap);
            SAMPLER(samplerBatchedLightmap);
            // The BiRP combine path sampled this array with the engine lightmap decode vector.
            float4 unity_Lightmap_HDR;
            #endif

            half3 ReadLightmap(float3 uv)
            {
                const half4 urpDecode = half4(LIGHTMAP_HDR_MULTIPLIER, LIGHTMAP_HDR_EXPONENT, 0.0h, 0.0h);
            #if defined(LIGHTMAP_ON)
                half4 encoded = SAMPLE_TEXTURE2D(unity_Lightmap, samplerunity_Lightmap, uv.xy);
                return DecodeLightmap(encoded, urpDecode);
            #elif defined(BATCHED_LIGHTMAP)
                half4 encoded = SAMPLE_TEXTURE2D_ARRAY(BatchedLightmap, samplerBatchedLightmap, uv.xy, uv.z);
                // SRP can omit the built-in vector. Fall back to URP's matching target encoding in that case.
                half4 decode = unity_Lightmap_HDR.x > 0.0 ? half4(unity_Lightmap_HDR) : urpDecode;
                return DecodeLightmap(encoded, decode);
            #else
                return 1.0h;
            #endif
            }
            TEXTURE2D(_Control0); SAMPLER(sampler_Control0);
            TEXTURE2D(_Splat0); SAMPLER(sampler_Splat0);
            TEXTURE2D(_Splat1); SAMPLER(sampler_Splat1);
            TEXTURE2D(_Splat2); SAMPLER(sampler_Splat2);
            TEXTURE2D(_Splat3); SAMPLER(sampler_Splat3);
            half4 _TimeOfDayTerrainTint;
            CBUFFER_START(UnityPerMaterial)
                float4 _Control0_ST;
                float4 _Splat0_ST;
                float4 _Splat1_ST;
                float4 _Splat2_ST;
                float4 _Splat3_ST;
            CBUFFER_END

            struct Attributes
            {
                float3 positionOS : POSITION;
                float2 uv : TEXCOORD0;
                float3 lightmapUV : TEXCOORD1; // The combined mesh stores the array slice in z.
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 lightmapUV : TEXCOORD1;
                float3 positionWS : TEXCOORD2;
                float4 splat01 : TEXCOORD3;
                float4 splat23 : TEXCOORD4;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings Vert(Attributes input)
            {
                Varyings output = (Varyings)0;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                VertexPositionInputs position = GetVertexPositionInputs(input.positionOS);
                output.positionCS = position.positionCS;
                output.positionWS = position.positionWS;
                output.uv = TRANSFORM_TEX(input.uv, _Control0);
                output.splat01 = float4(TRANSFORM_TEX(input.uv, _Splat0), TRANSFORM_TEX(input.uv, _Splat1));
                output.splat23 = float4(TRANSFORM_TEX(input.uv, _Splat2), TRANSFORM_TEX(input.uv, _Splat3));
            #if defined(LIGHTMAP_ON)
                output.lightmapUV.xy = input.lightmapUV.xy * unity_LightmapST.xy + unity_LightmapST.zw;
            #elif defined(BATCHED_LIGHTMAP)
                output.lightmapUV = input.lightmapUV;
            #endif
                return output;
            }

            half4 Frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                half4 weights = SAMPLE_TEXTURE2D(_Control0, sampler_Control0, input.uv);
                half4 color = SAMPLE_TEXTURE2D(_Splat0, sampler_Splat0, input.splat01.xy) * weights.r
                    + SAMPLE_TEXTURE2D(_Splat1, sampler_Splat1, input.splat01.zw) * weights.g
                    + SAMPLE_TEXTURE2D(_Splat2, sampler_Splat2, input.splat23.xy) * weights.b
                    + SAMPLE_TEXTURE2D(_Splat3, sampler_Splat3, input.splat23.zw) * weights.a;
                color.rgb *= _TimeOfDayTerrainTint.rgb;
                color.a = 1.0h;
                color.rgb *= ReadLightmap(input.lightmapUV);
                color.rgb = MixFog(color.rgb, InitializeInputDataFog(float4(input.positionWS, 1.0), 0.0h));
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
            float4 _Control0_ST;
            float4 _Splat0_ST;
            float4 _Splat1_ST;
            float4 _Splat2_ST;
            float4 _Splat3_ST;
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
            float4 _Control0_ST;
            float4 _Splat0_ST;
            float4 _Splat1_ST;
            float4 _Splat2_ST;
            float4 _Splat3_ST;
        CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }
    }
}
