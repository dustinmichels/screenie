# Changelog

## Unreleased

### Added
- An About button (ⓘ) in the popover footer shows the version, author, and links to the website, docs, and GitHub
- Install page now shows a Screenie.zip link and a Homebrew link under the download button

### Changed
- Faster rescans of large screenshot folders, such as a busy Desktop or Downloads folder
- Fewer disk lookups when reading Spotlight results
- Thumbnails already in memory no longer trigger an extra redraw

### Fixed
- Screenshots now appear when the screenshot folder was missing, or was deleted or moved, and was created again later.
- Thumbnails now update after a screenshot is edited, for example in Preview.
- Screenshots in hidden folders, such as the Trash, no longer show up when watching a folder like your home folder.
- Copying a screenshot twice in quick succession no longer clears the "Copied" confirmation early.
- Moving several selected screenshots to the Trash now updates the grid once, instead of once per screenshot.
- Screenshots now appear when the screenshot folder was missing, or was deleted or moved, and was created again later
- Thumbnails now update after a screenshot is edited, for example in Preview
- Screenshots in hidden folders, such as the Trash, no longer show up when watching a folder like your home folder
- Copying a screenshot twice in quick succession no longer clears the "Copied" confirmation early
- Moving several selected screenshots to the Trash now updates the grid once, instead of once per screenshot