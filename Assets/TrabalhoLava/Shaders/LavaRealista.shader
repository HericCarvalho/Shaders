Shader "Trabalho/LavaRealista"
{
    Properties
    {
        [Header(Texturas)]
        _MainTex ("Textura de Crosta e Magma (Ruido)", 2D) = "white" {}
        _DistortionTex ("Textura de Distorcao (Fluxo)", 2D) = "gray" {}

        [Header(Cores da Lava)]
        _CrustColor ("Cor da Crosta (Rocha Fria)", Color) = (0.07, 0.05, 0.05, 1)
        _LavaMidColor ("Cor da Lava (Laranja/Vermelho)", Color) = (0.95, 0.22, 0.02, 1)
        _LavaHotColor ("Cor do Nucleo (Amarelo)", Color) = (1.0, 0.85, 0.25, 1)

        [Header(Fluxo e Distorcao UV)]
        _FlowSpeed ("Velocidade Camadas (XY=1, ZW=2)", Vector) = (0.035, 0.02, -0.025, 0.03)
        _DistortionStrength ("Intensidade da Distorcao UV", Range(0, 0.25)) = 0.07

        [Header(Mascara e Emissao)]
        _CrustThreshold ("Limite da Crosta", Range(0.05, 0.9)) = 0.46
        _EdgeSoftness ("Suavidade das Fissuras", Range(0.02, 0.4)) = 0.14
        _EmissionIntensity ("Intensidade Emissiva (HDR)", Range(0.5, 8.0)) = 3.2
        _PulseSpeed ("Velocidade da Pulsacao", Range(0, 6)) = 1.6
        _PulseAmount ("Amplitude da Pulsacao", Range(0, 0.5)) = 0.15

        [Header(Deslocamento de Vertices)]
        _WaveAmplitude ("Amplitude das Ondas (Bolhas)", Range(0, 0.3)) = 0.045
        _WaveFrequency ("Frequencia das Ondas", Range(0.5, 10.0)) = 2.6
        _WaveSpeed ("Velocidade das Ondas", Range(0, 5.0)) = 1.3

        [Header(Fresnel de Borda)]
        _FresnelColor ("Cor da Borda Fresnel", Color) = (1.0, 0.35, 0.05, 1)
        _FresnelPower ("Potencia do Fresnel", Range(1.0, 8.0)) = 3.2
        _FresnelIntensity ("Intensidade do Fresnel", Range(0, 3.0)) = 0.85
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque"
            "Queue" = "Geometry"
        }
        LOD 200

        Pass
        {
            Tags { "LightMode" = "ForwardBase" }

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            #include "Lighting.cginc"

            sampler2D _MainTex;
            float4 _MainTex_ST;
            sampler2D _DistortionTex;
            float4 _DistortionTex_ST;

            fixed4 _CrustColor;
            fixed4 _LavaMidColor;
            fixed4 _LavaHotColor;

            float4 _FlowSpeed;
            float _DistortionStrength;

            float _CrustThreshold;
            float _EdgeSoftness;
            float _EmissionIntensity;
            float _PulseSpeed;
            float _PulseAmount;

            float _WaveAmplitude;
            float _WaveFrequency;
            float _WaveSpeed;

            fixed4 _FresnelColor;
            float _FresnelPower;
            float _FresnelIntensity;

            struct appdata
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv     : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos       : SV_POSITION;
                float2 uvMain    : TEXCOORD0;
                float2 uvDist    : TEXCOORD1;
                float3 worldPos  : TEXCOORD2;
                float3 worldNorm : TEXCOORD3;
            };

            v2f vert(appdata v)
            {
                v2f o;

                // Deslocamento suave ao longo da normal para simular bolhas e movimento viscoso
                float t = _Time.y * _WaveSpeed;
                float wave1 = sin(v.vertex.x * _WaveFrequency + t) * cos(v.vertex.z * _WaveFrequency * 0.85 + t * 0.7);
                float wave2 = sin((v.vertex.x + v.vertex.z) * _WaveFrequency * 1.4 - t * 1.2) * 0.5;
                float displacement = (wave1 + wave2) * _WaveAmplitude;

                float4 displacedVertex = v.vertex;
                displacedVertex.xyz += v.normal * displacement;

                o.pos = UnityObjectToClipPos(displacedVertex);
                o.worldPos = mul(unity_ObjectToWorld, displacedVertex).xyz;
                o.worldNorm = UnityObjectToWorldNormal(v.normal);

                o.uvMain = TRANSFORM_TEX(v.uv, _MainTex);
                o.uvDist = TRANSFORM_TEX(v.uv, _DistortionTex);
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                // 1. Vetores normalizados no espaco de mundo (para iluminacao e Fresnel)
                float3 N = normalize(i.worldNorm);
                float3 V = normalize(_WorldSpaceCameraPos.xyz - i.worldPos);
                float3 L = normalize(_WorldSpaceLightPos0.xyz);

                // 2. Distorcao de UV usando a segunda textura animada com o tempo
                float2 distUV = i.uvDist + float2(_Time.y * 0.03, _Time.y * -0.02);
                float2 flowSample = tex2D(_DistortionTex, distUV).rg * 2.0 - 1.0;
                float2 uvOffset = flowSample * _DistortionStrength;

                // 3. Duas camadas da textura principal deslizando em direcoes diferentes
                float2 uvLayer1 = i.uvMain + _Time.y * _FlowSpeed.xy + uvOffset;
                float2 uvLayer2 = i.uvMain * 1.35 + _Time.y * _FlowSpeed.zw - uvOffset * 0.6;

                float sample1 = tex2D(_MainTex, uvLayer1).r;
                float sample2 = tex2D(_MainTex, uvLayer2).r;
                float heat = lerp(sample1, sample2, 0.42);

                // 4. Mascaras para separar rocha fria, lava laranja e nucleo amarelo
                float lavaMask = smoothstep(_CrustThreshold - _EdgeSoftness, _CrustThreshold + _EdgeSoftness, heat);
                float coreMask = smoothstep(_CrustThreshold + _EdgeSoftness * 0.4, min(0.98, _CrustThreshold + _EdgeSoftness * 2.4), heat);

                // 5. Iluminacao difusa + ambiente apenas na crosta fria (da volume 3D a rocha)
                float ndotl = saturate(dot(N, L));
                float3 ambient = ShadeSH9(half4(N, 1.0));
                float3 crustLit = _CrustColor.rgb * (_LightColor0.rgb * ndotl + ambient);

                // 6. Cor emissiva pulsante da lava derretida
                float pulse = 1.0 + sin(_Time.y * _PulseSpeed + heat * 4.0) * _PulseAmount;
                float3 lavaGradient = lerp(_LavaMidColor.rgb, _LavaHotColor.rgb, coreMask);
                float3 lavaEmissive = lavaGradient * _EmissionIntensity * pulse;

                // Mistura final entre crosta iluminada e fissuras incandescentes
                float3 baseColor = lerp(crustLit, lavaEmissive, lavaMask);

                // 7. Efeito Fresnel para realcar o brilho de calor nas bordas rasantes
                float fresnel = pow(1.0 - saturate(dot(N, V)), _FresnelPower);
                float3 fresnelGlow = _FresnelColor.rgb * fresnel * _FresnelIntensity * (0.35 + 0.65 * lavaMask);

                return fixed4(baseColor + fresnelGlow, 1.0);
            }
            ENDCG
        }
    }

    FallBack "Diffuse"
}
