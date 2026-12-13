## Toolchain

This repository enforces GNAT 15 through Alire. Active manifests must pin
`gnat_native = "=15.2.1"`, and Ada builds, tests, documentation checks, and
release tooling must run compiler tools through `alr exec -- ...`. Do not use a
plain system `gprbuild`, `gnatls`, `gnatmake`, `gnatdoc`, or `gnatprove` from
`PATH`.

Recommended checks:

```sh
alr exec -- gnatls --version
alr build
cd tests && alr build
alr exec -- gprbuild -P tools/editor_tools.gpr
```

## Ada release tools

Release and validation tooling is implemented as Ada programs in `tools/` and
built through `tools/editor_tools.gpr`. Shell and Python release wrappers are
not part of the shipped tool surface; use the corresponding `tools/bin/*`
commands after building the tool project. Release evidence reports use bounded
merged stdout/stderr capture through the shared Ada helpers.
The language-analysis release guard is `tools/bin/language_validation_check`.

The AUnit tests are split into explicit slices. During normal development, run
only the slice that matches the changed surface, for example
`tools/bin/unit_tests editor-core`, `tools/bin/unit_tests editor-ui`,
`tools/bin/unit_tests project-workspace`, `tools/bin/unit_tests build-tools`,
`tools/bin/unit_tests ada-language`, or `tools/bin/unit_tests text`. The full
`tools/bin/unit_tests all` aggregate is reserved for release validation through
`All_Suites`.

The graphical runtime smoke gate is bounded inside the runtime: `tools/bin/runtime_smoke`
passes `--runtime-smoke-max-seconds` to `bin/editor` instead of relying on an
external timeout utility.

Build process-control platform scope is documented in
`docs/release/BUILD_PROCESS_PLATFORM_SUPPORT.md`.

Testing policy and slice selection are documented in `docs/testing.md`.
Use `tools/bin/test_commands_for <changed-path>...` to choose the relevant
development unit-test slices and focused smoke gates. Historical pass notes are
archived under `docs/archive/`; current release gates are documented in
`docs/release/RELEASE_CHECKLIST.md`. Editor workflow contracts for status
surfaces, pending transitions, render packets, focused smokes, and test
selection are documented in `docs/editor_workflow_contracts.md`.

## Install

CI builds the editor for Linux, Windows and macOS (Intel) on every push to
`main`: a plain archive, a `.deb` and an `.rpm`, a Windows setup program and a
macOS `.dmg`, downloadable from the CI run's Artifacts. A `v*` tag matching
`alire.toml`'s version publishes them as a GitHub release.
[`packaging/INSTALL.md`](packaging/INSTALL.md) says what each system needs,
why the Linux packages leave `/usr/bin/editor` (the system's `editor`
alternative) alone, and where the editor writes its error log.

The packages are made by `tools/packaging`, an Alire crate of its own
(`alr -C tools/packaging build`): `package_installers` builds the installers
with project_tools, and `make_icons` draws `packaging/windows/editor.ico` and
`packaging/macos/editor.icns` from `share/icons/hicolor/scalable/apps/editor.svg`.
After changing the drawing, run `tools/packaging/bin/make_icons` from the
repository root: `tools/bin/release_check` and CI fail while the icons differ
from it.
