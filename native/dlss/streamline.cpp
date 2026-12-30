/* DLSS through NVIDIA Streamline, on Vulkan. The C surface is in
   native/dlss/streamline.h; this is the half that speaks the SDK's C++. Built
   only when AE3D_STREAMLINE_ROOT names the SDK (build.sh); the stub in
   native/dlss/stub.c stands in otherwise.

   The runtime is loaded by hand -- sl.interposer.dll, opened from the
   directory asked for, AE3D_STREAMLINE, or beside the program -- and every
   Streamline call goes through the function pointers it exports, so this
   library links nothing of NVIDIA's: a machine without the runtime or the
   card is told so and draws without DLSS. No standard library: plain C
   idioms in a .cpp, so the engine's shared library links as before. */
#include "streamline.h"

#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>

#if defined(_WIN32)
#include <windows.h>
#endif

#include <vulkan/vulkan.h>

#include "sl.h"
#include "sl_consts.h"
#include "sl_dlss.h"
#include "sl_dlss_d.h"
#include "sl_dlss_g.h"
#include "sl_reflex.h"

static char g_error[512];
static void *g_module;
static void *g_gipa;
static int g_ready;
static sl::FrameToken *g_frame;
static sl::ViewportHandle g_viewport{0u};

/* The exports, by name, from the module. */
static PFun_slInit *p_slInit;
static PFun_slShutdown *p_slShutdown;
static PFun_slFreeResources *p_slFreeResources;
static bool g_evaluated;
static PFun_slIsFeatureSupported *p_slIsFeatureSupported;
static PFun_slSetTagForFrame *p_slSetTagForFrame;
static PFun_slSetConstants *p_slSetConstants;
static PFun_slGetFeatureFunction *p_slGetFeatureFunction;
static PFun_slGetNewFrameToken *p_slGetNewFrameToken;
static PFun_slEvaluateFeature *p_slEvaluateFeature;
static PFun_slDLSSGetOptimalSettings *p_slDLSSGetOptimalSettings;
static PFun_slDLSSSetOptions *p_slDLSSSetOptions;
static PFun_slDLSSDGetOptimalSettings *p_slDLSSDGetOptimalSettings;
static PFun_slDLSSDSetOptions *p_slDLSSDSetOptions;
static bool g_denoiser_asked;       /* its plugin was asked for with the runtime */
static bool g_denoiser_evaluated;
static PFun_slReflexGetState *p_slReflexGetState;
static PFun_slReflexSleep *p_slReflexSleep;
static PFun_slReflexSetOptions *p_slReflexSetOptions;
static PFun_slPCLSetMarker *p_slPCLSetMarker;
static PFun_slPCLGetState *p_slPCLGetState;
static int g_wanted;                /* AE3D_DLSS_WANT_*, before the load */
static bool g_latency_asked;        /* its plugins were asked for with the runtime */
static PFun_slSetFeatureLoaded *p_slSetFeatureLoaded;
static PFun_slDLSSGSetOptions *p_slDLSSGSetOptions;
static PFun_slDLSSGGetState *p_slDLSSGGetState;
static bool g_frames_asked;         /* its plugin was asked for with the runtime */
static bool g_frames_loaded;        /* and stands in the next swapchain's place */
static bool g_frames_made;          /* it was on: it holds images */

static void fail(const char *what, sl::Result result) {
    snprintf(g_error, sizeof(g_error), "%s (sl::Result %u)", what, (unsigned)result);
}

static void log_message(sl::LogType type, const char *msg) {
    if (type == sl::LogType::eError) {
        snprintf(g_error, sizeof(g_error), "%s", msg ? msg : "");
        fprintf(stderr, "ae3d dlss: %s", msg ? msg : "\n");
    } else if (type == sl::LogType::eWarn || getenv("AE3D_DLSS_LOG")) {
        fprintf(stderr, "ae3d dlss: %s", msg ? msg : "\n");
    }
}

static void *load_symbol(const char *name) {
#if defined(_WIN32)
    return (void *)GetProcAddress((HMODULE)g_module, name);
#else
    (void)name;
    return NULL;
#endif
}

extern "C" int ae3d_dlss_built(void) { return 1; }

extern "C" const char *ae3d_dlss_last_error(void) { return g_error; }

extern "C" void *ae3d_dlss_instance_proc_addr(void) { return g_ready ? g_gipa : NULL; }

#if defined(_WIN32)
/* The directory Streamline's runtime is looked for in: `directory`, else
   AE3D_STREAMLINE, else the program's own. */
static bool runtime_in(const char *directory, char *out, size_t size) {
    if (!directory || !*directory) directory = getenv("AE3D_STREAMLINE");
    if (directory && *directory) {
        int n = snprintf(out, size, "%s", directory);
        return n > 0 && (size_t)n < size;
    }
    DWORD n = GetModuleFileNameA(NULL, out, (DWORD)size);
    if (n == 0 || n >= size) return false;
    char *slash = strrchr(out, '\\');
    if (slash) *slash = 0;
    return true;
}

/* Whether the `count` files named are all in that directory. */
static bool files_in(const char *directory, const char *const *names, int count) {
    char path[1024];
    char file[1200];
    if (!runtime_in(directory, path, sizeof(path))) return false;
    for (int i = 0; i < count; i++) {
        snprintf(file, sizeof(file), "%s\\%s", path, names[i]);
        if (GetFileAttributesA(file) == INVALID_FILE_ATTRIBUTES) return false;
    }
    return true;
}
#endif

