# Framelet

I built Framelet because I wanted my own screen recorder for my Mac. Most of the time I just want to show someone what I'm working on, talk through it and send them a link. I also want the actual video saved on my computer.

[Download Framelet for Mac](https://github.com/jackjlong/framelet/releases/download/v0.1.0/Framelet-macOS.zip) · [Install and build instructions](docs/INSTALL.md) · [Report an issue](https://github.com/jackjlong/framelet/issues)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dark.png">
  <img src="docs/framelet.png" width="400" alt="Framelet with a display picker, camera, microphone and Mac audio switches and a Start Recording button">
</picture>

## How I install it

I download the ZIP, double-click it, drag Framelet into Applications and open it from there. It runs on macOS 15 or newer. I included both Apple silicon and Intel in the same download.

This is my first preview. I haven't notarized it with Apple, so macOS may block it from opening. I included [the steps to build it locally](docs/INSTALL.md#how-i-build-it-from-source) if that happens.

## How I use it

1. I pick the display I want to record. Framelet captures the entire display, including notifications.
2. I turn on **Camera** for the webcam bubble, **Microphone** for my voice and **Mac Audio** for anything playing on my Mac. I can use any combination of the three.
3. I press **⌘R** or click **Start Recording**. After the three-second countdown I can drag the camera bubble wherever I want it.
4. I click **Stop** in the menu bar. I can play the MP4 from Framelet or find it in `~/Movies/Framelet`.

## How I share a video

When I click **Copy Link**, Framelet uploads a separate copy to my iCloud Drive and asks iCloud for a temporary link. Anyone with the link can open it. Each copy uses iCloud storage until I delete it from the Framelet folder in iCloud Drive.

I can also just send the MP4. I don't need iCloud to record or save anything locally.

## What I've tested

I've checked the build, the window in light and dark mode, and the basic recording controls. I still need to verify a full recording with the camera and both audio sources, test a link on another device and run the Intel build on an Intel Mac.

I released Framelet under the [MIT license](LICENSE).
