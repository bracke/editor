#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "runtime_glfw.h"

#ifdef __cplusplus
extern "C" {
#endif
int render_backend_validate_required_shader_assets(void);
#ifdef __cplusplus
}
#endif

/*  The command line's text -- the help, the usage line, what was wrong with an
 *  argument -- comes from the editor's message catalogue in the user's language
 *  (Editor_Cli, in Ada). The option names themselves are never translated.
 */
void editor_print_help(int to_standard_error);
void editor_print_argument_error(int kind, const char *value);

enum {
    ARGUMENT_MISSING_PROJECT = 1,
    ARGUMENT_PROJECT_TWICE = 2,
    ARGUMENT_INVALID_VALUE = 3,
    ARGUMENT_UNKNOWN = 4
};

static int argument_error(int kind, const char *value)
{
    editor_print_argument_error(kind, value);
    editor_print_help(1);
    return 2;
}

static int parse_int_suffix(const char *text, int *out_value)
{
    char *end = NULL;
    long parsed;

    if (!text || !*text || !out_value) {
        return 0;
    }

    parsed = strtol(text, &end, 10);
    if (!end || *end != '\0' || parsed < 1 || parsed > 1000000) {
        return 0;
    }

    *out_value = (int)parsed;
    return 1;
}

/*  Called from the Ada main, which is what owns elaboration now.
 *
 *  This used to be main(), calling adainit/adafinal itself. With a C main the binder
 *  has no Ada main to compute a closure from, so gprbuild binds every Ada unit of every
 *  withed project -- which dragged in df_vulkan's SPARK safety layer, whose generated
 *  wrappers call Vulkan extension entry points that libvulkan does not export. That is
 *  why the editor could not simply depend on df_vulkan, and hand-picked vk.ads out of
 *  its prefix instead. An Ada main gives the binder a closure, and the safety layer --
 *  which nothing withs -- stays out of the link.
 */
int editor_main(int argc, char **argv)
{
    RuntimeGlfwOptions options;
    int rc;
    int i;
    int check_shaders_only = 0;

    memset(&options, 0, sizeof options);
    options.smoke_max_frames = 0;
    options.smoke_atlas_min_nonzero_bytes = 32u;
    options.smoke_visual_min_rects = 1u;
    options.smoke_visual_min_glyphs = 1u;
    options.smoke_max_seconds = 30;

    for (i = 1; i < argc; ++i) {
        const char *arg = argv[i];

        if (strcmp(arg, "--runtime-check-shaders") == 0) {
            check_shaders_only = 1;
        } else if (strcmp(arg, "--project") == 0) {
            if (i + 1 >= argc || argv[i + 1][0] == '\0') {
                return argument_error(ARGUMENT_MISSING_PROJECT, "--project");
            }
            if (options.project_path) {
                return argument_error(ARGUMENT_PROJECT_TWICE, arg);
            }
            options.project_path = argv[++i];
        } else if (strncmp(arg, "--project=", 10) == 0) {
            if (arg[10] == '\0') {
                return argument_error(ARGUMENT_MISSING_PROJECT, "--project");
            }
            if (options.project_path) {
                return argument_error(ARGUMENT_PROJECT_TWICE, arg);
            }
            options.project_path = arg + 10;
        } else if (strcmp(arg, "--runtime-smoke") == 0) {
            options.smoke_mode = 1;
            if (options.smoke_max_frames <= 0) {
                options.smoke_max_frames = 3;
            }
        } else if (strncmp(arg, "--runtime-smoke-frames=", 23) == 0) {
            options.smoke_mode = 1;
            if (!parse_int_suffix(arg + 23, &options.smoke_max_frames)) {
                return argument_error(ARGUMENT_INVALID_VALUE, "--runtime-smoke-frames");
            }
        } else if (strcmp(arg, "--runtime-smoke-resize") == 0) {
            options.smoke_mode = 1;
            options.smoke_resize = 1;
            if (options.smoke_resize_count <= 0) {
                options.smoke_resize_count = 1;
            }
            if (options.smoke_max_frames <= 0) {
                options.smoke_max_frames = 4;
            }
        } else if (strcmp(arg, "--runtime-smoke-zero-framebuffer") == 0) {
            options.smoke_mode = 1;
            options.smoke_zero_framebuffer = 1;
            if (options.smoke_max_frames <= 0) {
                options.smoke_max_frames = 5;
            }
        } else if (strcmp(arg, "--runtime-smoke-visual-contract") == 0) {
            options.smoke_mode = 1;
            options.smoke_visual_contract = 1;
            if (options.smoke_max_frames <= 0) {
                options.smoke_max_frames = 5;
            }
        } else if (strncmp(arg, "--runtime-smoke-visual-min-rects=", 33) == 0) {
            int parsed_min = 0;
            options.smoke_mode = 1;
            options.smoke_visual_contract = 1;
            if (!parse_int_suffix(arg + 33, &parsed_min)) {
                return argument_error(ARGUMENT_INVALID_VALUE, "--runtime-smoke-visual-min-rects");
            }
            options.smoke_visual_min_rects = (unsigned)parsed_min;
        } else if (strncmp(arg, "--runtime-smoke-visual-min-glyphs=", 34) == 0) {
            int parsed_min = 0;
            options.smoke_mode = 1;
            options.smoke_visual_contract = 1;
            if (!parse_int_suffix(arg + 34, &parsed_min)) {
                return argument_error(ARGUMENT_INVALID_VALUE, "--runtime-smoke-visual-min-glyphs");
            }
            options.smoke_visual_min_glyphs = (unsigned)parsed_min;

        } else if (strncmp(arg, "--runtime-smoke-atlas-min-nonzero=", 34) == 0) {
            int parsed_min = 0;
            options.smoke_mode = 1;
            if (!parse_int_suffix(arg + 34, &parsed_min)) {
                return argument_error(ARGUMENT_INVALID_VALUE, "--runtime-smoke-atlas-min-nonzero");
            }
            options.smoke_atlas_min_nonzero_bytes = (unsigned)parsed_min;
        } else if (strncmp(arg, "--runtime-smoke-max-seconds=", 28) == 0) {
            options.smoke_mode = 1;
            if (!parse_int_suffix(arg + 28, &options.smoke_max_seconds)) {
                return argument_error(ARGUMENT_INVALID_VALUE, "--runtime-smoke-max-seconds");
            }
        } else if (strncmp(arg, "--runtime-smoke-resize-count=", 29) == 0) {
            options.smoke_mode = 1;
            options.smoke_resize = 1;
            if (!parse_int_suffix(arg + 29, &options.smoke_resize_count)) {
                return argument_error(ARGUMENT_INVALID_VALUE, "--runtime-smoke-resize-count");
            }
            if (options.smoke_max_frames <= options.smoke_resize_count + 1) {
                options.smoke_max_frames = options.smoke_resize_count + 3;
            }
        } else if (strcmp(arg, "--help") == 0 || strcmp(arg, "-h") == 0) {
            editor_print_help(0);
            return 0;
        } else if (arg[0] != '-') {
            if (options.project_path) {
                return argument_error(ARGUMENT_PROJECT_TWICE, arg);
            }
            options.project_path = arg;
        } else {
            return argument_error(ARGUMENT_UNKNOWN, arg);
        }
    }

    if (check_shaders_only) {
        int shader_check_rc;

        shader_check_rc = render_backend_validate_required_shader_assets() ? 0 : 1;
        return shader_check_rc;
    }

    rc = runtime_glfw_run_with_options(options.smoke_mode ? &options : NULL);

    return rc;
}
