> [Version française](../fr/essayer.md)

# Try BoxedWine

The development host `src/BoxedWine.Os` (question 327 A) is a complete Kazo OS 3.6.1 in the browser,
with the Os-x86 Feature (`ca.kazo.x86`, submodule `external/Os-x86`), BoxedWine and the base apps of
Kazo. It serves the images of Os-x86 built locally. It is the host of the end-to-end runs described in
[BoxedWine in milestone 0](boxedwine.md).

It is not in the solution and builds in **Release** only: in Debug, BoxedWine and Os-x86 would each
build Kazo OS from the sources of their own submodule, two copies of the same projects in one host. A
Debug build stops with a message that says so. CI builds it in Release, without images, so that it
keeps compiling.

## Prerequisites

- The .NET SDK of `global.json`, and a clone with its submodules:
  `git clone --recurse-submodules https://github.com/Kazo-ca/Os-App-BoxedWine.git`.
- To build the images: Docker (`linux/386` containers) and Python 3.14, run with `-I`.
- A recent Chromium browser (OPFS, Web Workers).

## 1. Build the images of Os-x86

The recipes are those of Os-x86, in the submodule (see `docs/en/images.md` of Os-x86):

```text
cd external/Os-x86
python -I images/agent/build-agent.py
python -I images/linux-base/build-linux-base.py
python -I images/wine/build-wine.py
```

They write `images/build/wine/pack/` (the Wine pack, about 350 MiB in chunks of 32 MiB) and
`images/build/wine/osx86-hello.exe`, the console test program. These folders are ignored by git.
Expect about 2.5 GB of Docker images and room for the build.

The host serves every pack found in `external/Os-x86/images/build/<image>/pack/`. To take them from
elsewhere: `-p:BoxedWineDevPacksRoot=<folder that holds images/build>`; to serve none:
`-p:BoxedWineDevImages=false`.

## 2. Run the host

```text
dotnet run -c Release --project src/BoxedWine.Os --urls http://localhost:5290
```

Open `http://localhost:5290`, then choose "Start as a Guest" (no account to create).

## 3. Launch a Windows program

1. In the File Explorer, **Import** `osx86-hello.exe` (from `images/build/wine/`) into the home folder.
2. **Double-click** the file: BoxedWine opens, with the tutorial at the first launch. Then Os-x86 makes
   the `windows` VM, downloads the pack the first time and starts Wine. The window shows
   `osx86-hello windows=C:\windows user=osx86-default args=0`, then "ended with code 7". Count a
   minute the first time.
3. In the Terminal:
   - `boxedwine /home/guest/osx86-hello.exe --wait`, then the window's **Ctrl+C** button: the program
     stops with code 58;
   - `boxedwine /home/guest/osx86-hello.exe --read`: a line typed in the window reaches the program;
   - `xdg-open ./osx86-hello.exe` opens BoxedWine too;
   - `./osx86-hello.exe` returns 126 until Kazo has the route of the shell (ADR 0251);
   - `x86 vm list`: the `windows` VM stops when every BoxedWine window is closed.

## Good to know

- **On Windows**, the build rewrites the generated manifests of Os-x86 with LF:
  `git -C external/Os-x86 status` shows them modified, line endings only, and
  `.github/scripts/check-os-x86-submodule.sh` then refuses the submodule.
  `git -C external/Os-x86 checkout -- src/OsX86.Feature` restores them.
- **Start from scratch**: clear the data of the site `localhost:5290` in the browser (OPFS and
  IndexedDB); the tutorial, the VMs and the downloaded pack go with it.
- **Network**: the VMs go out through the test relay of Os-x86, which only answers `203.0.113.9:80`
  (no real access to the Internet).
- **Automated run**: it comes later (question 329 A, issue
  [#4](https://github.com/Kazo-ca/Os-App-BoxedWine/issues/4)).
