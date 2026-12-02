import { defineConfig } from 'vitepress'
import { tabsMarkdownPlugin } from 'vitepress-plugin-tabs'
import footnote from 'markdown-it-footnote'
import { mathjaxPlugin } from './mathjax-plugin'
import { juliaReplTransformer } from './julia-repl-transformer'

const { base } = { base: 'REPLACE_ME_DOCUMENTER_VITEPRESS' }
const mathjax = mathjaxPlugin()

export default defineConfig({
  base,
  outDir: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  title: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  description: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  srcExclude: ['assets/**'],
  head: [
    ['link', { rel: 'icon', type: 'image/png', href: `${base}logo.png` }],
    ...(base === '/' ? [] : [
      ['script', { src: 'REPLACE_ME_DOCUMENTER_VITEPRESS_VERSIONS_JS' }],
      ['script', { src: `${base}siteinfo.js` }],
    ] as const),
  ],
  markdown: {
    codeTransformers: [juliaReplTransformer()],
    config(md) {
      md.use(tabsMarkdownPlugin)
      md.use(footnote)
      mathjax.markdownConfig(md)
    },
    theme: { light: 'github-light', dark: 'github-dark' },
  },
  vite: {
    plugins: [mathjax.vitePlugin],
    define: { __DEPLOY_ABSPATH__: JSON.stringify('REPLACE_ME_DOCUMENTER_VITEPRESS_DEPLOY_ABSPATH') },
  },
  themeConfig: {
    logo: { src: '/logo.png', width: 32, height: 32 },
    outline: [2, 3],
    search: { provider: 'local' },
    nav: [
      { text: 'Guide', link: '/getting_started', activeMatch: '^/(getting_started|workflows|concepts|migration|studio|troubleshooting)' },
      { text: 'Tutorials', link: '/tutorials', activeMatch: '^/(tutorials|examples/)' },
      { text: 'API', link: '/api', activeMatch: '^/api' },
      ...(base === '/' ? [] : [{ component: 'VersionPicker' }]),
    ],
    sidebar: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
    editLink: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
    socialLinks: [{ icon: 'github', link: 'REPLACE_ME_DOCUMENTER_VITEPRESS' }],
    footer: { message: 'JuliaTDA.jl · Topological data analysis in Julia' },
  },
})
