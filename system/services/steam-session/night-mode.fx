// Filtro de modo nocturno / luz azul para gamescope
// Reduce la luz azul desplazando la temperatura de color hacia tonos más cálidos

#include "ReShade.fxh"

uniform float colorTemperature <
    source = "colorTemperature";
    ui_type = "drag";
    ui_min = 1000;
    ui_max = 10000;
    ui_step = 100;
    ui_label = "Color Temperature (K)";
> = 6500.0;

uniform bool enableNightMode <
    source = "enableNightMode";
    ui_type = "checkbox";
    ui_label = "Enable Night Mode";
> = false;

float3 temperatureToRGB(float temp) {
    temp = temp / 100.0;
    float r, g, b;

    if (temp <= 66.0) {
        r = 255.0;
    } else {
        r = temp - 60.0;
        r = 329.698727446 * pow(r, -0.1332047592);
        r = clamp(r, 0.0, 255.0);
    }

    if (temp <= 66.0) {
        g = temp;
        g = 99.4708025861 * log(g) - 161.1195681661;
        g = clamp(g, 0.0, 255.0);
    } else {
        g = temp - 60.0;
        g = 288.1221695283 * pow(g, -0.0755148492);
        g = clamp(g, 0.0, 255.0);
    }

    if (temp >= 66.0) {
        b = 255.0;
    } else if (temp <= 19.0) {
        b = 0.0;
    } else {
        b = temp - 10.0;
        b = 138.5177312231 * log(b) - 305.0447927307;
        b = clamp(b, 0.0, 255.0);
    }

    return float3(r, g, b) / 255.0;
}

float3 applyColorTemperature(float3 color, float temp) {
    float3 rgb = temperatureToRGB(temp);
    // Normaliza a 6500K (punto blanco D65)
    float3 d65 = temperatureToRGB(6500.0);
    float3 scale = rgb / d65;
    return color * scale;
}

float4 main(float4 position : SV_Position, float2 texcoord : TEXCOORD0) : SV_Target0 {
    float4 color = tex2D(ReShade::BackBuffer, texcoord);

    if (enableNightMode) {
        color.rgb = applyColorTemperature(color.rgb, colorTemperature);
    }

    return color;
}

technique NightMode {
    pass {
        VertexShader = PostProcessVS;
        PixelShader = main;
    }
}