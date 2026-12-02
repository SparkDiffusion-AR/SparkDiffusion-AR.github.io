<script setup lang="ts">
// Speed-up: the three claims of the technical report (4xH200 20 s, 4xRTX 5090 20 s, 1xRTX 5090 6.6 s) as cards, then
// the report's speed-up figure: DiT time of a 20 s video on one log axis, H200 path component by component, and the
// RTX 5090 pair. All numbers come from content.ts (efficiency).
import { computed, ref } from 'vue'
import { efficiency, t } from '../content'
import { ui } from '../state'
import { useInView } from '../composables/useInView'

const R = t.results
const root = ref<HTMLElement | null>(null)
const seen = useInView(root, { ratio: 0.2 })
const grow = computed(() => seen.value || ui.reducedMotion)

const ticks = efficiency.ticks
const lo = ticks[0]
const hi = ticks[ticks.length - 1]
const pos = (v: number) => (Math.log10(v / lo) / Math.log10(hi / lo)) * 100
// 2000 -> 2,000; 33 -> 33.0; 79.98 -> 79.98 (as printed in the report)
const fmtS = (v: number) => (v >= 1000 ? v.toLocaleString('en-US') : v.toFixed((String(v).split('.')[1] ?? '').length > 1 ? 2 : 1))
const fmtTick = (v: number) => v.toLocaleString('en-US')
let n = 0
const groups = efficiency.groups.map((g) => ({ ...g, rows: g.rows.map((r) => ({ ...r, i: n++ })) }))
</script>

<template>
  <section id="results" ref="root" class="block">
    <div class="wrap">
      <div class="block-head">
        <h2>{{ R.title }}</h2>
        <p class="lead text muted-lead">{{ R.body }}</p>
      </div>

      <div class="stats">
        <div v-for="(st, i) in efficiency.stats" :key="i" class="stat" :class="{ headline: st.accent }">
          <p class="stat-value num">{{ st.value }}<span :class="st.unit === '×' ? 'x' : 'u'">{{ st.unit }}</span></p>
          <div class="stat-text">
            <p class="stat-label">{{ st.label }}</p>
            <p class="stat-detail">{{ st.detail }}</p>
          </div>
        </div>
      </div>

      <figure class="chart" :class="{ grow }">
        <figcaption class="chart-head">
          <span class="chart-title">{{ R.chartTitle }}</span>
          <span class="chart-setup">{{ R.chartSetup }}</span>
        </figcaption>
        <div v-for="g in groups" :key="g.gpus" class="group">
          <p class="group-head"><span class="gpus">{{ g.gpus }}</span><span class="total num">{{ g.total }}× {{ R.faster }}</span></p>
          <div class="plot">
            <div class="axis" aria-hidden="true">
              <span v-for="v in ticks" :key="v" class="tick" :style="{ left: `calc(${pos(v)}% * var(--k))` }" />
            </div>
            <div v-for="r in g.rows" :key="r.i" class="row" :class="{ ours: r.ours }">
              <div class="who">
                <p class="who-name">{{ r.name }}</p>
                <p class="who-note">{{ r.note }}</p>
              </div>
              <div class="track">
                <span class="bar" :style="{ width: grow ? `calc(${pos(r.seconds)}% * var(--k))` : '0%', transitionDelay: r.i * 0.12 + 's' }" />
                <span class="val num">{{ fmtS(r.seconds) }} s<span v-if="r.step" class="step">{{ r.step }}×</span></span>
              </div>
            </div>
          </div>
        </div>
        <div class="scale" aria-hidden="true">
          <span v-for="v in ticks" :key="v" class="tick-label num" :style="{ left: `calc(${pos(v)}% * var(--k))` }">{{ fmtTick(v) }}</span>
        </div>
      </figure>
    </div>
  </section>
</template>

