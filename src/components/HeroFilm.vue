<script setup lang="ts">
// Hero film: the edited SparkStreamer trailer (Yuxi Liu, 11-30), one 77 s video with music.
// It plays muted while in view; the visitor can turn the sound on, seek, pause or go full screen.
// The individual clips, with the chunk timeline, live in the demo section below.
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { film, mediaPath, t } from '../content'
import { reportVisibility, ui } from '../state'
import UiIcon from './UiIcon.vue'

const ID = 'hero'
const root = ref<HTMLElement | null>(null)
const video = ref<HTMLVideoElement | null>(null)
const small = ref(typeof window !== 'undefined' && window.innerWidth < 760)
const src = computed(() => mediaPath(film.dir, small.value ? 'film-sd.mp4' : 'film.mp4'))
const poster = computed(() => mediaPath(film.dir, small.value ? 'poster-sm.webp' : 'poster.webp'))
const muted = computed(() => !(ui.sound && ui.audible === ID))
const time = ref(0)
const dur = ref(film.duration)
const playing = ref(false)
let userPaused = false
let visible = 0

const fmt = (s: number) => {
  const x = Math.max(0, Math.floor(s))
  return `${Math.floor(x / 60)}:${String(x % 60).padStart(2, '0')}`
}
const frac = computed(() => Math.min(1, Math.max(0, time.value / (dur.value || 1))))

let raf = 0
function tick() {
  if (video.value) time.value = video.value.currentTime
  if (playing.value) raf = requestAnimationFrame(tick)
}

async function play() {
  const v = video.value
  if (!v) return
  v.muted = muted.value
  try {
    await v.play()
  } catch {
    // unmuted autoplay refused: fall back to muted
    v.muted = true
    try { await v.play() } catch { /* still blocked: the poster stays */ }
  }
}
function togglePlay() {
  const v = video.value
  if (!v) return
  if (v.paused) { userPaused = false; play() } else { userPaused = true; v.pause() }
}
function toggleSound() {
  if (muted.value) {
    ui.sound = true
    ui.audible = ID
    userPaused = false
    nextTick(play)
  } else {
    ui.sound = false
  }
}
watch(muted, (mu) => {
  const v = video.value
  if (!v) return
  v.muted = mu
  if (!mu && v.paused && !userPaused) play()
})

function seekTo(s: number) {
  const v = video.value
  if (!v) return
  const at = Math.min(Math.max(0, s), Math.max(0, dur.value - 0.05))
  v.currentTime = at
  time.value = at
}
let dragging = false
function fromPointer(e: PointerEvent) {
  const el = e.currentTarget as HTMLElement
  const r = el.getBoundingClientRect()
  seekTo(((e.clientX - r.left) / r.width) * dur.value)
}
function seekDown(e: PointerEvent) {
  dragging = true
  ;(e.currentTarget as HTMLElement).setPointerCapture(e.pointerId)
  fromPointer(e)
}
function seekMove(e: PointerEvent) {
  if (dragging) fromPointer(e)
}
function seekUp() {
  dragging = false
}
function seekKey(e: KeyboardEvent) {
  const step = { ArrowLeft: -5, ArrowDown: -5, ArrowRight: 5, ArrowUp: 5 }[e.key]
  if (step !== undefined) seekTo(time.value + step)
  else if (e.key === 'Home') seekTo(0)
  else if (e.key === 'End') seekTo(dur.value)
  else return
  e.preventDefault()
}

type FsVideo = HTMLVideoElement & { webkitEnterFullscreen?: () => void }
function fullscreen() {
  const v = video.value as FsVideo | null
  if (!v) return
  // full screen means the visitor wants to watch it: play from here, with sound
  ui.sound = true
  ui.audible = ID
  userPaused = false
  if (v.requestFullscreen) {
    v.controls = true
    v.requestFullscreen().catch(() => { v.controls = false })
  } else if (v.webkitEnterFullscreen) {
    v.webkitEnterFullscreen()
  }
  nextTick(play)
}
function onFsChange() {
  const v = video.value
  if (v && document.fullscreenElement !== v) v.controls = false
}

