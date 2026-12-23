Shader "LOD Debug"
{
    Properties
    {
        _MainTex("Main Texture (RGBA)", 2D) = "white" {}
        _LODState("LOD State", Float) = 0.0
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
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


            CBUFFER_START(UnityPerMaterial)
                float _LODState;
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


                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings Vert(Attributes input)
            {
                Varyings output = (Varyings)0;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
                VertexPositionInputs position = GetVertexPositionInputs(input.positionOS);
                output.positionCS = position.positionCS;

                output.uv = input.uv;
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
                half4 color = half4(0.5h, 1.0h, 0.5h, 1.0h); // LOD0
                if (_LODState == 1.0) color = half4(0.5h, 0.5h, 1.0h, 1.0h);
                else if (_LODState == 2.0) color = half4(1.0h, 0.5h, 0.5h, 1.0h);
                else if (_LODState == 3.0) color = 1.0h; // Loading
                color.rgb *= ReadLightmap(input.lightmapUV);

                return color;
            }
            ENDHLSL
        }

    }
}
