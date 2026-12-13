# Build process platform support

The real build runner does not control processes itself. It runs the build
through `Hostkit.Process.Run_Captured`, and `build.cancel` asks a published
process to stop through `Hostkit.Process.Request_Stop`. Hostkit links one body
per host, and names it:

```text
POSIX/fork-exec-waitpid-kill             (Linux, macOS)
Windows/CreateProcess-TerminateProcess   (Windows)
```

On POSIX the build is started with `fork` and `execvp`, its stdout and stderr go
to separate capture files, and a deadline or a cancellation ends it with
`SIGTERM` and then `SIGKILL`. On Windows it is started with `CreateProcessW`,
and a deadline or a cancellation ends it with `TerminateProcess`.

The editor names the backend in its own terms, in
`Editor.External_Producers.Build_Types` and
`Editor.External_Producers.Execution_Policy`:

```text
Native_Process_Control_POSIX
Native_Process_Control_Windows
Current_Native_Process_Control_Backend
Native_Process_Control_Backend_Label
Native_Process_Control_Is_POSIX
Native_Process_Control_Platform_Audit_Passes
```

`Current_Native_Process_Control_Backend` asks `Hostkit.Host.Current` which host
this is; it does not parse the backend label. `Native_Process_Control_Backend_Label`
is `hostkit/` followed by hostkit's own label for the body it linked.

CI builds the editor and runs the AUnit suite on Linux, macOS and Windows. The
real-process cancellation integration test spawns `/bin/sleep` and cancels it;
it runs only where `Native_Process_Control_Is_POSIX` holds, and skips on Windows.
