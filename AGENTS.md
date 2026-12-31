# Agent instructions

This repository enforces GNAT 15 through Alire with `gnat_native = "=15.2.1"`
in every active manifest. Do not run plain system GNAT, GPRBuild, GNATprove,
GNATdoc, or related `gnat*` tools from `PATH`.

Use Alire-selected tools:

```sh
alr exec -- gnatls --version
alr build
cd tests && alr build
alr exec -- gprbuild -P tools/editor_tools.gpr
```

The compiler version command must report `GNATLS 15.x`.

## Ada automation

Use Ada 2022 for automation, including builds, tests, fixture generators,
benchmarks, release checks and CI helpers. Do not create, generate, restore
or run scripts. This includes temporary wrappers and inline interpreter
commands. Use the existing compiled tools and pass arguments directly.
If a tool is missing, implement it in Ada and document how to build and
test it. Keep test inputs as data and use compiled helpers for executable
fixtures.
