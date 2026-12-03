// F1 25 / Swofty - Vector Motion Blur Experimental v0.1
// Tentative compute shader.
// Assumptions:
//   t0 = current scene color (HUD-less picture)
//   t1 = game depth buffer
//   t2 = eaid://ego_package/dlss_motion_vectors.image   (via inputs[] in assets.json)
//   t3 = eaid://ego_package/dlss_linear_depth.image     (optional; not used yet)
//   u0 = output picture UAV
// This has NOT been validated against Swofty's shader ABI yet.

Texture2D<float4> gSceneColor  : register(t0);
Texture2D<float>  gDepth       : register(t1);
Texture2D<float2> gMotionVec   : register(t2);
Texture2D<float>  gLinearDepth : register(t3);
RWTexture2D<float4> gOut       : register(u0);

static const int   kSamples       = 12;   // 25 taps total
static const float kShutterScale  = 0.45; // overall blur strength
static const float kDepthReject   = 0.0015;
static const float kMinPixelBlur  = 0.75;
static const float kMaxPixelBlur  = 36.0;
static const bool  kShowVectors   = false; // change to true for debugging

float Luma(float3 c)
{
    return dot(c, float3(0.2126, 0.7152, 0.0722));
}

int2 ClampCoord(int2 p, int2 size)
{
    return clamp(p, int2(0, 0), size - 1);
}

float SampleDepthAtUV(float2 uv)
{
    uint dw, dh;
    gDepth.GetDimensions(dw, dh);
    int2 dc = ClampCoord(int2(uv * float2(dw, dh)), int2(dw, dh));
    return gDepth.Load(int3(dc, 0));
}

[numthreads(8, 8, 1)]
void main(uint3 id : SV_DispatchThreadID)
{
    uint width, height;
    gOut.GetDimensions(width, height);
    if (id.x >= width || id.y >= height)
        return;

    int2 pix = int2(id.xy);
    float2 uv = (float2(pix) + 0.5) / float2(width, height);

    float4 base = gSceneColor.Load(int3(pix, 0));

    uint mvW, mvH;
    gMotionVec.GetDimensions(mvW, mvH);
    int2 mvPix = ClampCoord(int2(uv * float2(mvW, mvH)), int2(mvW, mvH));
    float2 mv = gMotionVec.Load(int3(mvPix, 0));

    // Heuristic conversion: assume motion vectors are normalized to render-space UV.
    // If they are already in pixels, this will overshoot; clamp protects the result.
    float2 blurVecPx = mv * float2(width, height) * kShutterScale;
    float blurLen = length(blurVecPx);

    if (kShowVectors)
    {
        float2 enc = 0.5 + 0.5 * normalize(blurVecPx + float2(1e-6, 1e-6));
        float mag = saturate(blurLen / 16.0);
        gOut[pix] = float4(enc.x, enc.y, mag, 1.0);
        return;
    }

    if (blurLen < kMinPixelBlur)
    {
        gOut[pix] = base;
        return;
    }

    blurVecPx *= min(1.0, kMaxPixelBlur / max(blurLen, 1e-5));

    float baseDepth = SampleDepthAtUV(uv);

    float4 accum = 0.0;
    float  wsum  = 0.0;

    [unroll]
    for (int i = -kSamples; i <= kSamples; ++i)
    {
        float t = (float)i / (float)kSamples;
        float2 samplePos = float2(pix) + blurVecPx * t;
        int2 samplePix = ClampCoord(int2(samplePos + 0.5), int2(width, height));
        float2 sampleUV = (float2(samplePix) + 0.5) / float2(width, height);

        float sd = SampleDepthAtUV(sampleUV);
        float depthWeight = (abs(sd - baseDepth) <= kDepthReject) ? 1.0 : 0.0;

        float4 c = gSceneColor.Load(int3(samplePix, 0));
        float centerWeight = 1.0 - abs(t);
        float lumWeight = lerp(0.70, 1.00, saturate(Luma(c.rgb) * 1.5));
        float weight = max(0.0, centerWeight) * lumWeight * depthWeight;

        accum += c * weight;
        wsum  += weight;
    }

    gOut[pix] = (wsum > 1e-5) ? (accum / wsum) : base;
}
