# Install

Screenie runs on macOS 14 (Sonoma) or later. Building it yourself? See the [developer guide](/developers).

## Download

<div class="download-button">
  <VPButton size="big" text="Download Screenie.dmg" href="https://github.com/dustinmichels/screenie/releases/latest/download/Screenie.dmg" target="_self" />
  <span class="download-meta">Latest release · macOS 14 or later<br><a href="https://github.com/dustinmichels/screenie/releases/latest/download/Screenie.zip">Screenie.zip</a> · <a href="#homebrew">Homebrew</a></span>
</div>

1. Download **Screenie.dmg** with the button above. It's always the [latest GitHub release](https://github.com/dustinmichels/screenie/releases/latest).
2. Open it, then drag **Screenie.app** onto the **Applications** shortcut in the window that appears.
3. Eject the **Screenie** disk image (in Finder's sidebar, or drag it to the Trash), then open Screenie from Applications.

Prefer the zip? It has the same app: open it, then drag **Screenie.app** into Applications.

Screenie is signed and notarized by Apple, so it opens without security warnings. A circle appears in the menu bar. There's no Dock icon or app window; you use Screenie from the menu bar.

::: tip Keep it in Applications
Run Screenie from **Applications**, not from the disk image or Downloads. **Launch at login** remembers where the app was when you turned it on, and macOS remembers folder access for that one copy.
:::

## Homebrew

Already use [Homebrew](https://brew.sh)? Install with:

```sh
brew install --cask dustinmichels/tap/screenie
```

This installs the same notarized app into Applications from the `dustinmichels/tap` [tap](https://docs.brew.sh/Taps), which is updated with every release.

### Trusting the tap

Newer versions of Homebrew only load casks from third-party taps you trust. Installing with the full name, as above, trusts the Screenie cask for you. Other commands don't: running `brew info dustinmichels/tap/screenie` first, or `brew tap dustinmichels/tap` followed by `brew install --cask screenie`, stops with:

```
Error: Refusing to load cask dustinmichels/tap/screenie from untrusted tap dustinmichels/tap.
```

Trust the Screenie cask, then run the install again:

```sh
brew trust --cask dustinmichels/tap/screenie
```

To trust everything in the tap instead, run `brew trust dustinmichels/tap`. `brew trust` with no arguments lists what you trust.

## First launch

1. **Allow folder access.** If your screenshots are saved to Desktop, Documents, or Downloads, macOS asks whether Screenie may access that folder. Click **Allow**. If you deny it, the popover says it can't read the folder and links to **System Settings → Privacy & Security → Files and Folders**, where you can turn access back on. Screenie retries the next time you open the popover.
2. **Existing screenshots count as seen.** On the very first launch, everything already in the folder is marked as seen, so the dot only appears for screenshots you take from then on.
3. **Optional: launch at login.** Check **Launch at login** in the popover footer. You can also manage it in **System Settings → General → Login Items**.

## Recommended: turn off the floating thumbnail

By default, macOS shows a floating thumbnail in the corner of the screen after each screenshot. It only writes the file once that thumbnail goes away (after about 5 seconds, or right away if you swipe it off). Screenie can't see the file before then, so the dot shows up late.

To turn the thumbnail off, press ⌘⇧5 → **Options** → uncheck **Show Floating Thumbnail**, or run:

```sh
defaults write com.apple.screencapture show-thumbnail -bool false
```

Screenshots are then written right away, and the dot appears almost immediately.

## Changing the screenshot folder

Screenie reads the location macOS saves screenshots to, which you set in ⌘⇧5 → **Options** → **Save to**. If you never changed it, that's your Desktop. Screenie checks the setting again each time you open the popover, so a change takes effect on the next click.

## Updating

Screenie checks GitHub for a new release when it launches and when you open the popover, at most once a day. To check right away, click **ⓘ Info** in the popover footer, then **Check for Updates…**.

When a new version is out, Screenie asks whether to update:

- **Download** downloads the new **Screenie.dmg**, opens it, and quits Screenie. Drag **Screenie.app** onto the **Applications** shortcut, choose **Replace**, eject the disk image, and open Screenie again.
- **Later** dismisses the prompt. Screenie asks again the next day.
- **Release Notes** opens the release on GitHub.

To update by hand instead:

1. Quit Screenie: **Quit** in the popover footer, or ⌘Q while the popover is open.
2. Download the new **Screenie.dmg** from the [latest release](https://github.com/dustinmichels/screenie/releases/latest) and open it.
3. Drag the new **Screenie.app** onto the **Applications** shortcut and choose **Replace**, then eject the disk image.
4. Open Screenie.

Launch at login and folder access carry over to the new version.

Installed with Homebrew? The in-app update works the same way, or run `brew upgrade --cask screenie`.

## Uninstall

1. Uncheck **Launch at login** in the popover if you turned it on.
2. Click **Quit** in the popover footer (⌘Q while the popover is open).
3. Move **Screenie.app** from Applications to the Trash.

Screenie stores a single preference: when you last looked at your screenshots. To remove it too, run:

```sh
defaults delete com.dustinmichels.Screenie
```

Installed with Homebrew? Do step 1, then run `brew uninstall --cask screenie` (it quits Screenie and removes the app). `brew uninstall --zap --cask screenie` also deletes the preference. To also stop trusting the cask, run `brew untrust --cask dustinmichels/tap/screenie`.

<script setup>
import { VPButton } from 'vitepress/theme'
</script>

<style>
.download-button {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 12px 20px;
  margin: 20px 0 28px;
  padding: 20px 24px;
  border: 1px solid var(--vp-c-divider);
  border-radius: 12px;
  background: var(--vp-c-bg-soft);
}
/* .vp-doc underlines every link, including the button */
.vp-doc .download-button .VPButton {
  text-decoration: none;
}
.download-meta {
  font-size: 14px;
  line-height: 1.6;
  color: var(--vp-c-text-2);
}
</style>
