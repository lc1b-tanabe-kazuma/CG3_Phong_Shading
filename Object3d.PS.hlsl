#include "Object3d.hlsli"

struct PixelShaderOutput
{
    float32_t4 color : SV_Target;
};

struct Material
{
    float4 color;
    int enableLighting;
    float2 padding;
    float4x4 uvTranseform; 
    float shininess;
};

struct DirectionalLight
{
    float32_t4 color;
    float32_t3 direction;
    float intensity;
};

struct Camera
{
    float32_t3 worldPosition; 
    float padding;
};

ConstantBuffer<Material> gMaterial : register(b0);

Texture2D<float32_t4> gTexture : register(t0);

SamplerState gSampler : register(s0);

ConstantBuffer<DirectionalLight> gDirectionalLight : register(b1);

ConstantBuffer<Camera> gCamera : register(b2);

PixelShaderOutput main(VertexShaderOutput input)
{
    
    float4 transeformedUV = mul(float4(input.texcoord, 0.0f, 1.0f), gMaterial.uvTranseform);
    float32_t4 textureColor = gTexture.Sample(gSampler, transeformedUV.xy);
    PixelShaderOutput output;
    
    if (gMaterial.enableLighting != 0)
    {
        float NdotL = dot(normalize(input.normal), -gDirectionalLight.direction);
        float cos = pow(NdotL * 0.5f + 0.5f, 2.0f); // カメラ方向を算出
        float32_t3 toEye = normalize(gCamera.worldPosition - input.worldPosition);
        
        // 入射光の反射ベクトルを算出 
        float32_t3 reflectLight = reflect(gDirectionalLight.direction, normalize(input.normal));
       
        // カメラと入射光の反射ベクトルの内積を算出
        float RdotE = dot(reflectLight, toEye);
       
        // スペキュラ成分を算出 
        float specularPow = pow(saturate(RdotE), gMaterial.shininess); // 反射強度 
       
        // 拡散反射 
        float32_t3 diffuse = 
        gMaterial.color.rgb * textureColor.rgb * gDirectionalLight.color.rgb * cos * gDirectionalLight.intensity;
        
        // 鏡面反射 
        float32_t3 specular = 
        gDirectionalLight.color.rgb * gDirectionalLight.intensity * specularPow * float32_t3(1.0f, 1.0f, 1.0f);
       
        // 合成 
        output.color.rgb = diffuse + specular;
        output.color.a = textureColor.a * gMaterial.color.a;
    }
    else
    {
        output.color = gMaterial.color * textureColor;
    }
    return output;
}