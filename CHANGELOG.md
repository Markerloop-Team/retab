# Changelog

What changed in Retab, newest first.

## [Unreleased]

## [0.1.2]

Retab says when a new version is out, and updates itself.

- Once a day Retab asks GitHub for the number of the newest release. A newer one shows as a line in the menu and a "•" next to the icon.
- A click on that line downloads the new version, checks it against the release's checksum and the developer's signature, puts it in place of the running one and starts it. If that cannot be done, the release page opens.
- Nothing about the user or the Mac is sent, and nothing is downloaded without a click. `defaults write app.retab.mac checkForUpdates -bool NO` switches the check off.

## [0.1.1]

The first start says what is going on.

- A window on the first start: Retab is running, and what it still needs. It notices the Accessibility permission by itself and says when Retab is ready; no restart.
- Opening Retab again while it runs shows that window, instead of nothing.
- The shortcut pressed before the permission is given shows that window, instead of an empty panel.
- The menu bar always carries Retab's own icon, with a "!" while it cannot work.
- "Ask again from scratch" in that window, for a Mac where Retab shows as switched on in System Settings and still is not allowed: a record left by another build of Retab.
- A build made with `./build.sh` is now `app.retab.mac.dev` to macOS, so its permission no longer gets in the way of the downloaded app on the same Mac.

## [0.1.0]

The first version.

- Command-Tab shows a panel of Retab's own: one icon per app, and one per browser profile.
- Chrome profiles carry the account's picture and the profile's colour, read from Chrome's own settings.
- Needs Accessibility only; never looks at the screen and does not ask for Screen Recording.
- A title and subtitle above the icons say where the selected one leads: window, account, number of windows, state and desktop.
- Dock badges on the icons; what is playing, for Music and Spotify.
- Uses the shortcut the Mac already has for switching apps, and falls back to Option-Tab if the system does not hand it over.
- No keyboard listening: only system-registered shortcuts.
- The download is signed with an Apple Developer ID and notarised by Apple; `tools/make_dmg.sh` builds it.
