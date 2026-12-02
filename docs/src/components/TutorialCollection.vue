<script setup lang="ts">
import { withBase } from 'vitepress'
import filtration from '../assets/theme/filtration.webp'
import persistence from '../assets/theme/persistence.webp'
import mapper from '../assets/theme/mapper.webp'
import clustering from '../assets/theme/clustering.webp'
import barcode from '../assets/theme/barcode.webp'
import multiparameter from '../assets/theme/multiparameter.webp'
import performance from '../assets/theme/performance.webp'

const groups = [
  {
    title: 'Core methods',
    tutorials: [
      { title: 'Mapper exploration', path: 'mapper_exploration', image: mapper, tint: 'green', detail: 'Choose a filter, build a graph and trace a branch back to its observations.' },
      { title: 'Persistent homology for ML', path: 'ph_for_ml', image: persistence, tint: 'violet', detail: 'Turn persistence diagrams into features with landscapes and persistence images.' },
      { title: 'ToMATo clustering', path: 'tomato_clustering', image: clustering, tint: 'red', detail: 'Find density modes and compare partitions across merge thresholds.' },
      { title: 'Tuning a PH pipeline', path: 'tuned_ph_pipeline', image: barcode, tint: 'violet', detail: 'Choose a distance, filtration and vectorization with a validation protocol.' },
    ],
  },
  {
    title: 'Advanced workflows',
    tutorials: [
      { title: 'Inference and differentiable PH', path: 'p1', image: barcode, tint: 'green', detail: 'Build confidence bands and explore optional learning integrations.' },
      { title: 'Multiparameter and cubical workflows', path: 'p2', image: multiparameter, tint: 'violet', detail: 'Explore Euler descriptors, two-parameter invariants and image filtrations.' },
      { title: 'Changing shapes and comparing diagrams', path: 'p3', image: persistence, tint: 'red', detail: 'Use landmarks, update filtrations and compare diagrams with means and kernels.' },
      { title: 'Fast persistence and adaptive Mapper', path: 'performance', image: performance, tint: 'green', detail: 'Select sparse persistence and adaptive Mapper options for larger inputs.' },
    ],
  },
]
</script>

<template>
  <div class="tutorial-collection">
    <a class="featured" :href="withBase('/getting_started.html')">
      <div class="featured-text">
        <span class="section-label">Start here</span>
        <strong>Your first shape analysis</strong>
        <span>Detect a loop in a circle of 64 points, build a Mapper graph and connect it back to the sample.</span>
      </div>
      <img :src="filtration" width="1220" height="740" alt="">
    </a>
    <section v-for="group in groups" :key="group.title" class="tutorial-group" :aria-label="group.title">
      <h2>{{ group.title }}</h2>
      <div class="tutorial-grid">
        <a v-for="tutorial in group.tutorials" :key="tutorial.path" class="tutorial" :class="tutorial.tint" :href="withBase(`/examples/${tutorial.path}.html`)">
          <img :src="tutorial.image" width="720" height="340" alt="" loading="lazy">
          <span class="tutorial-text">
            <strong>{{ tutorial.title }} <span aria-hidden="true">→</span></strong>
            <span>{{ tutorial.detail }}</span>
          </span>
        </a>
      </div>
    </section>
  </div>
</template>

<style scoped>
.tutorial-collection :is(.featured, .tutorial) {
  border: 1px solid var(--vp-c-divider);
  border-radius: 9px;
  background: var(--vp-c-bg);
  color: var(--vp-c-text-1);
  text-decoration: none;
  overflow: hidden;
}

.tutorial-collection :is(.featured, .tutorial):hover {
  border-color: var(--vp-c-brand-1);
  color: var(--vp-c-brand-1);
}

.featured {
  display: grid;
  grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr);
  align-items: stretch;
  margin-top: 24px;
}

.featured-text {
  display: grid;
  gap: 6px;
  align-content: center;
  padding: clamp(16px, 3vw, 31px);
}

.section-label { color: var(--vp-c-brand-1); font-size: .93rem; font-weight: 700; }
.featured strong { font: 600 clamp(1.4rem, 3vw, 2.05rem) / 1.1 var(--jtd-font-display); letter-spacing: -.04em; }
.featured-text > span:last-child, .tutorial-text > span { color: var(--vp-c-text-2); line-height: 1.4; }
.featured img { width: 100%; height: 100%; min-height: 142px; max-height: 218px; object-fit: contain; background: #241c37; }

.tutorial-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
.tutorial-group h2 { margin-top: 35px; padding-top: 15px; }
.tutorial { display: grid; grid-template-rows: auto 1fr; }

.tutorial img {
  width: 100%;
  height: auto;
  aspect-ratio: 2.65;
  object-fit: contain;
  background: var(--vp-c-bg-soft);
  border-bottom: 1px solid var(--vp-c-divider);
}

.tutorial.green img { background: var(--jtd-green-soft); }
.tutorial.red img { background: var(--jtd-red-soft); }
.tutorial-text { display: grid; gap: 4px; align-content: start; padding: 12px 15px 15px; }
.tutorial-text strong { font-size: 1.12rem; line-height: 1.2; }
.tutorial-text strong span { color: var(--vp-c-brand-1); }

@media (max-width: 620px) {
  .featured, .tutorial-grid { grid-template-columns: minmax(0, 1fr); }
  .featured img { height: auto; max-height: 180px; }
}
</style>
