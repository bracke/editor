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

## Languages

The editor speaks the user's language (`LC_ALL`, `LC_MESSAGES`, `LANG`): its
window chrome, status bar, panels, prompts, command names and descriptions,
key names, `--help` and command-line errors. The English base catalogue is
`share/editor.catalog`; `share/locales/editor-<locale>.catalog` holds the
translations (Danish, German, Dutch, Finnish, French, Hebrew, Italian,
Norwegian Bokmål, Persian, Portuguese, Spanish, Swedish, Urdu, Yiddish and
Arabic -- machine-made and not yet reviewed) and, for the other locales, the
weekday and relative-day names from CLDR. A regional locale falls back to its
language and then to English. `Editor.Localization` is the facade over guikit's
`Guikit.Localization`. The core asks it for every message by key, with the
values (file names, symbols, counts, line numbers) as arguments, so a
message is translated whole where it is made and fitted to the screen as
translated; keybinding files keep the stable command names, and the tests
run in English. Code that recognizes a message it made compares its English
(`Editor.Localization.English_Of`) or a state, never translated text. File
contents, compiler and build output, language keywords, stable command names,
`--version` and tool/CI report lines are not translated. Right-to-left text is
laid out and joined (`Guikit.Bidi`) but the frame is not mirrored: chrome and
code share one cell grid, and code must not be mirrored.

The number formats and NFC normalization the editor reads come from the i18n
crate's data, bundled into `share/i18n` by a post-build action
(`tools/i18n_bundle`). `tools/bin/message_catalog_check` checks the catalogues
with messages' `catalog_check`; `tools/bin/release_check` and CI run it.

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