extern "C" int ae3d_dlss_installed(const char *directory) {
#if defined(_WIN32)
    static const char *const files[] = { "sl.interposer.dll", "sl.common.dll", "sl.dlss.dll", "nvngx_dlss.dll" };
    return files_in(directory, files, 4) ? 1 : 0;
#else
    (void)directory;
    return 0;
#endif
}

extern "C" int ae3d_dlss_denoiser_installed(const char *directory) {
#if defined(_WIN32)
    static const char *const files[] = { "sl.dlss_d.dll", "nvngx_dlssd.dll" };
    return ae3d_dlss_installed(directory) && files_in(directory, files, 2) ? 1 : 0;
#else
    (void)directory;
    return 0;
#endif
}

extern "C" int ae3d_dlss_latency_installed(const char *directory) {
#if defined(_WIN32)
    static const char *const files[] = { "sl.reflex.dll", "sl.pcl.dll", "NvLowLatencyVk.dll" };
    return ae3d_dlss_installed(directory) && files_in(directory, files, 3) ? 1 : 0;
#else
    (void)directory;
    return 0;
#endif
}

extern "C" int ae3d_dlss_frames_installed(const char *directory) {
#if defined(_WIN32)
    static const char *const files[] = { "sl.dlss_g.dll", "nvngx_dlssg.dll" };
    return ae3d_dlss_latency_installed(directory) && files_in(directory, files, 2) ? 1 : 0;
#else
    (void)directory;
    return 0;
#endif
}

extern "C" void ae3d_dlss_want(int parts) {
    if (parts & AE3D_DLSS_WANT_FRAMES) parts |= AE3D_DLSS_WANT_LATENCY;
    g_wanted = parts;
}

extern "C" int ae3d_dlss_load(const char *directory) {
#if !defined(_WIN32)
    (void)directory;
    snprintf(g_error, sizeof(g_error), "Streamline runs on Windows");
    return 0;
#else
    char path[1024];
    wchar_t wdir[1024];
    const wchar_t *plugin_paths[1];
    sl::Preferences pref{};
    sl::Feature features[5] = { sl::kFeatureDLSS };
    uint32_t count = 1;
    sl::Result result;

    if (g_ready) return 1;
    if (!runtime_in(directory, path, sizeof(path))) { snprintf(g_error, sizeof(g_error), "no program path"); return 0; }
    directory = path;
    {
        char module_path[1200];
        snprintf(module_path, sizeof(module_path), "%s\\sl.interposer.dll", directory);
        g_module = (void *)LoadLibraryA(module_path);
        if (!g_module) {
            snprintf(g_error, sizeof(g_error), "sl.interposer.dll not found in %.400s", directory);
            return 0;
        }
    }
    p_slInit = (PFun_slInit *)load_symbol("slInit");
    p_slFreeResources = (PFun_slFreeResources *)load_symbol("slFreeResources");
    p_slShutdown = (PFun_slShutdown *)load_symbol("slShutdown");
    p_slIsFeatureSupported = (PFun_slIsFeatureSupported *)load_symbol("slIsFeatureSupported");
    p_slSetTagForFrame = (PFun_slSetTagForFrame *)load_symbol("slSetTagForFrame");
    p_slSetConstants = (PFun_slSetConstants *)load_symbol("slSetConstants");
    p_slGetFeatureFunction = (PFun_slGetFeatureFunction *)load_symbol("slGetFeatureFunction");
    p_slGetNewFrameToken = (PFun_slGetNewFrameToken *)load_symbol("slGetNewFrameToken");
    p_slEvaluateFeature = (PFun_slEvaluateFeature *)load_symbol("slEvaluateFeature");
    p_slSetFeatureLoaded = (PFun_slSetFeatureLoaded *)load_symbol("slSetFeatureLoaded");
    g_gipa = load_symbol("vkGetInstanceProcAddr");
    if (!p_slInit || !p_slSetFeatureLoaded || !p_slFreeResources || !p_slShutdown || !p_slIsFeatureSupported || !p_slSetTagForFrame || !p_slSetConstants ||
        !p_slGetFeatureFunction || !p_slGetNewFrameToken || !p_slEvaluateFeature || !g_gipa) {
        snprintf(g_error, sizeof(g_error), "sl.interposer.dll is missing an export");
        return 0;
    }

    MultiByteToWideChar(CP_UTF8, 0, directory, -1, wdir, 1024);
    plugin_paths[0] = wdir;
    pref.showConsole = false;
    pref.logLevel = getenv("AE3D_DLSS_LOG") ? sl::LogLevel::eVerbose : sl::LogLevel::eDefault;
    pref.pathsToPlugins = plugin_paths;
    pref.numPathsToPlugins = 1;
    pref.logMessageCallback = log_message;
    /* Frame-based tagging, no state tracking of the command buffer (the
       renderer rebinds what it needs after an evaluation), nothing
       downloaded or loaded that did not come with the runtime. */
    pref.flags = sl::PreferenceFlags::eDisableCLStateTracking | sl::PreferenceFlags::eUseFrameBasedResourceTagging;
    pref.featuresToLoad = features;
    /* The denoiser for a program that wants it, where its files are: another
       plugin and its network, which no other program pays for. */
    g_denoiser_asked = (g_wanted & AE3D_DLSS_WANT_DENOISER) && ae3d_dlss_denoiser_installed(directory) != 0;
    if (g_denoiser_asked) features[count++] = sl::kFeatureDLSS_RR;
    /* Reflex and the marks it goes by, for a program that wants them. */
    g_latency_asked = (g_wanted & AE3D_DLSS_WANT_LATENCY) && ae3d_dlss_latency_installed(directory) != 0;
    if (g_latency_asked) {
        features[count++] = sl::kFeatureReflex;
        features[count++] = sl::kFeaturePCL;
    }
    /* Frames between the drawn ones, on top of those marks. It is loaded with
       the device, which it asks queues and extensions of, and taken out
       before the first swapchain (ae3d_dlss_frames_load). */
    g_frames_asked = g_latency_asked && (g_wanted & AE3D_DLSS_WANT_FRAMES) && ae3d_dlss_frames_installed(directory) != 0;
    g_frames_loaded = g_frames_asked;
    if (g_frames_asked) features[count++] = sl::kFeatureDLSS_G;
    pref.numFeaturesToLoad = count;
    pref.applicationId = 231313132;   /* the SDK sample's: NGX wants one; a shipped game gets its own from NVIDIA */
    pref.engine = sl::EngineType::eCustom;
    pref.renderAPI = sl::RenderAPI::eVulkan;
    /* NGX writes its logs and data beside the plugins. */
    pref.pathToLogsAndData = wdir;
    result = p_slInit(pref, sl::kSDKVersion);
    if (result != sl::Result::eOk) { fail("slInit failed", result); return 0; }

    g_ready = 1;
    return 1;
#endif
}

