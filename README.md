# mlhack- — floating overlay build

This repository contains the C IL2CPP hook source and a UIKit floating overlay.

## Build

The GitHub Actions workflow builds an arm64 iOS dynamic library using the
Xcode/iPhoneOS SDK on a macOS runner. Run it from **Actions → Build hack.dylib
→ Run workflow**, or push a commit to `main`.

The output is uploaded as the `hack-dylib` artifact. Download it from the
successful workflow run.

## Included UI

- Draggable floating panel
- Minimize/expand control
- IL2CPP symbol readiness indicator
- Live patched-method count
- Log viewer

## Limitations

The current UI is a status/control panel only. The original method-pointer
replacements are applied once by the worker and are not reversible; this
version therefore does not expose switches that would falsely imply that the
hooks can be safely enabled or disabled at runtime.

This is an unsigned arm64 Mach-O dylib intended for a compatible injected
environment. Building successfully does not establish runtime compatibility
with a particular game or injection method.


Build workflow configured on main.
