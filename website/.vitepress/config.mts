import { defineConfig, type HeadConfig } from 'vitepress'
import { groupIconMdPlugin, groupIconVitePlugin } from 'vitepress-plugin-group-icons'
import llmstxt from 'vitepress-plugin-llms'
import { treePlugin } from './tree'

const version = '1.2.0'
// Deployed to GitHub Pages at https://shootingfly.github.io/request-validation/
const base = '/request-validation/'
const site = 'https://shootingfly.github.io/request-validation/'
const repo = 'https://github.com/shootingfly/request-validation'
const summaryZh =
  'request_validation 是 Crystal 的请求校验库：声明接受哪些字段，就能得到有类型的值，或者一份结构化的错误列表。没有第三方依赖。'
const summary =
  'request_validation checks requests in Crystal: declare the fields you accept, and get typed values or a list of structured errors. No dependencies.'

// The menus, in both languages: [English, Chinese, page].
const menus: [string, string, [string, string, string][]][] = [
  ['Getting Started', '入门', [
    ['Why request_validation?', '为什么用它？', '/guide/introduction'],
    ['Installation', '安装', '/guide/installation'],
    ['Quick Start', '快速开始', '/guide/quick-start'],
    ['Cheat Sheet', '速查表', '/guide/cheatsheet'],
  ]],
  ['Writing Contracts', '编写契约', [
    ['Fields', '字段', '/guide/fields'],
    ['Types & Conversion', '类型与转换', '/guide/types'],
    ['Constraints', '约束', '/guide/constraints'],
    ['Objects & Arrays', '对象与数组', '/guide/nested'],
    ['Rules', '规则', '/guide/rules'],
  ]],
  ['Using Contracts', '使用契约', [
    ['Reading Input', '读取输入', '/guide/input'],
    ['Results & Errors', '结果与错误', '/guide/results'],
    ['In an HTTP Server', '用在 HTTP 服务里', '/guide/http-server'],
    ['Recipes', '常见写法', '/guide/recipes'],
  ]],
  ['Reference', '参考', [
    ['Error Codes', '错误码', '/reference/errors'],
    ['Field Metadata', '字段元数据', '/reference/metadata'],
    ['Limits', '限制', '/reference/limits'],
  ]],
  ['Help', '帮助', [
    ['FAQ', '常见问题', '/faq'],
    ['Contributing', '参与开发', '/contributing'],
  ]],
]

function navigation(lang: 'en' | 'zh') {
  const zh = lang === 'zh'
  const prefix = zh ? '/zh' : ''
  const t = (en: string, chinese: string) => (zh ? chinese : en)
  return {
    nav: [
      { text: t('Guide', '指南'), link: `${prefix}/guide/introduction`, activeMatch: `^${prefix}/guide/` },
      { text: t('Reference', '参考'), link: `${prefix}/reference/errors`, activeMatch: `^${prefix}/reference/` },
      { text: t('Cheat Sheet', '速查表'), link: `${prefix}/guide/cheatsheet` },
      {
        text: `v${version}`,
        items: [
          { text: t('Changelog', '更新日志'), link: zh ? '/zh/changelog' : `${repo}/blob/main/CHANGELOG.md` },
          { text: t('Releases', '发布版本'), link: `${repo}/releases` },
          { text: t('Contributing', '参与开发'), link: `${prefix}/contributing` },
        ],
      },
    ],
    sidebar: menus.map(([en, chinese, items]) => ({
      text: t(en, chinese),
      items: items.map(([title, chineseTitle, link]) => ({ text: t(title, chineseTitle), link: prefix + link })),
    })),
    editLink: {
      pattern: `${repo}/edit/main/website/:path`,
      text: t('Edit this page on GitHub', '在 GitHub 上编辑此页'),
    },
  }
}

