# Trabalho Final Individual — Shader de Lava Realista

## Identificação
- **Nome:** Heric Carvalho e Guilherme Motoyama
- **Versão do Unity:** `6000.3.6f1`
- **Pipeline de Renderização:** `Built-in Render Pipeline (BiRP)`
- **Caminho da Cena Principal:** `Assets/TrabalhoLava/Scenes/CenaLava.unity`

---

## Arquivos do Trabalho
- **Shader:** `Assets/TrabalhoLava/Shaders/LavaRealista.shader` (`Trabalho/LavaRealista`)
- **Material da Lava:** `Assets/TrabalhoLava/Materials/Mat_LavaRealista.mat`
- **Material da Base:** `Assets/TrabalhoLava/Materials/Mat_RochaVulcanica.mat`
- **Texturas:**
  - `Assets/TrabalhoLava/Textures/Lava_CrustNoise.png` (máscara de crosta basáltica + fissuras de magma)
  - `Assets/TrabalhoLava/Textures/Lava_Distortion.png` (mapa de ruído para distorção de fluxo UV)
- **Cena:** `Assets/TrabalhoLava/Scenes/CenaLava.unity`

---

## Instruções para Abrir e Testar
1. Abra o projeto no Unity `6000.3.6f1`.
2. Na janela **Project**, abra a cena `Assets/TrabalhoLava/Scenes/CenaLava.unity`.
3. A animação do shader funciona em tempo real usando `_Time.y` tanto no modo **Play** quanto com **Always Refresh** ativo na janela Scene.
4. Para testar variações visuais sem editar o código, selecione `Assets/TrabalhoLava/Materials/Mat_LavaRealista.mat` e ajuste os parâmetros no **Inspector**:
   - **Textura de Crosta e Magma / Distorção:** texturas base e de fluxo.
   - **Cor da Crosta / Cor da Lava / Cor do Núcleo:** controla o gradiente térmico da rocha fria até o magma incandescente.
   - **Velocidade Camadas (XY=1, ZW=2):** direção e velocidade das duas camadas de textura.
   - **Intensidade da Distorção UV:** o quanto o fluxo deforma as fissuras de lava.
   - **Limite da Crosta / Suavidade das Fissuras:** controla quanto da superfície é rocha sólida vs. lava derretida.
   - **Intensidade Emissiva (HDR) / Pulsação:** brilho e respiração térmica do magma.
   - **Amplitude, Frequência e Velocidade das Ondas:** controla o deslocamento de vértices (bolhas/ondulação).
   - **Cor, Potência e Intensidade do Fresnel:** brilho de calor nas bordas rasantes em relação à câmera.

---

## Descrição do Efeito e Recursos Implementados
O shader `Trabalho/LavaRealista` foi escrito em **ShaderLab + HLSL/CG** para o **Built-in Render Pipeline**, simulando lava vulcânica com crosta de rocha escura e fissuras incandescentes em movimento.

### Requisitos básicos atendidos
- **Vertex e Fragment Shader próprios** (`#pragma vertex vert`, `#pragma fragment frag`).
- **Propriedades no Inspector** organizadas por seção (`[Header(...)]`) para edição visual em tempo real.
- **Uso de texturas** (`_MainTex` e `_DistortionTex`).
- **Animação baseada em tempo** usando `_Time.y`.

### Recursos adicionais implementados
1. **Deslocamento de Vértices (`vert`):** ondulação contínua ao longo da normal do vértice (`v.normal`) combinando duas ondas senoidais para simular bolhas e movimento viscoso na superfície.
2. **Distorção e Movimento de UV em Duas Camadas (`frag`):** a textura `_DistortionTex` desloca as coordenadas UV da `_MainTex`, enquanto duas camadas de `_MainTex` deslizam em direções diferentes e são misturadas para evitar aparência estática.
3. **Segunda Textura / Máscara Térmica:** uso de `smoothstep` sobre a mistura das texturas para separar rocha fria (`_CrustColor`), lava laranja (`_LavaMidColor`) e núcleo incandescente (`_LavaHotColor`).
4. **Cálculo de Iluminação na Crosta + Aparência Emissiva HDR:** a rocha sólida recebe iluminação difusa (`dot(N, L) * _LightColor0`) e luz ambiente (`ShadeSH9`), enquanto as fissuras permanecem autoiluminadas e pulsantes.
5. **Efeito Fresnel:** cálculo dependente do ângulo de visão (`pow(1.0 - saturate(dot(N, V)), _FresnelPower)`) para destacar o calor nas bordas da malha.

---

## Créditos das Referências e Recursos
- **Documentação Oficial do Unity — ShaderLab:** estrutura de `Properties`, `SubShader`, `Pass` e tags de renderização.
- **Documentação Oficial do Unity — Built-in shader variables & UnityCG.cginc:** uso de `_Time.y`, `UnityObjectToClipPos`, `UnityObjectToWorldNormal`, `TRANSFORM_TEX` e `ShadeSH9`.
- **Microsoft HLSL Reference:** funções intrínsecas (`sin`, `cos`, `lerp`, `smoothstep`, `saturate`, `dot`, `pow`, `normalize`).
- **Recursos gráficos:** texturas seamless (`Lava_CrustNoise.png` e `Lava_Distortion.png`) geradas proceduralmente (ruído FBM + fissuras Voronoi) especialmente para este projeto.