function onPlay(e: Event) {
  if (e.target !== video.value) return
  playing.value = true
  cancelAnimationFrame(raf)
  raf = requestAnimationFrame(tick)
}
function onPause(e: Event) {
  if (e.target !== video.value) return
  playing.value = false
  cancelAnimationFrame(raf)
}
function onMeta() {
  const v = video.value
  if (v && Number.isFinite(v.duration) && v.duration > 0) dur.value = v.duration
}

let io: IntersectionObserver | null = null
// on a data-saver connection the film waits for a tap instead of autoplaying
const saveData = (navigator as Navigator & { connection?: { saveData?: boolean } }).connection?.saveData === true
const onResize = () => { small.value = window.innerWidth < 760 }
onMounted(() => {
  io = new IntersectionObserver((entries) => {
    for (const e of entries) {
      const px = e.intersectionRect.height
      visible = Math.max(e.intersectionRatio, px / Math.max(1, window.innerHeight))
      reportVisibility(ID, visible)
      const v = video.value
      if (!v || document.fullscreenElement === v) continue
      if (px > 120 && v.paused && !userPaused && !ui.reducedMotion && !saveData) play()
      else if (px < 60 && !v.paused) v.pause()
    }
  }, { threshold: [0, 0.15, 0.3, 0.45, 0.6, 0.8, 1] })
  if (root.value) io.observe(root.value)
  window.addEventListener('resize', onResize)
  document.addEventListener('fullscreenchange', onFsChange)
})
onBeforeUnmount(() => {
  cancelAnimationFrame(raf)
  io?.disconnect()
  window.removeEventListener('resize', onResize)
  document.removeEventListener('fullscreenchange', onFsChange)
  reportVisibility(ID, 0)
})
// switching between the phone and desktop file keeps the position
watch(small, () => {
  const at = time.value
  nextTick(() => {
    const v = video.value
    if (!v) return
    v.addEventListener('loadedmetadata', () => { v.currentTime = at; if (visible > 0.1 && !userPaused && !ui.reducedMotion) play() }, { once: true })
  })
})
</script>

<template>
  <figure ref="root" class="film" :aria-label="t.film.label">
    <div class="screen" @click="togglePlay">
      <video
        ref="video"
        :key="small ? 'sd' : 'hd'"
        :src="src"
        :poster="poster"
        :muted="true"
        playsinline
        loop
        preload="metadata"
        disablepictureinpicture
        @play="onPlay"
        @pause="onPause"
        @seeked="tick"
        @loadedmetadata="onMeta"
      />
      <button v-if="muted" class="unmute" @click.stop="toggleSound">
        <UiIcon name="sound-on" :size="18" />
        <span>{{ t.player.turnOn }}</span>
      </button>
    </div>
    <div
      class="seek"
      role="slider"
      tabindex="0"
      :aria-label="t.film.seek"
      aria-valuemin="0"
      :aria-valuemax="Math.round(dur)"
      :aria-valuenow="Math.round(time)"
      :aria-valuetext="`${fmt(time)} / ${fmt(dur)}`"
      @pointerdown="seekDown"
      @pointermove="seekMove"
      @pointerup="seekUp"
      @pointercancel="seekUp"
      @keydown="seekKey"
    >
      <span class="track"><span class="fill" :style="{ transform: `scaleX(${frac})` }" /></span>
    </div>
    <figcaption class="cap">
      <p class="now">
        <span class="name">{{ t.film.name }}</span>
        <span class="time">{{ fmt(time) }} / {{ fmt(dur) }}</span>
        <a class="open" href="#demos">
          <span>{{ t.film.open }}</span>
          <UiIcon name="chevron" :size="14" />
        </a>
      </p>
      <div class="ctrls">
        <button class="ctrl" :aria-label="playing ? t.player.pause : t.player.play" @click="togglePlay">
          <UiIcon :name="playing ? 'pause' : 'play'" :size="16" />
        </button>
        <button class="ctrl" :class="{ on: !muted }" :aria-label="muted ? t.player.turnOn : t.player.turnOff" @click="toggleSound">
          <UiIcon :name="muted ? 'sound-off' : 'sound-on'" :size="16" />
        </button>
        <button class="ctrl" :aria-label="t.film.full" @click="fullscreen">
          <UiIcon name="expand" :size="16" />
        </button>
      </div>
    </figcaption>
  </figure>
