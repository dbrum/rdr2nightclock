# Install and run on macOS

The native **RDR2 ToD** app requires macOS 14 or later. The universal preview includes Apple Silicon and Intel binaries.

## Install the preview

1. Download the native preview DMG from [GitHub Releases](https://github.com/dbrum/rdr2nightclock/releases/latest).
2. Open the DMG and drag **RDR2 ToD.app** to **Applications**. Quit an older copy before replacing it.
3. Eject the disk image, then launch **RDR2 ToD** from Applications.

The app appears on your desktop and in the menu bar as **ToD**, without a Dock icon. Use that menu to quit or restore a hidden clock. This is a desktop companion, not an entry in macOS's Add Widgets gallery.

## If macOS blocks the app

The current preview is ad-hoc signed and has not been notarized by Apple. If you trust the download and choose to run it, you can try creating a per-app exception through **System Settings → Privacy & Security → Open Anyway**. See [Safely open apps on your Mac — Apple Support](https://support.apple.com/en-us/102445) for the official guidance.

1. **Trigger the prompt:** Try opening **RDR2 ToD** once. When macOS reports an unverified developer or says Apple cannot check the app, dismiss the alert with **Done** or **Cancel**, depending on the macOS version.
2. **Open Privacy & Security:** Choose **Apple menu → System Settings → Privacy & Security**.
3. **Click Open Anyway:** Scroll to **Security**, find the message about **RDR2 ToD**, and choose **Open Anyway**. Some macOS versions show **Open** before this step.
4. **Confirm launch:** Authenticate with your password or Touch ID if requested, then choose **Open** if a final confirmation appears.

macOS saves the app as an exception for future launches. This does not notarize the app or require turning off Gatekeeper globally.

### If Open Anyway is missing

Try launching the app again, then return to Privacy & Security promptly: Apple says the option is available for about an hour after an opening attempt. Controls can vary by macOS version or be restricted on a managed Mac. See [Apple's security override instructions](https://support.apple.com/en-gb/guide/mac-help/mh40617/mac).

A warning that an app is damaged or will harm your computer is different from an unidentified-developer warning; consult Apple's guidance rather than applying these steps indiscriminately. The [Chrome web app](https://dbrum.github.io/rdr2nightclock/) is also available without a native macOS installer.

## Remove the app

Turn off **Launch at Login** if enabled, quit RDR2 ToD using its menu-bar menu, then move the app from Applications to Trash. Saved preferences remain for a later reinstall.
