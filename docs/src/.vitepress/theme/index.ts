import type { Theme } from 'vitepress'
import { h } from 'vue'
import DefaultTheme from 'vitepress/theme'
import { enhanceAppWithTabs } from 'vitepress-plugin-tabs/client'
import VersionPicker from '../../components/VersionPicker.vue'
import HomeLanding from '../../components/HomeLanding.vue'
import TutorialCollection from '../../components/TutorialCollection.vue'
import 'virtual:mathjax-styles.css'
import '@fontsource-variable/source-sans-3'
import '@fontsource-variable/source-serif-4'
import '@fontsource/ibm-plex-mono/400.css'
import './docstrings.css'
import './style.css'

export default {
  extends: DefaultTheme,
  Layout: () => h(DefaultTheme.Layout, null, { 'home-hero-before': () => h(HomeLanding) }),
  enhanceApp({ app }) {
    enhanceAppWithTabs(app)
    app.component('VersionPicker', VersionPicker)
    app.component('TutorialCollection', TutorialCollection)
  },
} satisfies Theme
