# CrateScanner

An iOS app that scans large machinery with the iPhone/iPad LiDAR sensor,
measures it, and exports a to-scale 3D file so a logistics client can build
custom crates (and foam inserts) for it.

> **Status: MVP / client demo.** No backend yet. The flow is
> scan → view the 3D capture → read dimensions → export an STL/OBJ/USDZ file.

---

## Why ARKit LiDAR (and not ObjectCapture)

The obvious-looking choice, Apple's `ObjectCaptureSession`, is a **photogrammetry**
pipeline built to produce photorealistic 3D *assets* of small hero objects. It's
the wrong tool for **measuring large machinery**:

- Tuned for small/medium objects on a surface; large machines strain it.
- No custom live point-cloud UI — you get Apple's fixed capture flow.
- Requires a heavy post-capture processing step before any mesh exists.

Instead we use **ARKit world tracking with `sceneReconstruction = .mesh`**:

- **Real-time LiDAR mesh** — coverage fills in live; gaps are visible.
- **Instant dimensions** — we compute the bounding box on-device, no processing wait.
- **Built for large objects.**
- **Direct mesh export** (STL/OBJ/USDZ) for reproduction and foam CNC.

## What it does

1. **Scan** — live camera + LiDAR mesh overlay; on-screen guidance ("Move slower",
   "Needs more light") driven by ARKit tracking state + light estimate.
2. **Place box** — drop a "ghost crate" box and drag it around the machine to
   isolate it from the floor/walls.
3. **Fit** — the box snaps to the tight bounding box of the LiDAR points inside
   it → live **decimal-inch** L × W × H, plus crate size (+2"/side, adjustable).
4. **Capture** — freezes the mesh (cropped to the box) and the dimensions.
5. **Review + export** — orbit the captured 3D mesh, then export a to-scale
   **STL / OBJ / USDZ** via the share sheet.

## Known limitations (by design, for the MVP)

These are deliberate trade-offs we agreed to validate rather than pre-solve:

- **Accuracy.** Raw LiDAR is ~1–3 cm in practice and drifts over a walk-around;
  bare-metal/glossy surfaces scatter the beam. The client's **±0.25"** target is
  aspirational — **measure it against a known reference before promising it.**
- **Coverage.** We capture the *outer* surface. Undersides / occluded faces and
  the ground-contact face are not captured.
- **Mesh, not parametric CAD.** Export is a triangle mesh (great for CNC foam /
  reference), **not** an editable STEP/SolidWorks part. Mesh→parametric is a
  separate desktop reverse-engineering step.
- **Export units.** Coordinates are baked to **inches** so the file matches the
  on-screen numbers. Change `metersToUnit` in `MeshExporter` if the client's CAM
  expects mm/meters. (A USDZ in inches looks oversized in AR Quick Look.)

## Roadmap (post-MVP)

- Plane-fitting (RANSAC) instead of naive min/max AABB → outlier rejection, tighter accuracy.
- 2D cross-section (DXF) export for layered foam.
- Backend: POST dimensions to the Node.js API (`MeasurementResult` is already `Codable`).
- Scan-quality / coverage gate before reporting a number.

---

## Project layout

```
CrateScanner/
├── App/
│   └── CrateScannerApp.swift      # @main; gates on LiDAR support
├── Model/
│   ├── MeasurementResult.swift    # dims + inch formatting + crate padding math
│   ├── AABB.swift                 # axis-aligned bounding box + point-cloud fit
│   ├── CapturedMesh.swift         # framework-free mesh: append / crop / scale
│   └── ScanFeedback.swift         # typed guidance messages + severity tint
├── Support/
│   ├── LiDARAvailability.swift    # device capability check
│   └── MeshExporter.swift         # ModelIO → STL / OBJ / USDZ
├── ViewModel/
│   └── ScanViewModel.swift        # ARSession, mesh ingest, fit, capture, export
├── View/
│   ├── ScanView.swift             # main place → fit → capture flow
│   ├── ARViewContainer.swift      # RealityKit ARView bridge + box-drag gesture
│   ├── GhostBoxEntity.swift       # translucent ghost crate + wireframe edges
│   ├── ResultReviewView.swift     # orbit mesh + dims + export
│   ├── MeshSceneView.swift        # SceneKit orbit renderer
│   ├── ShareSheet.swift           # UIActivityViewController wrapper
│   └── UnsupportedDeviceView.swift
└── Info.plist                     # NSCameraUsageDescription (required)
```

The `Model/`, `Support/MeshExporter`, and math are pure Swift — testable off-device.

## Requirements

- **Xcode 15+** on **macOS** (required to build any iOS app).
- A **LiDAR device** to run on: iPhone 12 Pro or later, or iPad Pro (2020+).
  There is **no Simulator support** — AR/LiDAR only runs on real hardware.
- iOS 17+ deployment target.

## Setup

1. In Xcode: **File ▸ New ▸ Project ▸ iOS App** (SwiftUI, Swift). Name it `CrateScanner`.
2. Delete the template `ContentView.swift` / `App.swift` and **drag the
   `CrateScanner/` source folders into the project** ("Copy items if needed").
3. **Camera permission (required or the app crashes):** either
   - use the included `Info.plist`, or
   - target ▸ **Info** tab ▸ add **Privacy - Camera Usage Description**.
4. Set the **deployment target to iOS 17**.
5. Plug in a LiDAR device, select it as the run destination, and **⌘R**.
   - A **free Apple ID** works for on-device testing (re-sign every 7 days).

## Building without your own Mac

You can develop on Windows and build on a group member's Mac:

- Code lives in git; edit on any OS.
- Whoever has the Mac + a LiDAR device builds and runs directly (~30s iterate loop).
- Bring your own LiDAR iPhone to that Mac to install and test.
- No paid Apple Developer account needed for local device testing.
