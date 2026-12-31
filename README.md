[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md)

<div align="center">
  <img src=".github/assets/logo.png" width="104" alt="Mugshot app icon">
  <h1>Mugshot</h1>
  <p>Use your Mac’s camera to authenticate local macOS prompts and unlock an open session.</p>
  <p>macOS 14 or later · Apple silicon · <a href="https://github.com/hwajin-me/homebrew-tap/releases?q=mugshot-v">Download</a></p>
  <img src=".github/assets/screenshots/overview.png" width="860" alt="Mugshot Overview with recognition test and setup shortcuts">
</div>

## Install

Download `Mugshot.pkg` from [GitHub Releases](https://github.com/hwajin-me/homebrew-tap/releases?q=mugshot-v) or install with Homebrew.

```sh
brew install --cask hwajin-me/tap/mugshot
```

If Homebrew asks you to trust the tap, run `brew trust --cask hwajin-me/tap/mugshot`.

1. Open Mugshot, allow camera access, and enroll your face in **Face**.
2. Run **Test Recognition** in **Overview**.
3. Enable the integrations you want in the settings below.

## Authentication

| Use | Where to set it up |
| --- | --- |
| Local sudo | In **Terminal · sudo**, configure the order of face recognition, Touch ID, and password entry. Test with `sudo -k && sudo true`. |
| Administrator and supported Apple password dialogs | In **Password Prompts**, configure the authorization plug-in or password autofill. |
| Unlock an existing session | In **macOS Session**, follow the permission checklist and save your Mac login password. |
| Trackpad gestures (beta) | In **Patterns**, enable a finger shape or a drawn path for supported prompts. Session unlock is a separate opt-in. |
| Smart card | Pair the optional CryptoTokenKit integration in **System Components**. |

FileVault, first login after restart, SSH sudo, browsers, and third-party password fields are outside the supported scope.

## Screenshots

These captures show Mugshot 1.5.1. System permission labels vary with macOS.

| Terminal · sudo / Password Prompts | macOS Session |
| --- | --- |
| ![Local sudo and administrator prompt controls](.github/assets/screenshots/terminal-prompts.png) | ![Lock-screen controls and recognition triggers](.github/assets/screenshots/macos-session.png) |
| **Security** | **Notch & Motion** |
| ![Security settings for password dialogs, smart card and lock screen](.github/assets/screenshots/face-security.png) | ![Fusion and Glow settings and preview](.github/assets/screenshots/notch-motion.png) |

Use **Preview** in **Notch & Motion** to try HUD styles, animations, and prompts.

| Success | Lighting guidance | Recognition failure |
| --- | --- | --- |
| ![Success HUD](.github/assets/screenshots/notch-success.png) | ![Lighting HUD](.github/assets/screenshots/notch-warning.png) | ![Failure HUD](.github/assets/screenshots/notch-error.png) |

## Security and privacy

Face recognition runs on your Mac. A photo or video can fool a standard webcam, even with spoof checks enabled. **Security** lets you configure head-turn and attention checks.

Mugshot stores the optional login password in macOS Keychain. Saving scan photos is off by default. Optional iCloud backups are encrypted with your passphrase. [Report a vulnerability privately](../../security/advisories/new).

## Uninstall

Choose **Uninstall Mugshot…** in the app to restore macOS authentication rules and remove the integration.

## Credits

Mugshot is based on Lorenzo Coslado’s [macos-faceid](https://github.com/Lorenzo-Coslado/macos-faceid) and uses [OpenCV’s YuNet and SFace models](https://github.com/opencv/opencv_zoo).

## License

[MIT](LICENSE) · [Release history](.github/assets/CHANGELOG.md)
