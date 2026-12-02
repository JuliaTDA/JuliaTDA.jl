<script setup lang="ts">
import { withBase } from 'vitepress'
import filtration from '../assets/theme/filtration.webp'
import m87 from '../assets/showcase/m87.jpg'
</script>

<template>
  <div class="landing">
    <section class="hero">
      <div class="introduction">
        <h1>Topological data<br class="headline-break"> analysis in Julia</h1>
        <p>Find loops, branches and clusters in your data with persistent homology, Mapper and ToMATo.</p>
        <div class="actions">
          <a class="primary" :href="withBase('/getting_started.html')">Start the tutorial <span aria-hidden="true">→</span></a>
          <a class="secondary" :href="withBase('/tutorials.html')">Browse tutorials</a>
        </div>
      </div>
      <figure class="filtration">
        <div class="figure-heading">
          <span>Vietoris–Rips filtration</span>
          <span class="scale">ε = 0.35</span>
        </div>
        <img :src="filtration" width="1220" height="740" alt="A ring-shaped point cloud with edges and triangles between nearby points. A green cycle surrounds the central hole.">
        <figcaption>
          <span><i class="samples"></i> Sample points</span>
          <span><i class="cycle"></i> H₁ cycle</span>
        </figcaption>
      </figure>
    </section>

    <nav class="routes" aria-label="Documentation entry points">
      <a :href="withBase('/workflows.html')">
        <strong>Choose a workflow <span aria-hidden="true">→</span></strong>
        <span>Match the method to your data and research question.</span>
      </a>
      <a :href="withBase('/concepts.html')">
        <strong>Interpret results <span aria-hidden="true">→</span></strong>
        <span>Read persistence diagrams, Mapper graphs and cluster summaries.</span>
      </a>
      <a :href="withBase('/api.html')">
        <strong>API reference <span aria-hidden="true">→</span></strong>
        <span>Look up Julia functions, types and arguments.</span>
      </a>
    </nav>

    <section class="showcase" aria-labelledby="showcase-title">
      <img :src="m87" alt="The orange ring in the Event Horizon Telescope image of M87*." width="240" height="240" loading="lazy">
      <div>
        <h2 id="showcase-title">How long does the ring last?</h2>
        <p>Drag a brightness threshold across the image of M87* and watch a loop appear and disappear.</p>
        <a :href="withBase('/assets/showcase/index.html')" target="_self">Open the interactive gallery <span aria-hidden="true">→</span></a>
        <p class="image-credit">Image by <a href="https://www.eso.org/public/images/eso1907a/">EHT Collaboration</a>, <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>. Square crop.</p>
      </div>
    </section>
  </div>
</template>

<style scoped>
.landing {
  width: min(100%, 1260px);
  margin-inline: auto;
  padding: clamp(32px, 6vw, 82px) clamp(24px, 5vw, 60px) 14px;
}

.hero {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1.05fr);
  gap: clamp(30px, 5vw, 70px);
  align-items: center;
}

.hero h1 {
  width: max-content;
  max-width: 100%;
  font: 600 clamp(2.75rem, 5.5vw, 4.65rem) / .99 var(--jtd-font-display);
  letter-spacing: -.062em;
  text-wrap: balance;
}

.introduction p {
  max-width: 34ch;
  margin-top: 21px;
  color: var(--vp-c-text-2);
  font-size: clamp(1.16rem, 2vw, 1.36rem);
  line-height: 1.39;
}

.actions { display: flex; flex-wrap: wrap; gap: 10px; margin-top: 24px; }

.actions a {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 12px;
  min-height: 44px;
  padding: 8px 15px;
  border: 1px solid var(--vp-c-divider);
  border-radius: 6px;
  font-size: 1rem;
  font-weight: 650;
}

.actions .primary { background: #653c99; border-color: #653c99; color: #fff; }
.actions .primary:hover { background: #573084; }
.actions .secondary:hover { border-color: var(--vp-c-brand-1); color: var(--vp-c-brand-1); }

.filtration {
  margin: 0;
  background: #241c37;
  border: 1px solid #463656;
  border-radius: 13px;
  overflow: hidden;
  color: #f0e6fa;
}

.figure-heading,
.filtration figcaption {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px 17px;
  padding: 11px 16px;
  font-size: .9rem;
}

.figure-heading { justify-content: space-between; border-bottom: 1px solid #463656; font-weight: 650; }
.figure-heading .scale { color: #d6bdec; font-family: var(--vp-font-family-mono); font-size: .8rem; font-weight: 400; }

.filtration img {
  width: 100%;
  height: auto;
  background-image: linear-gradient(#433251 1px, transparent 1px), linear-gradient(90deg, #433251 1px, transparent 1px);
  background-size: 26px 26px;
  background-position: center;
}

.filtration figcaption { border-top: 1px solid #463656; color: #e0d2ee; }
.filtration i { display: inline-block; margin-right: 4px; vertical-align: middle; }
.samples { width: 7px; height: 7px; border-radius: 50%; background: #c2a4ed; }
.cycle { width: 14px; height: 2px; background: #a9dc9b; }

.routes {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 24px;
  margin-top: clamp(28px, 4vw, 52px);
  padding-block: 20px;
  border-block: 1px solid var(--vp-c-divider);
}

.routes a { display: grid; gap: 2px; align-content: start; }
.routes strong { color: var(--vp-c-text-1); font-size: 1.12rem; font-weight: 700; }
.routes strong span { margin-inline-start: 4px; color: var(--vp-c-brand-1); }
.routes a > span { max-width: 34ch; color: var(--vp-c-text-2); line-height: 1.38; }
.routes a:hover strong { color: var(--vp-c-brand-1); text-decoration: underline; text-underline-offset: 4px; }

.showcase {
  display: grid;
  grid-template-columns: clamp(105px, 22vw, 185px) minmax(0, 1fr);
  gap: clamp(17px, 4vw, 44px);
  align-items: center;
  padding: clamp(14px, 3vw, 30px);
  margin-top: 34px;
  border: 1px solid var(--vp-c-divider);
  border-radius: 10px;
  background: var(--vp-c-bg-alt);
}

.showcase img { width: 100%; height: auto; border-radius: 6px; background: #090603; }
.showcase h2 { font: 600 clamp(1.45rem, 3vw, 2rem) / 1.16 var(--jtd-font-display); letter-spacing: -.035em; }
.showcase p { margin-block: 7px 12px; color: var(--vp-c-text-2); }
.showcase a { color: var(--vp-c-brand-1); font-weight: 650; text-decoration: underline; text-underline-offset: 3px; }
.showcase .image-credit { margin: 7px 0 0; font-size: .8rem; }

@media (max-width: 880px) {
  .hero { grid-template-columns: minmax(0, 1fr); }
  .headline-break { display: none; }
  .filtration { width: min(100%, 580px); }
}

@media (max-width: 550px) {
  .routes { grid-template-columns: minmax(0, 1fr); gap: 15px; }
  .showcase { grid-template-columns: minmax(0, 1fr); }
  .showcase img { width: 120px; }
}
</style>