<style scoped>
.muted-lead {
  color: var(--ink2);
}
.stats {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 16px;
  margin-bottom: 16px;
}
.stat {
  padding: 22px 24px 20px;
  border-radius: 14px;
  background: var(--stage);
  color: var(--stage-ink);
  box-shadow: inset 0 0 0 1px var(--stage-edge);
  display: grid;
  align-content: space-between;
  gap: 16px;
  min-height: 150px;
}
.stat.headline {
  background: linear-gradient(135deg, rgba(255, 106, 0, 0.2), rgba(255, 106, 0, 0.04) 60%), var(--stage);
  box-shadow: inset 0 0 0 1px rgba(255, 106, 0, 0.35);
}
.stat-value {
  display: flex;
  align-items: baseline;
  gap: 6px;
  font-size: clamp(44px, 5vw, 68px);
  font-weight: 700;
  font-stretch: 110%;
  line-height: 1;
  letter-spacing: -0.03em;
}
.x {
  font-size: 0.6em;
  color: var(--stage-accent);
}
.u {
  font-size: 0.45em;
  color: var(--stage-ink2);
}
.stat-text {
  display: grid;
  gap: 4px;
}
.stat-label {
  font-size: 15px;
  line-height: 1.4;
  color: var(--stage-ink);
}
.stat-detail {
  font-size: 13px;
  line-height: 1.4;
  color: var(--stage-ink2);
}
.chart {
  /* share of the track the axis spans; the rest keeps room for the value after the longest bar */
  --k: 0.88;
  --who: 230px;
  margin: 0;
  padding: 24px 26px 22px;
  border-radius: 14px;
  background: var(--stage);
  color: var(--stage-ink);
  box-shadow: inset 0 0 0 1px var(--stage-edge);
}
.chart-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-bottom: 18px;
}
.chart-title {
  font-size: 17px;
  font-weight: 650;
}
.chart-setup {
  font-size: 14px;
  color: var(--stage-ink2);
}
.group + .group {
  margin-top: 22px;
  padding-top: 18px;
  border-top: 1px solid var(--stage-line);
}
.group-head {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 12px;
}
.gpus {
  font-size: 14px;
  font-weight: 650;
  color: var(--stage-ink2);
  text-transform: uppercase;
  letter-spacing: 0.06em;
}
.total {
  font-size: 15px;
  font-weight: 700;
  color: var(--stage-accent);
}
.plot {
  position: relative;
  display: grid;
  gap: 12px;
}
.axis {
  position: absolute;
  left: var(--who);
  right: 0;
  top: -4px;
  bottom: -4px;
  pointer-events: none;
}
.tick {
  position: absolute;
  top: 0;
  bottom: 0;
  border-left: 1px dashed var(--stage-line);
}
.row {
  display: grid;
  grid-template-columns: var(--who) minmax(0, 1fr);
  align-items: center;
}
.who-name {
  font-size: 16px;
  font-weight: 650;
}
.ours .who-name {
  color: var(--stage-accent);
}
.who-note {
  font-size: 13px;
  color: var(--stage-ink2);
}
.track {
  position: relative;
  display: flex;
  align-items: center;
  gap: 12px;
  height: 30px;
}
.bar {
  flex: none;
  height: 100%;
  border-radius: 7px;
  background: var(--stage-ink3);
  transition: width 1.2s cubic-bezier(0.2, 0.7, 0.2, 1);
}
.ours .bar {
  background: linear-gradient(90deg, #ff6a00, #ffb800);
}
.val {
  font-size: 15px;
  font-weight: 600;
  white-space: nowrap;
}
.step {
  margin-left: 10px;
  font-size: 13px;
  font-weight: 500;
  color: var(--stage-ink2);
}
.scale {
  position: relative;
  height: 18px;
  margin: 10px 0 0 var(--who);
}
.tick-label {
  position: absolute;
  transform: translateX(-50%);
  font-size: 12px;
  color: var(--stage-ink3);
}
@media (max-width: 980px) {
  .stats {
    grid-template-columns: 1fr;
  }
  .stat {
    min-height: 0;
  }
}
@media (max-width: 860px) {
  .chart {
    --k: 0.7;
    --who: 0px;
    padding: 18px 16px 20px;
  }
  .row {
    grid-template-columns: 1fr;
    gap: 6px;
  }
  .axis,
  .scale {
    display: none;
  }
}
@media (prefers-reduced-motion: reduce) {
  .bar {
    transition: none;
  }
}
</style>
