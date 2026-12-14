---
layout: home

hero:
  name: Screenie
  text: Your recent screenshots, one click away.
  tagline: A tiny native macOS menu bar app that lists your screenshots, newest first, and idles at 0% CPU.
  image:
    src: /logo.png
    alt: Screenie app icon
  actions:
    - theme: brand
      text: Download for macOS
      link: /install
    - theme: alt
      text: Install guide
      link: /install

features:
  - title: Lives in the menu bar
    details: Click the circle for a grid of your latest screenshots. No Dock icon, no windows.
  - title: Knows what's new
    details: A dot appears after each screenshot and clears when you look.
  - title: Open, copy, drag, trash
    details: Double-click, hover, right-click, or drag a thumbnail straight into another app.
---

<div class="home-demo-frame">
<video class="home-demo" src="/demo.mp4" loop muted playsinline preload="auto" aria-label="Screenie demo: taking a screenshot with Command-Shift-4, opening it from the menu bar, then selecting and acting on screenshots"></video>
</div>

<div class="home-footnote">

Requires macOS 14 or later. Want to build it yourself? See the [developer guide](/developers).

</div>

<script setup>
import { onMounted, onUnmounted } from 'vue'

// Restart the demo from the beginning when it scrolls into view; pause it when it leaves.
let observer
onMounted(() => {
  observer = new IntersectionObserver((entries) => {
    for (const { target, isIntersecting } of entries) {
      if (isIntersecting) {
        target.currentTime = 0
        target.play()
      } else {
        target.pause()
      }
      target.parentElement.classList.toggle('is-playing', isIntersecting)
    }
  }, { threshold: 0.6 })
  document.querySelectorAll('.home-demo').forEach((v) => observer.observe(v))
})
onUnmounted(() => observer?.disconnect())
</script>

<style>
.home-demo-frame {
  position: relative;
  max-width: 960px;
  margin: 48px auto 32px;
  border-radius: 12px;
  overflow: hidden;
  box-shadow: var(--vp-shadow-3);
}
.home-demo {
  display: block;
  width: 100%;
}
/* Grey veil that fades out once the demo is in view and playing. */
.home-demo-frame::after {
  content: '';
  position: absolute;
  inset: 0;
  background: rgba(128, 128, 128, 0.35);
  pointer-events: none;
  transition: opacity 0.8s ease;
}
.home-demo-frame.is-playing::after {
  opacity: 0;
}
.home-footnote {
  text-align: center;
  color: var(--vp-c-text-2);
  font-size: 14px;
}
</style>
