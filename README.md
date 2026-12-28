# BoardScan

An iPhone app that makes 3D scans of computer motherboards. It combines camera photos with LiDAR depth using Apple's Object Capture.

## Download

- [**BoardScan.ipa (latest build)**](https://github.com/RashestLynx/BoardScan/releases/latest/download/BoardScan.ipa)
- [Source code (zip)](https://github.com/RashestLynx/BoardScan/archive/refs/heads/main.zip)
- [Sideloadly](https://sideloadly.io)

## Requirements

- A Pro model iPhone with LiDAR, running iOS 17 or later
- A Windows PC or Mac with Sideloadly
- An Apple ID

## Install

1. Download `BoardScan.ipa` on your computer.
2. Connect your iPhone, drag the file into Sideloadly, sign in with your Apple ID and press Start.
3. On the iPhone, trust your profile under Settings > General > VPN & Device Management.
4. Turn on Developer Mode under Settings > Privacy & Security.

With a free Apple ID the app expires after 7 days. Sideload it again to renew it.

## Scan a board

1. Put the board on newspaper or another busy pattern, under soft, bright light.
2. Tap **New scan**, **Find board**, then **Start capturing**.
3. Move slowly around the board. Do a second pass from a different height.
4. After at least 20 photos, tap **Finish and build** and keep the app open.
5. Tap **View 3D model** to look at it.

Photos and the model (`board.usdz`) are saved in Files > On My iPhone > BoardScan.

## What is in this repo

- `Sources/BoardScanApp.swift`: the whole app
- `project.yml`: the Xcode project, made with XcodeGen
- `.github/workflows/build.yml`: builds the `.ipa` on GitHub, so no Mac is needed

## Limits

- The model is built on the phone at moderate detail.
- Shiny solder, bare metal and thin pins may look rough.
- Do not rely on the model for precise measurements.
