Shader "MistBound/Ground Grid"
{
    Properties
    {
        [MainTexture] _GrassMap      ("Grass Texture", 2D)    = "white" {}
        _GrassTint                   ("Grass Tint", Color)    = (1, 1, 1, 1)
        _GrassTiling                 ("Grass Tiling (meters per repeat)", Float) = 2

        _CellSize                    ("Cell Size (meters)", Float)      = 5
        _LineThickness               ("Line Thickness (meters)", Float) = 0.06
        _LineColor                   ("Line Color", Color)              = (1, 1, 1, 1)
        _GridStrength                ("Grid Strength", Range(0, 1))     = 1

        _Smoothness                  ("Smoothness", Range(0, 1)) = 0.05
        _Metallic                    ("Metallic", Range(0, 1))   = 0
    }

    SubShader
    {
        Tags
        {
            "RenderType"       = "Opaque"
            "RenderPipeline"   = "UniversalPipeline"
            "Queue"            = "Geometry"
        }
        LOD 300

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

        // Everything in here must match across all passes, otherwise the SRP Batcher drops us
        CBUFFER_START(UnityPerMaterial)
            float4 _GrassMap_ST;
            half4  _GrassTint;
            half4  _LineColor;
            float  _GrassTiling;
            float  _CellSize;
            float  _LineThickness;
            half   _GridStrength;
            half   _Smoothness;
            half   _Metallic;
        CBUFFER_END

        TEXTURE2D(_GrassMap);
        SAMPLER(sampler_GrassMap);
        ENDHLSL

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma vertex   Vert
            #pragma fragment Frag
            #pragma target 3.0

            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _ADDITIONAL_LIGHT_SHADOWS
            #pragma multi_compile_fragment _ _SHADOWS_SOFT
            #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
            #pragma multi_compile_fog
            #pragma multi_compile_instancing

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS   : TEXCOORD1;
                float  fogCoord   : TEXCOORD2;
                UNITY_VERTEX_INPUT_INSTANCE_ID
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings Vert(Attributes IN)
            {
                Varyings OUT = (Varyings)0;

                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_TRANSFER_INSTANCE_ID(IN, OUT);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(OUT);

                VertexPositionInputs pos = GetVertexPositionInputs(IN.positionOS.xyz);
                VertexNormalInputs   nrm = GetVertexNormalInputs(IN.normalOS);

                OUT.positionCS = pos.positionCS;
                OUT.positionWS = pos.positionWS;
                OUT.normalWS   = nrm.normalWS;
                OUT.fogCoord   = ComputeFogFactor(pos.positionCS.z);

                return OUT;
            }

            // Anti-aliased grid mask, built from world position.
            // Returns 1 on a line, 0 inside a cell, smooth in between.
            float GridMask(float2 worldXZ)
            {
                float cellSize = max(_CellSize, 0.0001);

                // How many cells away from the origin we are. Whole number = we sit on a line.
                float2 cell = worldXZ / cellSize;

                // Distance to the nearest cell border, in cell units. 0 = on the border, 0.5 = dead center.
                float2 dist = 0.5 - abs(frac(cell) - 0.5);

                // How much "cell" changes from one screen pixel to the next.
                // This is what keeps the lines one pixel wide no matter how far away they are.
                float2 pixel = fwidth(cell);

                // Half the line width, converted from meters to cell units.
                // Never let it get thinner than a pixel, or the line breaks up into dashes.
                float2 halfWidth = max((0.5 * _LineThickness / cellSize).xx, pixel);

                // Fade across one pixel on each side instead of a hard cut, so nothing shimmers.
                float2 mask = 1.0 - smoothstep(halfWidth - pixel, halfWidth + pixel, dist);

                // A pixel is on the grid if it is close to a border on either axis.
                return max(mask.x, mask.y);
            }

            half4 Frag(Varyings IN) : SV_TARGET
            {
                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(IN);

                float2 worldXZ = IN.positionWS.xz;

                // Tile the grass by world position, not by UV.
                // The ground plane is scaled, so its UVs stretch across the whole map and would smear the texture.
                float  tiling   = max(_GrassTiling, 0.0001);
                float2 grassUV  = worldXZ / tiling;
                half4  grass    = SAMPLE_TEXTURE2D(_GrassMap, sampler_GrassMap, grassUV) * _GrassTint;

                float  grid     = GridMask(worldXZ) * _GridStrength;
                half3  albedo   = lerp(grass.rgb, _LineColor.rgb, grid);

                InputData inputData        = (InputData)0;
                inputData.positionWS       = IN.positionWS;
                inputData.normalWS         = normalize(IN.normalWS);
                inputData.viewDirectionWS  = GetWorldSpaceNormalizeViewDir(IN.positionWS);
                inputData.shadowCoord      = TransformWorldToShadowCoord(IN.positionWS);
                inputData.fogCoord         = IN.fogCoord;
                inputData.bakedGI          = SampleSH(inputData.normalWS);
                inputData.shadowMask       = half4(1, 1, 1, 1);
                inputData.normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(IN.positionCS);

                SurfaceData surfaceData    = (SurfaceData)0;
                surfaceData.albedo         = albedo;
                surfaceData.metallic       = _Metallic;
                surfaceData.smoothness     = _Smoothness;
                surfaceData.normalTS       = half3(0, 0, 1);
                surfaceData.occlusion      = 1;
                surfaceData.alpha          = 1;

                half4 color = UniversalFragmentPBR(inputData, surfaceData);
                color.rgb   = MixFog(color.rgb, inputData.fogCoord);
                color.a     = 1;

                return color;
            }
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }

            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma vertex   ShadowVert
            #pragma fragment ShadowFrag
            #pragma target 3.0
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW
            #pragma multi_compile_instancing

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"

            float3 _LightDirection;
            float3 _LightPosition;

            struct ShadowAttributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct ShadowVaryings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            ShadowVaryings ShadowVert(ShadowAttributes IN)
            {
                ShadowVaryings OUT = (ShadowVaryings)0;

                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(OUT);

                float3 positionWS = TransformObjectToWorld(IN.positionOS.xyz);
                float3 normalWS   = TransformObjectToWorldNormal(IN.normalOS);

                #if _CASTING_PUNCTUAL_LIGHT_SHADOW
                    float3 lightDirectionWS = normalize(_LightPosition - positionWS);
                #else
                    float3 lightDirectionWS = _LightDirection;
                #endif

                float4 positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, lightDirectionWS));

                #if UNITY_REVERSED_Z
                    positionCS.z = min(positionCS.z, UNITY_NEAR_CLIP_VALUE);
                #else
                    positionCS.z = max(positionCS.z, UNITY_NEAR_CLIP_VALUE);
                #endif

                OUT.positionCS = positionCS;
                return OUT;
            }

            half4 ShadowFrag(ShadowVaryings IN) : SV_TARGET
            {
                return 0;
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }

            ZWrite On
            ColorMask R
            Cull Back

            HLSLPROGRAM
            #pragma vertex   DepthVert
            #pragma fragment DepthFrag
            #pragma target 3.0
            #pragma multi_compile_instancing

            struct DepthAttributes
            {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct DepthVaryings
            {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            DepthVaryings DepthVert(DepthAttributes IN)
            {
                DepthVaryings OUT = (DepthVaryings)0;

                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(OUT);

                OUT.positionCS = TransformObjectToHClip(IN.positionOS.xyz);
                return OUT;
            }

            half4 DepthFrag(DepthVaryings IN) : SV_TARGET
            {
                return 0;
            }
            ENDHLSL
        }

        Pass
        {
            Name "DepthNormals"
            Tags { "LightMode" = "DepthNormals" }

            ZWrite On
            Cull Back

            HLSLPROGRAM
            #pragma vertex   DepthNormalsVert
            #pragma fragment DepthNormalsFrag
            #pragma target 3.0
            #pragma multi_compile_instancing

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct DNAttributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct DNVaryings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            DNVaryings DepthNormalsVert(DNAttributes IN)
            {
                DNVaryings OUT = (DNVaryings)0;

                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(OUT);

                VertexPositionInputs pos = GetVertexPositionInputs(IN.positionOS.xyz);
                VertexNormalInputs   nrm = GetVertexNormalInputs(IN.normalOS);

                OUT.positionCS = pos.positionCS;
                OUT.normalWS   = nrm.normalWS;
                return OUT;
            }

            half4 DepthNormalsFrag(DNVaryings IN) : SV_TARGET
            {
                return half4(NormalizeNormalPerPixel(IN.normalWS), 0);
            }
            ENDHLSL
        }
    }

    FallBack "Universal Render Pipeline/Lit"
}