/* The DLSS plugin's own functions, which it hands out only once the device
   exists: fetched on first use, after the device. */
static int dlss_functions(void) {
    sl::Result result;
    if (p_slDLSSGetOptimalSettings && p_slDLSSSetOptions) return 1;
    result = p_slGetFeatureFunction(sl::kFeatureDLSS, "slDLSSGetOptimalSettings", (void *&)p_slDLSSGetOptimalSettings);
    if (result != sl::Result::eOk) { fail("slDLSSGetOptimalSettings missing", result); return 0; }
    result = p_slGetFeatureFunction(sl::kFeatureDLSS, "slDLSSSetOptions", (void *&)p_slDLSSSetOptions);
    if (result != sl::Result::eOk) { fail("slDLSSSetOptions missing", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_supported(void *vk_physical_device) {
    sl::AdapterInfo adapter{};
    sl::Result result;
    if (!g_ready) return 0;
    adapter.vkPhysicalDevice = vk_physical_device;
    result = p_slIsFeatureSupported(sl::kFeatureDLSS, adapter);
    if (result != sl::Result::eOk) { fail("DLSS is not supported on this device", result); return 0; }
    return 1;
}

static sl::DLSSMode mode_of(int mode) {
    switch (mode) {
    case AE3D_DLSS_PERFORMANCE: return sl::DLSSMode::eMaxPerformance;
    case AE3D_DLSS_BALANCED: return sl::DLSSMode::eBalanced;
    case AE3D_DLSS_QUALITY: return sl::DLSSMode::eMaxQuality;
    case AE3D_DLSS_ULTRA_PERFORMANCE: return sl::DLSSMode::eUltraPerformance;
    case AE3D_DLSS_ULTRA_QUALITY: return sl::DLSSMode::eUltraQuality;
    case AE3D_DLSS_DLAA: return sl::DLSSMode::eDLAA;
    default: return sl::DLSSMode::eOff;
    }
}

static void fill_options(sl::DLSSOptions &options, int mode, unsigned out_w, unsigned out_h) {
    options.mode = mode_of(mode);
    options.outputWidth = out_w;
    options.outputHeight = out_h;
    /* The scene's colour is light, before the frame's tone curve: DLSS
       weighs it by its own exposure, which it measures. */
    options.colorBuffersHDR = sl::Boolean::eTrue;
    options.useAutoExposure = sl::Boolean::eTrue;
    // The 310.9 Performance and Ultra Performance defaults expect GENERAL
    // on first use of two private NGX images. K initializes them on Vulkan.
    options.performancePreset = sl::DLSSPreset::ePresetK;
    options.ultraPerformancePreset = sl::DLSSPreset::ePresetK;
}

extern "C" int ae3d_dlss_optimal(int mode, unsigned out_w, unsigned out_h, unsigned *render_w, unsigned *render_h) {
    sl::DLSSOptions options{};
    sl::DLSSOptimalSettings settings{};
    sl::Result result;
    if (!g_ready || !dlss_functions()) return 0;
    fill_options(options, mode, out_w, out_h);
    result = p_slDLSSGetOptimalSettings(options, settings);
    if (result != sl::Result::eOk) { fail("slDLSSGetOptimalSettings failed", result); return 0; }
    if (render_w) *render_w = settings.optimalRenderWidth;
    if (render_h) *render_h = settings.optimalRenderHeight;
    if (settings.optimalRenderWidth == 0 || settings.optimalRenderHeight == 0) {
        snprintf(g_error, sizeof(g_error), "DLSS gave no render size for mode %d at %ux%u (min %ux%u, max %ux%u)",
                 mode, out_w, out_h, settings.renderWidthMin, settings.renderHeightMin,
                 settings.renderWidthMax, settings.renderHeightMax);
        return 0;
    }
    return 1;
}

extern "C" int ae3d_dlss_set_options(int mode, unsigned out_w, unsigned out_h) {
    sl::DLSSOptions options{};
    sl::Result result;
    if (!g_ready || !dlss_functions()) return 0;
    fill_options(options, mode, out_w, out_h);
    result = p_slDLSSSetOptions(g_viewport, options);
    if (result != sl::Result::eOk) { fail("slDLSSSetOptions failed", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_begin_frame(unsigned frame_index) {
    sl::Result result;
    if (!g_ready) return 0;
    result = p_slGetNewFrameToken(g_frame, &frame_index);
    if (result != sl::Result::eOk) { fail("slGetNewFrameToken failed", result); return 0; }
    return 1;
}

static void matrix(sl::float4x4 &out, const float *m) {
    /* The scene's matrices are column-major and act on column vectors;
       Streamline's are row-major and act on row vectors. The one is the
       transpose of the other, and a column-major transpose is the same
       sixteen floats in the same order. */
    for (int r = 0; r < 4; r++) {
        out.row[r].x = m[r * 4 + 0];
        out.row[r].y = m[r * 4 + 1];
        out.row[r].z = m[r * 4 + 2];
        out.row[r].w = m[r * 4 + 3];
    }
}

extern "C" int ae3d_dlss_set_constants(const ae3d_dlss_camera *c) {
    sl::Constants k{};
    sl::Result result;
    if (!g_ready || !g_frame || !c) return 0;
    matrix(k.cameraViewToClip, c->view_to_clip);
    matrix(k.clipToCameraView, c->clip_to_view);
    matrix(k.clipToPrevClip, c->clip_to_prev_clip);
    matrix(k.prevClipToClip, c->prev_clip_to_clip);
    k.jitterOffset = { c->jitter_x, c->jitter_y };
    k.mvecScale = { c->mvec_scale_x, c->mvec_scale_y };
    k.cameraPinholeOffset = { 0.0f, 0.0f };
    k.cameraPos = { c->position[0], c->position[1], c->position[2] };
    k.cameraUp = { c->up[0], c->up[1], c->up[2] };
    k.cameraRight = { c->right[0], c->right[1], c->right[2] };
    k.cameraFwd = { c->forward[0], c->forward[1], c->forward[2] };
    k.cameraNear = c->near_plane;
    k.cameraFar = c->far_plane;
    k.cameraFOV = c->fov;
    k.cameraAspectRatio = c->aspect;
    k.depthInverted = c->depth_inverted ? sl::Boolean::eTrue : sl::Boolean::eFalse;
    k.cameraMotionIncluded = sl::Boolean::eTrue;
    k.motionVectors3D = sl::Boolean::eFalse;
    k.reset = c->reset ? sl::Boolean::eTrue : sl::Boolean::eFalse;
    k.orthographicProjection = sl::Boolean::eFalse;
    k.motionVectorsDilated = sl::Boolean::eFalse;
    k.motionVectorsJittered = sl::Boolean::eFalse;
    result = p_slSetConstants(k, *g_frame, g_viewport);
    if (result != sl::Result::eOk) { fail("slSetConstants failed", result); return 0; }
    return 1;
}

static void resource(sl::Resource &r, const ae3d_dlss_image *img) {
    r = sl::Resource(sl::ResourceType::eTex2d, img->image, img->memory, img->view, img->layout);
    r.width = img->width;
    r.height = img->height;
    r.nativeFormat = img->format;
    r.mipLevels = 1;
    r.arrayLayers = 1;
    r.usage = img->usage;
}

extern "C" int ae3d_dlss_tag(const ae3d_dlss_image *depth, const ae3d_dlss_image *motion,
                             const ae3d_dlss_image *colour_in, const ae3d_dlss_image *colour_out,
                             void *command_buffer) {
    sl::Resource res[4];
    sl::Extent render_extent{};
    sl::Extent out_extent{};
    sl::Result result;
    if (!g_ready || !g_frame) return 0;
    resource(res[0], depth);
    resource(res[1], motion);
    resource(res[2], colour_in);
    resource(res[3], colour_out);
    render_extent.width = colour_in->width;
    render_extent.height = colour_in->height;
    out_extent.width = colour_out->width;
    out_extent.height = colour_out->height;
    // Both colour targets stay allocated through presentation. Tagging
    // the input as volatile makes Streamline clone it before evaluation.
    sl::ResourceTag tags[4] = {
        sl::ResourceTag(&res[0], sl::kBufferTypeDepth, sl::ResourceLifecycle::eValidUntilPresent, &render_extent),
        sl::ResourceTag(&res[1], sl::kBufferTypeMotionVectors, sl::ResourceLifecycle::eValidUntilPresent, &render_extent),
        sl::ResourceTag(&res[2], sl::kBufferTypeScalingInputColor, sl::ResourceLifecycle::eValidUntilPresent, &render_extent),
        sl::ResourceTag(&res[3], sl::kBufferTypeScalingOutputColor, sl::ResourceLifecycle::eValidUntilPresent, &out_extent),
    };
    result = p_slSetTagForFrame(*g_frame, g_viewport, tags, 4, (sl::CommandBuffer *)command_buffer);
    if (result != sl::Result::eOk) { fail("slSetTagForFrame failed", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_evaluate(void *command_buffer) {
    const sl::BaseStructure *inputs[1] = { &g_viewport };
    sl::Result result;
    if (!g_ready || !g_frame) return 0;
    g_evaluated = true;
    result = p_slEvaluateFeature(sl::kFeatureDLSS, *g_frame, inputs, 1, (sl::CommandBuffer *)command_buffer);
    if (result != sl::Result::eOk) { fail("slEvaluateFeature failed", result); return 0; }
    return 1;
}

/* --- Ray Reconstruction ------------------------------------------------------ */

/* Its plugin's functions, handed out once the device exists, as DLSS's. */
static int denoiser_functions(void) {
    sl::Result result;
    if (p_slDLSSDGetOptimalSettings && p_slDLSSDSetOptions) return 1;
    result = p_slGetFeatureFunction(sl::kFeatureDLSS_RR, "slDLSSDGetOptimalSettings", (void *&)p_slDLSSDGetOptimalSettings);
    if (result != sl::Result::eOk) { fail("slDLSSDGetOptimalSettings missing", result); return 0; }
    result = p_slGetFeatureFunction(sl::kFeatureDLSS_RR, "slDLSSDSetOptions", (void *&)p_slDLSSDSetOptions);
    if (result != sl::Result::eOk) { fail("slDLSSDSetOptions missing", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_denoiser_supported(void *vk_physical_device) {
    sl::AdapterInfo adapter{};
    sl::Result result;
    if (!g_ready) return 0;
    if (!g_denoiser_asked) {
        if (g_wanted & AE3D_DLSS_WANT_DENOISER)
            snprintf(g_error, sizeof(g_error), "sl.dlss_d.dll and nvngx_dlssd.dll are not beside sl.interposer.dll");
        else
            snprintf(g_error, sizeof(g_error), "the denoiser was not asked for before Vulkan started");
        return 0;
    }
    adapter.vkPhysicalDevice = vk_physical_device;
    result = p_slIsFeatureSupported(sl::kFeatureDLSS_RR, adapter);
    switch (result) {
    case sl::Result::eOk: return 1;
    case sl::Result::eErrorOSOutOfDate: fail("Ray Reconstruction needs a newer Windows", result); break;
    case sl::Result::eErrorDriverOutOfDate: fail("Ray Reconstruction needs a newer graphics driver", result); break;
    case sl::Result::eErrorNoSupportedAdapterFound:
    case sl::Result::eErrorAdapterNotSupported: fail("Ray Reconstruction does not run on this graphics card", result); break;
    default: fail("Ray Reconstruction is not supported here", result); break;
    }
    return 0;
}

static void fill_denoiser(sl::DLSSDOptions &options, int mode, unsigned out_w, unsigned out_h,
                          const float *world_to_view, const float *view_to_world) {
    static const float same[16] = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 };
    options.mode = mode_of(mode);
    options.outputWidth = out_w;
    options.outputHeight = out_h;
    options.colorBuffersHDR = sl::Boolean::eTrue;     /* it takes no other */
    options.normalRoughnessMode = sl::DLSSDNormalRoughnessMode::ePacked;
    matrix(options.worldToCameraView, world_to_view && view_to_world ? world_to_view : same);
    matrix(options.cameraViewToWorld, world_to_view && view_to_world ? view_to_world : same);
}

extern "C" int ae3d_dlss_denoiser_optimal(int mode, unsigned out_w, unsigned out_h, unsigned *render_w, unsigned *render_h) {
    sl::DLSSDOptions options{};
    sl::DLSSDOptimalSettings settings{};
    sl::Result result;
    if (!g_ready || !g_denoiser_asked || !denoiser_functions()) return 0;
    fill_denoiser(options, mode, out_w, out_h, NULL, NULL);
    result = p_slDLSSDGetOptimalSettings(options, settings);
    if (result != sl::Result::eOk) { fail("slDLSSDGetOptimalSettings failed", result); return 0; }
    if (render_w) *render_w = settings.optimalRenderWidth;
    if (render_h) *render_h = settings.optimalRenderHeight;
    if (settings.optimalRenderWidth == 0 || settings.optimalRenderHeight == 0) {
        snprintf(g_error, sizeof(g_error), "Ray Reconstruction gave no render size for mode %d at %ux%u", mode, out_w, out_h);
        return 0;
    }
    return 1;
}

extern "C" int ae3d_dlss_denoiser_options(int mode, unsigned out_w, unsigned out_h,
                                          const float *world_to_view, const float *view_to_world) {
    sl::DLSSDOptions options{};
    sl::Result result;
    if (!g_ready || !g_denoiser_asked || !denoiser_functions()) return 0;
    fill_denoiser(options, mode, out_w, out_h, world_to_view, view_to_world);
    result = p_slDLSSDSetOptions(g_viewport, options);
    if (result != sl::Result::eOk) { fail("slDLSSDSetOptions failed", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_denoiser_tag(const ae3d_dlss_image *guides, void *command_buffer) {
    static const sl::BufferType kinds[AE3D_DLSS_GUIDES] = {
        sl::kBufferTypeAlbedo, sl::kBufferTypeSpecularAlbedo, sl::kBufferTypeNormalRoughness, sl::kBufferTypeSpecularHitDistance
    };
    sl::Resource res[AE3D_DLSS_GUIDES];
    sl::ResourceTag tags[AE3D_DLSS_GUIDES];
    sl::Extent extent{};
    sl::Result result;
    if (!g_ready || !g_frame || !guides) return 0;
    extent.width = guides[0].width;
    extent.height = guides[0].height;
    for (int i = 0; i < AE3D_DLSS_GUIDES; i++) {
        resource(res[i], &guides[i]);
        tags[i] = sl::ResourceTag(&res[i], kinds[i], sl::ResourceLifecycle::eValidUntilPresent, &extent);
    }
    result = p_slSetTagForFrame(*g_frame, g_viewport, tags, AE3D_DLSS_GUIDES, (sl::CommandBuffer *)command_buffer);
    if (result != sl::Result::eOk) { fail("slSetTagForFrame failed for the denoiser's guides", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_denoiser_evaluate(void *command_buffer) {
    const sl::BaseStructure *inputs[1] = { &g_viewport };
    sl::Result result;
    if (!g_ready || !g_frame || !g_denoiser_asked) return 0;
    g_denoiser_evaluated = true;
    result = p_slEvaluateFeature(sl::kFeatureDLSS_RR, *g_frame, inputs, 1, (sl::CommandBuffer *)command_buffer);
    if (result != sl::Result::eOk) { fail("slEvaluateFeature failed for Ray Reconstruction", result); return 0; }
    return 1;
}

extern "C" void ae3d_dlss_denoiser_release(void) {
    sl::DLSSDOptions options{};
    sl::Result released;
    if (!g_ready || !g_denoiser_evaluated) return;
    if (p_slDLSSDSetOptions) p_slDLSSDSetOptions(g_viewport, options);
    released = p_slFreeResources(sl::kFeatureDLSS_RR, g_viewport);
    if (released != sl::Result::eOk) fail("slFreeResources failed for Ray Reconstruction", released);
    g_denoiser_evaluated = false;
}

/* --- Reflex -------------------------------------------------------------------- */

static int latency_functions(void) {
    static const struct { sl::Feature feature; const char *name; void **to; } wanted[] = {
        { sl::kFeatureReflex, "slReflexGetState", (void **)&p_slReflexGetState },
        { sl::kFeatureReflex, "slReflexSleep", (void **)&p_slReflexSleep },
        { sl::kFeatureReflex, "slReflexSetOptions", (void **)&p_slReflexSetOptions },
        { sl::kFeaturePCL, "slPCLSetMarker", (void **)&p_slPCLSetMarker },
    };
    if (p_slReflexGetState && p_slReflexSleep && p_slReflexSetOptions && p_slPCLSetMarker) return 1;
    for (size_t i = 0; i < sizeof(wanted) / sizeof(wanted[0]); i++) {
        sl::Result result = p_slGetFeatureFunction(wanted[i].feature, wanted[i].name, *wanted[i].to);
        if (result != sl::Result::eOk) {
            snprintf(g_error, sizeof(g_error), "%s missing (sl::Result %u)", wanted[i].name, (unsigned)result);
            return 0;
        }
    }
    return 1;
}

extern "C" int ae3d_dlss_latency_supported(void *vk_physical_device) {
    static sl::ReflexState state;       /* 64 frames' reports: not the stack's */
    sl::AdapterInfo adapter{};
    sl::Result result;
    if (!g_ready) return 0;
    if (!g_latency_asked) {
        if (g_wanted & AE3D_DLSS_WANT_LATENCY)
            snprintf(g_error, sizeof(g_error), "sl.reflex.dll, sl.pcl.dll and NvLowLatencyVk.dll are not beside sl.interposer.dll");
        else
            snprintf(g_error, sizeof(g_error), "low latency was not asked for before Vulkan started");
        return 0;
    }
    adapter.vkPhysicalDevice = vk_physical_device;
    result = p_slIsFeatureSupported(sl::kFeatureReflex, adapter);
    if (result == sl::Result::eOk) result = p_slIsFeatureSupported(sl::kFeaturePCL, adapter);
    switch (result) {
    case sl::Result::eOk: break;
    case sl::Result::eErrorOSOutOfDate: fail("Reflex needs a newer Windows", result); return 0;
    case sl::Result::eErrorDriverOutOfDate: fail("Reflex needs a newer graphics driver", result); return 0;
    case sl::Result::eErrorNoSupportedAdapterFound:
    case sl::Result::eErrorAdapterNotSupported: fail("Reflex does not run on this graphics card", result); return 0;
    default: fail("Reflex is not supported here", result); return 0;
    }
    if (!latency_functions()) return 0;
    result = p_slReflexGetState(state);
    if (result != sl::Result::eOk) { fail("slReflexGetState failed", result); return 0; }
    if (!state.lowLatencyAvailable) {
        snprintf(g_error, sizeof(g_error), "Reflex says this graphics card or its driver holds no frame back");
        return 0;
    }
    return 1;
}

extern "C" int ae3d_dlss_latency_options(int level, unsigned limit_us) {
    sl::ReflexOptions options{};
    sl::Result result;
    if (!g_ready || !g_latency_asked || !latency_functions()) return 0;
    options.mode = level >= 2 ? sl::eLowLatencyWithBoost : level == 1 ? sl::eLowLatency : sl::eOff;
    options.frameLimitUs = limit_us;
    result = p_slReflexSetOptions(options);
    if (result != sl::Result::eOk) { fail("slReflexSetOptions failed", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_latency_sleep(void) {
    sl::Result result;
    if (!g_ready || !g_frame || !p_slReflexSleep) return 0;
    result = p_slReflexSleep(*g_frame);
    if (result != sl::Result::eOk) { fail("slReflexSleep failed", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_latency_mark(int marker) {
    sl::Result result;
    if (!g_ready || !g_frame || !p_slPCLSetMarker) return 0;
    result = p_slPCLSetMarker((sl::PCLMarker)marker, *g_frame);
    if (result != sl::Result::eOk) { fail("slPCLSetMarker failed", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_latency_message(void) {
    sl::PCLState state{};
    if (!g_ready || !g_latency_asked) return 0;
    if (!p_slPCLGetState &&
        p_slGetFeatureFunction(sl::kFeaturePCL, "slPCLGetState", (void *&)p_slPCLGetState) != sl::Result::eOk) {
        p_slPCLGetState = NULL;
        return 0;
    }
    state.statsWindowMessage = 0;
    return p_slPCLGetState(state) == sl::Result::eOk ? (int)state.statsWindowMessage : 0;
}

extern "C" double ae3d_dlss_latency_ms(void) {
    static sl::ReflexState state;
    double total = 0.0;
    int frames = 0;
    if (!g_ready || !p_slReflexGetState) return 0.0;
    if (p_slReflexGetState(state) != sl::Result::eOk || !state.latencyReportAvailable) return 0.0;
    /* The clocks are microseconds. A frame not finished yet has no end. */
    for (int i = 0; i < sl::kReflexFrameReportCount; i++) {
        const sl::ReflexReport &frame = state.frameReport[i];
        if (frame.simStartTime == 0 || frame.gpuRenderEndTime <= frame.simStartTime) continue;
        total += (double)(frame.gpuRenderEndTime - frame.simStartTime);
        frames++;
    }
    return frames ? total / frames / 1000.0 : 0.0;
}

/* --- Frame Generation --------------------------------------------------------- */

/* Its functions, asked of the plugin each time it was loaded again. */
static int frames_functions(void) {
    sl::Result result;
    if (!g_frames_loaded) { snprintf(g_error, sizeof(g_error), "frame generation is not loaded"); return 0; }
    if (p_slDLSSGSetOptions && p_slDLSSGGetState) return 1;
    result = p_slGetFeatureFunction(sl::kFeatureDLSS_G, "slDLSSGSetOptions", (void *&)p_slDLSSGSetOptions);
    if (result != sl::Result::eOk) { fail("slDLSSGSetOptions missing", result); return 0; }
    result = p_slGetFeatureFunction(sl::kFeatureDLSS_G, "slDLSSGGetState", (void *&)p_slDLSSGGetState);
    if (result != sl::Result::eOk) { fail("slDLSSGGetState missing", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_frames_supported(void *vk_physical_device) {
    sl::AdapterInfo adapter{};
    sl::Result result;
    if (!g_ready) return 0;
    if (!g_frames_asked) {
        if (g_wanted & AE3D_DLSS_WANT_FRAMES)
            snprintf(g_error, sizeof(g_error), "sl.dlss_g.dll, nvngx_dlssg.dll and Reflex's files are not beside sl.interposer.dll");
        else
            snprintf(g_error, sizeof(g_error), "frame generation was not asked for before Vulkan started");
        return 0;
    }
    adapter.vkPhysicalDevice = vk_physical_device;
    result = p_slIsFeatureSupported(sl::kFeatureDLSS_G, adapter);
    switch (result) {
    case sl::Result::eOk: return 1;
    case sl::Result::eErrorOSOutOfDate: fail("frame generation needs a newer Windows", result); break;
    case sl::Result::eErrorOSDisabledHWS:
        fail("frame generation needs hardware-accelerated GPU scheduling, which is off in Windows' graphics settings", result);
        break;
    case sl::Result::eErrorDriverOutOfDate: fail("frame generation needs a newer graphics driver", result); break;
    case sl::Result::eErrorNoSupportedAdapterFound:
    case sl::Result::eErrorAdapterNotSupported: fail("frame generation does not run on this graphics card", result); break;
    default: fail("frame generation is not supported here", result); break;
    }
    return 0;
}

extern "C" int ae3d_dlss_frames_load(int on) {
    sl::Result result;
    if (!g_ready || !g_frames_asked) return !on;
    if (g_frames_loaded == (on != 0)) return 1;
    result = p_slSetFeatureLoaded(sl::kFeatureDLSS_G, on != 0);
    if (result != sl::Result::eOk) { fail("slSetFeatureLoaded failed for frame generation", result); return 0; }
    g_frames_loaded = on != 0;
    p_slDLSSGSetOptions = NULL;
    p_slDLSSGGetState = NULL;
    return 1;
}

extern "C" int ae3d_dlss_frames_options(int frames) {
    sl::DLSSGOptions options{};
    sl::Result result;
    if (!g_ready || !frames_functions()) return 0;
    options.mode = frames > 0 ? sl::DLSSGMode::eOn : sl::DLSSGMode::eOff;
    options.numFramesToGenerate = frames > 0 ? (uint32_t)frames : 1;
    /* Off for a menu and on again without a stutter; let go by
       ae3d_dlss_frames_release. An interface over the whole frame is found
       from its own picture, and nothing is made under it. */
    options.flags = sl::DLSSGFlags::eRetainResourcesWhenOff | sl::DLSSGFlags::eEnableFullscreenMenuDetection;
    result = p_slDLSSGSetOptions(g_viewport, options);
    if (result != sl::Result::eOk) { fail("slDLSSGSetOptions failed", result); return 0; }
    if (frames > 0) g_frames_made = true;
    return 1;
}

static int tag_two(const ae3d_dlss_image *first, sl::BufferType first_kind,
                   const ae3d_dlss_image *second, sl::BufferType second_kind, void *command_buffer) {
    sl::Resource res[2];
    sl::Extent extent[2]{};
    sl::Result result;
    if (!g_ready || !g_frame || !first || !second) return 0;
    resource(res[0], first);
    resource(res[1], second);
    extent[0].width = first->width;
    extent[0].height = first->height;
    extent[1].width = second->width;
    extent[1].height = second->height;
    sl::ResourceTag tags[2] = {
        sl::ResourceTag(&res[0], first_kind, sl::ResourceLifecycle::eValidUntilPresent, &extent[0]),
        sl::ResourceTag(&res[1], second_kind, sl::ResourceLifecycle::eValidUntilPresent, &extent[1]),
    };
    result = p_slSetTagForFrame(*g_frame, g_viewport, tags, 2, (sl::CommandBuffer *)command_buffer);
    if (result != sl::Result::eOk) { fail("slSetTagForFrame failed for frame generation", result); return 0; }
    return 1;
}

extern "C" int ae3d_dlss_frames_inputs(const ae3d_dlss_image *depth, const ae3d_dlss_image *motion, void *command_buffer) {
    return tag_two(depth, sl::kBufferTypeDepth, motion, sl::kBufferTypeMotionVectors, command_buffer);
}

extern "C" int ae3d_dlss_frames_pictures(const ae3d_dlss_image *scene, const ae3d_dlss_image *interface_over, void *command_buffer) {
    return tag_two(scene, sl::kBufferTypeHUDLessColor, interface_over, sl::kBufferTypeUIColorAndAlpha, command_buffer);
}

extern "C" int ae3d_dlss_frames_state(int *shown, int *most, int *least) {
    static const struct { sl::DLSSGStatus status; const char *words; } wrong[] = {
        { sl::DLSSGStatus::eFailResolutionTooLow, "the frame is smaller than frame generation takes" },
        { sl::DLSSGStatus::eFailReflexNotDetectedAtRuntime, "frame generation finds no Reflex on" },
        { sl::DLSSGStatus::eFailHDRFormatNotSupported, "frame generation does not take the swapchain's format" },
        { sl::DLSSGStatus::eFailCommonConstantsInvalid, "frame generation was given a camera it cannot use" },
        { sl::DLSSGStatus::eFailGetCurrentBackBufferIndexNotCalled, "frame generation did not follow the swapchain's images" },
    };
    sl::DLSSGState state{};
    sl::Result result;
    if (!g_ready || !frames_functions()) return 0;
    result = p_slDLSSGGetState(g_viewport, state, NULL);
    if (result != sl::Result::eOk) { fail("slDLSSGGetState failed", result); return 0; }
    if (shown) *shown = (int)state.numFramesActuallyPresented;
    if (most) *most = (int)state.numFramesToGenerateMax;
    if (least) *least = (int)state.minWidthOrHeight;
    if (state.status == sl::DLSSGStatus::eOk) return 1;
    for (size_t i = 0; i < sizeof(wrong) / sizeof(wrong[0]); i++) {
        if (((uint32_t)state.status & (uint32_t)wrong[i].status) == 0) continue;
        snprintf(g_error, sizeof(g_error), "%s (sl::DLSSGStatus %u)", wrong[i].words, (unsigned)state.status);
        return 0;
    }
    snprintf(g_error, sizeof(g_error), "frame generation stopped (sl::DLSSGStatus %u)", (unsigned)state.status);
    return 0;
}

extern "C" void ae3d_dlss_frames_release(void) {
    sl::DLSSGOptions options{};
    sl::Result released;
    if (!g_ready || !g_frames_loaded || !g_frames_made) return;
    if (p_slDLSSGSetOptions) p_slDLSSGSetOptions(g_viewport, options);
    released = p_slFreeResources(sl::kFeatureDLSS_G, g_viewport);
    if (released != sl::Result::eOk) fail("slFreeResources failed for frame generation", released);
    g_frames_made = false;
}

extern "C" void ae3d_dlss_shutdown(void) {
    if (!g_ready) return;
    ae3d_dlss_frames_release();
    ae3d_dlss_denoiser_release();
    if (g_evaluated) {
        sl::Result released = p_slFreeResources(sl::kFeatureDLSS, g_viewport);
        if (released != sl::Result::eOk) fail("slFreeResources failed", released);
        g_evaluated = false;
    }
    p_slShutdown();
    g_ready = 0;
    g_frame = NULL;
    p_slDLSSGetOptimalSettings = NULL;
    p_slDLSSSetOptions = NULL;
    p_slDLSSDGetOptimalSettings = NULL;
    p_slDLSSDSetOptions = NULL;
    g_denoiser_asked = false;
    p_slReflexGetState = NULL;
    p_slReflexSleep = NULL;
    p_slReflexSetOptions = NULL;
    p_slPCLSetMarker = NULL;
    p_slPCLGetState = NULL;
    g_latency_asked = false;
    p_slDLSSGSetOptions = NULL;
    p_slDLSSGGetState = NULL;
    g_frames_asked = false;
    g_frames_loaded = false;
}
