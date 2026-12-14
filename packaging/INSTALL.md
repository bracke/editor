# Installing the editor

The editor is one program, `editor`, which opens a window. Start it with a
project folder to open that folder (`editor ~/Projects/hello`), or with
none and open one from inside.

Each build offers installers as well as plain archives:

- **Linux:** `bracke-editor-VERSION-linux-x86_64.deb` (Debian, Ubuntu) or
  `.rpm` (Fedora, openSUSE). Install it with your package manager, e.g.
  `sudo apt install ./bracke-editor-VERSION-linux-x86_64.deb`, and remove it
  with `sudo apt remove bracke-editor`: the package is called `bracke-editor`
  because `editor` is a name Debian's text editors (nano, vim) answer to as a
  group. It pulls in GLFW and
  the Vulkan loader, puts the program in `/opt/editor`, and adds Editor to
  the applications menu. It does **not** put `editor` on your PATH:
  `/usr/bin/editor` belongs to the system's default text editor (the
  `editor` alternative on Debian and Ubuntu), which the package leaves
  alone. From a terminal, run `/opt/editor/bin/editor`, or add an alias.
- **Windows:** `editor-VERSION-windows-x86_64-setup.exe` installs it, for you
  alone or for everyone, with a Start menu entry and an uninstaller.
- **macOS:** `editor-VERSION-macos-arm64.dmg` (Apple silicon) or
  `macos-x86_64.dmg` (Intel). Drag Editor to Applications. It carries every
  library it needs, so Homebrew is not required.

None of them is signed by a paid certificate, so Windows and macOS ask once
before running a downloaded copy: on Windows choose "More info", then "Run
anyway"; on macOS open it, then choose "Open Anyway" under System Settings,
Privacy & Security.

The rest of this file is about the plain archive, which this file comes in:

- `bin/editor` (`editor.exe` on Windows): the program.
- `share/`: the editor's shaders (`share/editor/shaders`) and its icon. Keep
  it next to `bin/`: the program looks for `share/` one level above its own
  folder.

Unpack the archive anywhere and start `bin/editor`.

The editor draws with Vulkan, so it needs a Vulkan driver for your graphics
card, and a monospace font: DejaVu Sans Mono, Noto Sans Mono or Liberation
Mono on Linux, Menlo on macOS, Consolas on Windows -- or any TrueType font
named by the `EDITOR_FONT_PATH` environment variable.

## Linux (x86_64)

Built on Ubuntu 24.04, so it needs glibc 2.39 or newer. Install GLFW, the
Vulkan loader and a font:

- Debian, Ubuntu: `sudo apt install libglfw3 libvulkan1 mesa-vulkan-drivers fonts-dejavu-core`
- Fedora: `sudo dnf install glfw vulkan-loader mesa-vulkan-drivers dejavu-sans-mono-fonts`
- Arch: `sudo pacman -S glfw vulkan-icd-loader ttf-dejavu` plus your card's
  Vulkan driver

## Windows (x86_64)

GLFW and the other DLLs it needs are in `bin\`. The Vulkan loader
(`vulkan-1.dll`) comes with the graphics driver from AMD, Intel or NVIDIA;
update the driver if the editor reports that Vulkan is missing.

## macOS (Apple silicon or Intel)

Install the libraries from Homebrew: `brew install glfw vulkan-loader molten-vk`.
The program is not signed by an Apple developer ID, so macOS blocks a
downloaded copy. Clear the quarantine flag once, in the unpacked folder:

    xattr -dr com.apple.quarantine .

The Apple silicon build needs Homebrew in `/opt/homebrew`, the Intel build in
`/usr/local`: their default places.

## When something goes wrong

Started from a menu, the editor has no terminal to report to. What goes
wrong -- no usable font, no Vulkan, a crash -- is written to a log file,
made only when there is something in it:

- Linux: `~/.local/state/editor/editor.log` (under `$XDG_STATE_HOME` when
  that is set)
- macOS: `~/Library/Logs/editor/editor.log`, also listed in Console.app
- Windows: `%LOCALAPPDATA%\editor\editor.log`

Past 1 MiB it is moved aside to `editor.old.log`.
