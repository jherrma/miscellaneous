return {
    cmd = { "zls" },
    filetypes = { "zig", "zon" },
    root_markers = { "build.zig", "build.zig.zon", ".git" },
    settings = {
        zls = {
            enable_build_on_save = true,
            -- Let ZLS surface compile errors from the build system, not just parse errors.
            build_on_save_step = "install",
        },
    },
}
