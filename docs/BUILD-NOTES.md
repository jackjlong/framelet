# What I learned building Framelet

The most useful question I asked was what I wanted to do with the video once I finished recording. I wanted the MP4 on my Mac every time. Sometimes I also wanted a link. That one decision let me get a working recorder without building accounts, a server or a video hosting site.

## What made it quick

I picked one Mac and one job. Select a display, talk through something on screen, stop and play the file back. I used SwiftUI for the controls, AppKit for the floating windows, ScreenCaptureKit for the MP4 and AVFoundation for the webcam. Once I had a local video, I could work on sharing separately.

I'd start the same way on another app. Write down the shortest thing I actually want to do, build that all the way through and look at what comes out of it.

## Where I lost time

I had a test that clicked the Stop button successfully. Then I tried using the app and couldn't find the button while I was recording. The test told me the button worked once I found it. It didn't tell me whether I could get to it from another app.

The next two failures looked similar. In one screenshot, macOS denied screen access. In another, Framelet already had access and stopped because it couldn't find its own floating window. I should have checked the exact error and the installed build before changing permissions again.

The system picker got me a real file. I checked that the video and audio tracks decoded. Then I noticed the Stop button in the video. That was a good reminder to watch the output too.

## The test I'll repeat

1. Install the actual release ZIP. Start once with the macOS picker and once with a named display if access is available.
2. Record ten seconds. Scroll a page, move the webcam bubble, speak and play a sound. Use headphones so the mic doesn't pick up the speakers.
3. Switch apps. Stop with the shortcut. Repeat with the menu bar timer and the Dock icon.
4. Watch the beginning and end of each file. Check that the bubble is there, the floating Stop button is gone and the app window stays out of the last frame.
5. Check the microphone and Mac audio separately with one enabled at a time. A stereo track alone can't tell me which source worked.
6. Try a non-sensitive clip in a private browser window before relying on a share link.

For my next project, I'll keep the fast first build. I'll also test the first thing a real person does after installing it, especially if it involves permissions.
