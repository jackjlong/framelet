# Framelet

I built Framelet because I wanted my own screen recorder for my Mac. Most of the time I just want to show someone what I'm working on, talk through it and send them a link. I also want the actual video saved on my computer.

[Download Framelet for Mac](https://github.com/jackjlong/framelet/releases/download/v0.2.2/Framelet-macOS.zip) · [Install and build instructions](docs/INSTALL.md) · [Report an issue](https://github.com/jackjlong/framelet/issues)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dark.png">
  <img src="docs/framelet.png" width="400" alt="Framelet with a display picker, camera, microphone and Mac audio switches and a Start Recording button">
</picture>

## Install

Framelet requires macOS 15 or newer. The same download works on Apple silicon and Intel Macs.

1. [Download Framelet for Mac](https://github.com/jackjlong/framelet/releases/download/v0.2.2/Framelet-macOS.zip).
2. Double-click the ZIP and drag Framelet into Applications.
3. Open Framelet, select **Choose with macOS…** and click **Start Recording**. Select a display in the system picker and confirm sharing. This authorizes local capture. Nothing is uploaded.

This preview hasn't been notarized by Apple. If macOS blocks it, [build it from source](docs/INSTALL.md#build-from-source).

## Record and stop

Select a display and choose **30 fps** for everyday walkthroughs or **60 fps** for smoother scrolling and motion. The setting is a maximum. Actual frame rate depends on the display, activity and available resources.

Turn on **Camera** for the draggable webcam bubble, **Microphone** for your voice and **Mac Audio** for sound from apps. Everything visible on the selected display, including notifications, can appear in the video.

Click **Start Recording** or press **Control–Shift–R**. Recording begins after a three-second countdown.

**To stop, click the floating Stop button at the bottom left or press Control–Shift–R again.** The menu bar also has a Stop timer. The global shortcut works while Framelet is running, even in another app. Change it or turn it off under **Global start / stop**. With Framelet focused, **⌘R** also works.

Use **Choose with macOS…** if the screen recording switch is on but access keeps failing. In picker mode, the floating Stop button can appear in the recording. With persistent screen access, select a named display to let Framelet exclude the controls when possible.

Play the MP4 from Framelet or click **Open Folder** to find it in `~/Movies/Framelet`.

## How I share a video

When I click **Copy Link**, Framelet uploads a separate copy to my iCloud Drive and asks iCloud for a temporary link. Anyone with the link can open it. Each copy uses iCloud storage until I delete it from the Framelet folder in iCloud Drive.

I can also just send the MP4. I don't need iCloud to record or save anything locally.

## What I've tested

I tested the macOS picker on Apple silicon and checked that the saved MP4 decoded with both video and stereo audio. I still need to check each audio source separately, test a link on another device and run the Intel build on an Intel Mac.

I released Framelet under the [MIT license](LICENSE).