export default defineConfig({
  title: 'request_validation',
  titleTemplate: ':title | request_validation',
  description: summary,
  locales: {
    root: {
      label: 'English',
      lang: 'en-US',
      themeConfig: {
        ...navigation('en'),
        outline: { level: [2, 3], label: 'On this page' },
        footer: {
          message: 'Released under the MIT License.',
          copyright: 'Copyright © Shootingfly and request_validation contributors',
        },
      },
    },
    zh: {
      label: '简体中文',
      lang: 'zh-CN',
      description: summaryZh,
      themeConfig: {
        ...navigation('zh'),
        outline: { level: [2, 3], label: '本页目录' },
        docFooter: { prev: '上一页', next: '下一页' },
        lastUpdated: { text: '最后更新' },
        darkModeSwitchLabel: '外观',
        lightModeSwitchTitle: '切换到浅色',
        darkModeSwitchTitle: '切换到深色',
        sidebarMenuLabel: '菜单',
        returnToTopLabel: '回到顶部',
        langMenuLabel: '切换语言',
        skipToContentLabel: '跳到正文',
        notFound: {
          title: '页面不存在',
          quote: '链接可能写错了，或者页面已经移走。',
          linkLabel: '回到首页',
          linkText: '回到首页',
        },
        footer: {
          message: '基于 MIT 许可证发布。',
          copyright: 'Copyright © Shootingfly 与 request_validation 贡献者',
        },
      },
    },
  },
  base,
  cleanUrls: true,
  lastUpdated: true,
  sitemap: {
    hostname: site,
  },
  head: [
    ['link', { rel: 'icon', type: 'image/svg+xml', href: `${base}logo.svg` }],
    ['link', { rel: 'apple-touch-icon', href: `${base}apple-touch-icon.png` }],
    ['meta', { name: 'theme-color', content: '#2b5fd9' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: 'request_validation' }],
    ['meta', { property: 'og:image', content: `${site}og-image.png` }],
    ['meta', { property: 'og:image:width', content: '1200' }],
    ['meta', { property: 'og:image:height', content: '630' }],
    ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
    ['meta', { name: 'twitter:image', content: `${site}og-image.png` }],
    [
      'script',
      { type: 'application/ld+json' },
      JSON.stringify({
        '@context': 'https://schema.org',
        '@type': 'SoftwareSourceCode',
        name: 'request_validation',
        description: summary,
        url: site,
        codeRepository: repo,
        programmingLanguage: 'Crystal',
        license: 'https://opensource.org/licenses/MIT',
        version,
      }),
    ],
  ],
  // Per-page canonical URL and social preview text, so search engines index
  // the GitHub Pages address rather than any other copy.
  transformHead({ pageData, title, description }) {
    const path = pageData.relativePath.replace(/(^|\/)index\.md$/, '$1').replace(/\.md$/, '')
    const url = site + path
    const pageTitle = pageData.frontmatter.layout === 'home' ? pageData.title : title
    // Changelogs aside, every page exists in both languages.
    const english = path.replace(/^zh\//, '')
    const translated = english !== 'changelog' && pageData.relativePath !== '404.md'
    return [
      ['link', { rel: 'canonical', href: url }],
      ...(translated
        ? ([
            ['link', { rel: 'alternate', hreflang: 'en', href: site + english }],
            ['link', { rel: 'alternate', hreflang: 'zh-CN', href: `${site}zh/${english}` }],
          ] as HeadConfig[])
        : []),
      ['meta', { property: 'og:url', content: url }],
      ['meta', { property: 'og:title', content: pageTitle }],
      ['meta', { property: 'og:description', content: description }],
      ['meta', { name: 'twitter:title', content: pageTitle }],
      ['meta', { name: 'twitter:description', content: description }],
    ]
  },
  markdown: {
    theme: { light: 'github-light', dark: 'github-dark' },
    lineNumbers: false,
    config(md) {
      md.use(groupIconMdPlugin)
      md.use(treePlugin)
    },
  },
  vite: {
    plugins: [
      groupIconVitePlugin({
        customIcon: {
          '.cr': 'vscode-icons:file-type-crystal',
          crystal: 'vscode-icons:file-type-crystal',
          'shard.yml': 'vscode-icons:file-type-yaml-official',
        },
      }),
      llmstxt({ ignoreFiles: ['zh/**'] }), // English only, to keep it short
    ],
  },
  themeConfig: {
    logo: '/logo.svg',
    search: {
      provider: 'local',
      options: {
        miniSearch: {
          options: {
            // The default tokenizer splits on spaces, which Chinese doesn't have.
            // This runs in the browser too, so it can't use anything outside itself.
            tokenize: (text: string) => {
              const words = text.split(/[\n\r\p{Z}\p{P}]+/u).filter(Boolean)
              return words.flatMap((word) => {
                if (!/\p{Script=Han}/u.test(word)) return [word]
                const parts = word.match(/\p{Script=Han}+|[^\p{Script=Han}]+/gu) ?? []
                return parts.flatMap((part) =>
                  /\p{Script=Han}/u.test(part) && part.length > 2
                    ? Array.from({ length: part.length - 1 }, (_, i) => part.slice(i, i + 2))
                    : [part],
                )
              })
            },
          },
        },
        locales: {
          zh: {
            translations: {
              button: { buttonText: '搜索', buttonAriaLabel: '搜索' },
              modal: {
                displayDetails: '显示详情',
                resetButtonTitle: '清除',
                backButtonTitle: '关闭',
                noResultsText: '没有找到',
                footer: { selectText: '选择', navigateText: '切换', closeText: '关闭' },
              },
            },
          },
        },
      },
    },
    socialLinks: [{ icon: 'github', link: repo }],
  },
})
