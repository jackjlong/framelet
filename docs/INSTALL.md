# How I install Framelet

I use macOS 15 or newer. I can install the app directly or build it with Apple's Command Line Tools.

## From the release

1. I download [Framelet-macOS.zip](https://github.com/jackjlong/framelet/releases/download/v0.1.0/Framelet-macOS.zip) from the [release page](https://github.com/jackjlong/framelet/releases/tag/v0.1.0).
2. I double-click the ZIP in Finder and drag Framelet into Applications.
3. I open Framelet from Applications. This preview is signed locally and hasn't been notarized by Apple. If macOS blocks it, I can build it from source below.

To check the download, I run this in Terminal and compare the result with SHA256SUMS on the release page.

```sh
shasum -a 256 ~/Downloads/Framelet-macOS.zip
```

## How I build it from source

If I don't have the Command Line Tools installed yet, I run this first and wait for the installer to finish.

```sh
xcode-select --install
```

Then I run these commands in Terminal.

```sh
git clone https://github.com/jackjlong/framelet.git
cd framelet
./build.sh
open Framelet.app
```

That builds the app in the project folder for the Mac I'm using. If I want to keep it in Applications, I quit Framelet and drag the app there in Finder.

## My first recording

I start with a ten-second clip. I give Framelet access to record the screen and system audio, plus the camera and microphone if I'm using them. If I missed a prompt, I check **System Settings → Privacy & Security** and reopen Framelet after changing access.

I put on headphones, play a sound, say a few words and move the camera bubble. Then I click **Stop** in the menu bar and play the file back to check the picture and both audio sources.

For sharing, I use a clip I'm comfortable making public. I click **Copy Link**, wait for the confirmation and try the URL in a private browser window. If iCloud can't create a link, I use the Finder button to locate the uploaded copy or send the local MP4.

## How I package a release

From the project folder I run the smoke test and build the universal ZIP.

```sh
./test.sh
./package.sh
cd dist
shasum -a 256 -c SHA256SUMS
```

The smoke test checks display selection, filenames, layout and button labels. It doesn't record the screen. I attach the ZIP and SHA256SUMS to the GitHub release for the matching tag.
