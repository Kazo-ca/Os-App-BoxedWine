> [Version française](../fr/boxedwine.md)

# BoxedWine (work item 13, milestone 0)

BoxedWine (`ca.kazo.boxedwine`, decision 222 A) is the Kazo OS app that opens Windows and DOS
programs. It is the interface of [Os-x86](https://github.com/Kazo-ca/Os-x86), the Feature
`ca.kazo.x86` that runs them (decisions 40 and 49 A: "Os-x86 renders, BoxedWine shows"). Os-x86
registers no file association (64): BoxedWine receives the files, and Os-x86 decides the virtual
machine, the prefix and the permissions (193 A).

This page describes what work item 13 delivers (line 13 of the milestone 0 execution plan), what is
verified and what is not.

## What is delivered

| Piece | Where | Role |
|---|---|---|
| Kazo app `ca.kazo.boxedwine` | `src/BoxedWine/` | window, associations, launch, console, tutorial |
| `BoxedWine.Lib` (`IBwLib`, `BwLib`) | `src/BoxedWine.Lib/` | client-side Wine logic: what a file is, what can run, launch through `Ix86`; depends on `Ix86` only |
| Contracts of Os-x86 | submodule `external/Os-x86` | `OsX86.Interface` (`Ix86`), a project reference while Os-x86 publishes no package (question 320) |
| Kazo OS 3.6.1 | submodule `external/KazoOs` | SDK version, Debug (sources) and Release (packages) profiles of the `kazoos-solution` layout |

### The manifest

- Kind `Window`, not single instance (184 A: one window per launch).
- **Required dependency** `ca.kazo.x86` from 0.1.0 (ADR 0248 of Kazo): installing BoxedWine installs
  Os-x86 with one consent; without Os-x86 the catalog leaves BoxedWine out
  (`catalog.dependency.missing`); removing Os-x86 disables BoxedWine.
- **Associations** (`FileHandlers`, media types of ADR 0251 §3):

  | Extensions | Media type | Actions |
  |---|---|---|
  | `.exe` | `application/vnd.microsoft.portable-executable` | `open`, `execute` |
  | `.bat`, `.cmd` | `application/x-bat` | `open`, `execute` |
  | `.msi` | `application/x-msi` | `open`, `execute` |
  | `.com` | `application/x-dosexec` | `open` |

  `open` serves the double-click, "Open with" and `xdg-open`. `execute` is the action of ADR 0251
  (253 A): a path typed in the shell. Kazo 3.6.1 does not read it yet; it takes effect with the route
  of the shell. A pure DOS program typed in the shell goes to the `x86` command, hence `.com`
  without `execute`; on a double-click it comes to BoxedWine.
- **Permissions**: `filesystem.user-home.read` (read the program), `dialogs.file-open` ("Open a
  program…"), `filesystem.private.read` and `.write` (the tutorial setting), `x86.programs.launch`
  (a normal permission declared by Os-x86, required by `Ix86.RunProgramAsync`, ADR 0246).
- **Setting** `tutorial-seen` (boolean, user scope) in `~/.config/ca.kazo.boxedwine/settings.config`.

### The launch

1. Kazo opens BoxedWine with the path of the file as its first argument (double-click, "Open with",
   `xdg-open ./setup.exe`); the following arguments go to the program.
2. BoxedWine reads the file through the app's file system gateway (Kazo checks the permission),
   refusing more than 256 MiB, what Os-x86 copies into a prefix.
3. `IBwLib.InspectAsync` asks Os-x86 the type of the program (`Ix86.DetectProgramAsync`, 4 KiB of
   header; header first, extension next, a contradiction refused: 162 A) and classifies it with the
   rules of `x86 run`.
4. A program that can run (32-bit i386 console PE, .NET included, or a batch file) is launched by
   `IBwLib.LaunchAsync`, so `Ix86.RunProgramAsync`, obtained with
   `KazoFeatures.GetServiceAsync<Ix86>()` at each call (ADR 0262). BoxedWine names neither the VM
   nor the prefix: Os-x86 chooses them for the calling user, makes the `windows` VM when needed,
   starts it, downloads the image the first time.
5. The console of the program shows in the window: output relayed as text (the escape sequences of
   the console of Wine are read, never interpreted as markup), a typed line sent with a carriage
   return, a Ctrl+C button (216 A), the exit code shown at the end (110). **Closing the window closes
   the console, which ends the program** (147) and releases the VM (166 A).

What cannot run yet is refused **before** Os-x86 starts anything, with a message that says what the
file is and what will come: windowed program, `.msi` installer and 16-bit program (display in
milestone 3), DOS program (`x86 run` in the Terminal until BoxedWine shows DOS, 164 A), Linux
program (`x86 shell`), 64-bit (never: v86 is 32-bit), DLL, another processor, unknown file or
content that contradicts its extension. Os-x86 has the last word: a refusal of its own
(`program-not-supported`, memory budget, permission removed, image missing) is shown as is, with
its code.

### The tutorial (decision 71: required)

At the first launch of each user the tutorial opens **before** the program asked for, which waits
until it is closed. Three pages: what BoxedWine is (programs run in a VM of Os-x86, not in Kazo), how
to launch a program (double-click, "Open with", `xdg-open`, the console, Ctrl+C, closing ends it,
first download), and **how to add one's programs oneself**: no automatic detection; the "Add an
application to Kazo OS" menu (executable or `.lnk`, Start menu entry required, desktop shortcut
optional, D57) comes with milestone 1. The "Tutorial" button opens it again. When the setting cannot
be read or written, the tutorial shows again at the next launch; nothing else is lost.

## `IBwLib`

| Member | Role |
|---|---|
| `FileTypes` (and `BwLib.HandledFileTypes`) | the five extensions, their media type, the `execute` action |
| `InspectAsync(name, header)` → `BwProgram` | detection by Os-x86 and `BwSupport` (what can run now) |
| `LaunchAsync(BwLaunch)` → `IVmConsole` | launch through `Ix86.RunProgramAsync`, refusals as `BwException` (`x86-missing`, `not-runnable`, `too-large`) |
| `BwLib.Classify(ProgramDetection)` | the rules of `x86 run`, without a call |

`BwLib` takes a function that returns `Ix86` or null; in a Kazo app,
`ct => KazoFeatures.GetServiceAsync<Ix86>(ct)`. The public API is tracked in
`PublicAPI.Unshipped.txt`. Commands in a prefix, reading `.lnk` files and icons, and the library come
with milestone 1, when `Ix86` has "run in the prefix".

## Verified

- `dotnet build BoxedWine.slnx -c Release -warnaserror` and `-c Debug` (Kazo 3.6.1 from the sources
  of the submodule) without warnings; the generator of Kazo 3.6.1 accepts `x86.programs.launch`
  declared by `BoxedWineApp` (no workaround any more).
- `unit` tests (84): classification of programs, launch through a simulated `Ix86`, refusal before
  anything starts, Os-x86 missing, console (UTF-8 cut, carriage return, sequences of Wine, endless
  title, markup kept as text, bounds), session (output, exit code, console released when the program
  ends, line and Ctrl+C, window closed during the start, VM lost, failures of Os-x86), bounded read of
  the file, window (tutorial before the program, a second program closes the first, texts), **the
  shipped manifest read by the real catalog and file association resolver of Kazo 3.6.1** (the five
  extensions go to BoxedWine, the only candidate; BoxedWine left out without Os-x86). Line coverage:
  81.6 % (BoxedWine.Lib 100 %).
- **End-to-end run in Kazo 3.6.1** (Release dev host with the Os-x86 Feature of `j0/base`, still on
  Kazo 3.5.2 before Kazo-ca/Os-x86#21, Chrome,
  new guest session, Kazo in French), **required dependency**, Wine pack 0.1.0 rebuilt from the
  `j0/base` of Os-x86 with the agent of protocol 3:
  - BoxedWine launches from the menu (Kazo 3.5.2 refused it: "Required dependency 'ca.kazo.x86' is
    missing"); tutorial at the first launch;
  - double-click on `setup.exe` (the rebuilt `osx86-hello.exe`) in the File Explorer → BoxedWine,
    tutorial, then Os-x86 makes the `windows` VM, downloads the pack, starts Wine: the window shows
    `osx86-hello windows=C:\windows user=osx86-default args=0`, code 7 (about 70 s, download included);
  - `boxedwine /home/guest/setup.exe --wait` in the Terminal → "osx86-hello waiting", then **the Ctrl+C
    button stops the program, code 58** (`STATUS_CONTROL_C_EXIT`, as with `x86 run`); with the window
    closed, the Terminal returns 0;
  - `./setup.exe` → "Permission denied", 126 (no route of the shell, see below);
  - with every window closed, `x86 vm list` shows the `windows` VM stopped.
- Earlier run (Kazo 3.5.2, pack of work item 10, dependency made optional for the run): `xdg-open` in
  the Terminal opens BoxedWine, `xdg-mime query filetype` returns
  `application/vnd.microsoft.portable-executable`, arguments pass and a typed line reaches the program
  (the first line after "reading" was lost, a known limit of Os-x86).

## Not verified, and limits

- **The route of the shell**: `./setup.exe` typed in the Terminal does not reach BoxedWine yet. Kazo
  3.6.1 does not ship the code of ADR 0251: the shell refuses the file ("Permission denied", 126, or
  "cannot execute binary file" with the execute bit). BoxedWine already declares the `execute`
  action; the demonstration "`./setup.exe` in the terminal reaches BoxedWine" waits for that version
  of Kazo. Meanwhile: `xdg-open ./setup.exe` in the Terminal, or a double-click.
- **Wine pack of the run**: rebuilt from the `slim` step (agent, init and `prefix-admin` up to date), on
  the Docker images and kernel (`linux-virt 6.18.64-r0`) of an earlier build, because the linux-base
  recipe no longer built (Alpine packages removed). Os-x86 has fixed it since (Kazo-ca/Os-x86#21:
  `linux-virt 6.18.66-r0`, `busybox 1.37.0-r32`); the run is not redone with a pack built from scratch
  on these versions.
- **`boxedwine setup.exe`** (163 A): the Terminal waits for the window to close, but the console is in
  the window, not in the Terminal (question 325); the code returned to the shell is the window's (0, 1
  or 130), not the program's (limit of ADR 0251 §2, 110).
- **Line-mode console**: no VT emulator (question 322); full-screen programs do not show correctly.
- **Only console programs run** in milestone 0 (`Ix86.RunProgramAsync`); the rest is refused with its
  message.
- Firefox, Safari and mobile are not tried; the host of the run is `src/BoxedWine.Os`
  ([Try BoxedWine](try.md)); the automated run comes later (issue
  [#4](https://github.com/Kazo-ca/Os-App-BoxedWine/issues/4)).