</template>

<style scoped>
.film {
  margin: 0 auto clamp(40px, 5vw, 64px);
  /* never taller than the window once scrolled to (nav + seek bar + caption ≈ 170 px) */
  max-width: calc((100svh - 170px) * 16 / 9);
}
.screen {
  position: relative;
  aspect-ratio: 16 / 9;
  background: var(--stage);
  border-radius: 10px;
  overflow: hidden;
  cursor: pointer;
}
.screen video {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
}
.unmute {
  position: absolute;
  left: 16px;
  bottom: 16px;
  display: inline-flex;
  align-items: center;
  gap: 8px;
  height: 40px;
  padding: 0 16px 0 12px;
  border-radius: 999px;
  background: rgba(14, 13, 11, 0.78);
  color: #f4efe6;
  font-size: 15px;
  font-weight: 600;
  transition: background-color 0.15s;
}
.unmute:hover {
  background: #ff5a1f;
}
.seek {
  position: relative;
  height: 22px;
  margin-top: 4px;
  cursor: pointer;
  touch-action: none;
}
.seek .track {
  position: absolute;
  left: 0;
  right: 0;
  top: 50%;
  height: 3px;
  margin-top: -1.5px;
  border-radius: 2px;
  background: var(--line2);
  overflow: hidden;
  transition: height 0.12s, margin-top 0.12s;
}
.seek:hover .track,
.seek:focus-visible .track {
  height: 5px;
  margin-top: -2.5px;
}
.seek .fill {
  position: absolute;
  inset: 0;
  background: var(--accent);
  transform-origin: left center;
}
.cap {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 8px 24px;
  padding-top: 4px;
}
.now {
  display: flex;
  align-items: baseline;
  gap: 14px;
  min-width: 0;
  font-size: 15px;
}
.name {
  font-weight: 650;
  white-space: nowrap;
}
.time {
  color: var(--ink2);
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}
.open {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: var(--ink2);
  text-decoration: none;
  white-space: nowrap;
  transition: color 0.15s;
}
.open:hover {
  color: var(--accent-ink);
}
.ctrls {
  display: flex;
  align-items: center;
  gap: 4px;
  flex: none;
  margin-left: auto;
}
.ctrl {
  display: inline-grid;
  place-items: center;
  width: 32px;
  height: 32px;
  border-radius: 6px;
  color: var(--ink2);
  transition: color 0.15s, background-color 0.15s;
}
.ctrl:hover {
  color: var(--ink);
  background: var(--bg2);
}
.ctrl.on {
  color: var(--accent-ink);
}
.seek:focus-visible,
.ctrl:focus-visible,
.open:focus-visible,
.unmute:focus-visible {
  outline: 2px solid var(--accent);
  outline-offset: 2px;
}
@media (max-width: 760px) {
  .screen {
    border-radius: 8px;
  }
  .unmute {
    left: 10px;
    bottom: 10px;
    height: 36px;
    font-size: 14px;
  }
  .now {
    gap: 10px;
    font-size: 14px;
  }
}
/* phones: keep the controls on the caption line; the demo section follows right below anyway */
@media (max-width: 520px) {
  .open {
    display: none;
  }
}
</style>
