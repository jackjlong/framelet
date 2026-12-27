# Install Framelet

Framelet runs on macOS 15 or newer.

## Download the app

1. Download [Framelet-macOS.zip](https://github.com/jackjlong/framelet/releases/download/v0.2.2/Framelet-macOS.zip) from the [release page](https://github.com/jackjlong/framelet/releases/tag/v0.2.2).
2. Double-click the ZIP in Finder. Quit any previous version of Framelet, then drag the app into Applications.
3. Open Framelet from Applications. This preview is signed locally and hasn't been notarized by Apple. If macOS blocks it, follow the source build instructions below.

To verify the download, run this in Terminal and compare the result with SHA256SUMS on the release page.

```sh
shasum -a 256 ~/Downloads/Framelet-macOS.zip
```

## Build from source

If the Command Line Tools aren't installed, run this first and wait for the installer to finish.

```sh
xcode-select --install
```

Then run these commands in Terminal.

```sh
git clone https://github.com/jackjlong/framelet.git
cd framelet
./build.sh
open Framelet.app
```

The build creates Framelet.app in the project folder for the Mac you're using. To install it, quit Framelet and drag the app into Applications.

## Test a recording

1. Select **Choose with macOS…**, enable the inputs you want and press **Control–Shift–R**. Choose a display in the macOS picker and confirm sharing. This grants access for the recording without requiring persistent screen access. Allow the microphone and camera if prompted. The floating Stop button can appear in picker recordings.
2. Put on headphones, play a sound, speak for a few seconds and move the camera bubble.
3. Click **Stop** at the bottom left or press **Control–Shift–R** again. If the shortcut is unavailable, choose another under **Global start / stop**. The menu bar timer also stops recording.
4. Play the MP4 from the recordings list. Check the picture and both audio sources.
5. To check sharing, use a non-sensitive clip. Click **Copy Link** and open the temporary URL in a private browser window. Anyone with that link can view the clip. If publishing fails, use Finder to share the iCloud copy or send the local MP4.

## How I package a release

From the project folder I run the smoke test and build the universal ZIP.

```sh
./test.sh
./package.sh
cd dist
shasum -a 256 -c SHA256SUMS
```

The smoke test checks display selection, filenames, layout, a Stop button click and a simulated shortcut event. It doesn't record the screen. I attach the ZIP and SHA256SUMS to the GitHub release for the matching tag.
