const fileList = [
  'index.md',

  // 指南
  'guide/integration.md',
  'guide/quickstart.md',
  'guide/calling.md',
  'guide/advanced.md',
  'guide/changelog.md',

  // API
  'api/index.md',
  'api/callkit-client.md',
  'api/configuration.md',
  'api/listener.md',
]

export default {
  product: 'callkit-harmonyos',
  entries: fileList.map(file => ({
    from: `docs/${file}`,
    to: `callkit-harmonyos/${file}`,
  })),
  versionFiles: {
    chatcallkit: 'chatcallkit/oh-package.json5',
  },
  locale: {
    label: '音视频 CallKit (HarmonyOS)',
    themeConfig: {
      nav: [
        { text: '首页', link: '/callkit-harmonyos/', activeMatch: '^/callkit-harmonyos/$' },
        { text: '指南', link: '/callkit-harmonyos/guide/quickstart', activeMatch: '^/callkit-harmonyos/guide/' },
        { text: 'API', link: '/callkit-harmonyos/api/', activeMatch: '^/callkit-harmonyos/api/' },
        { text: 'GitHub', link: 'https://github.com/Easemob-Community/easemob-chatcallkit-harmonyos' },
      ],
      sidebar: {
        '/callkit-harmonyos/guide/': [
          {
            text: '开始',
            items: [
              { text: '接入方式与环境', link: '/callkit-harmonyos/guide/integration' },
              { text: '快速开始', link: '/callkit-harmonyos/guide/quickstart' },
            ],
          },
          {
            text: '功能指南',
            items: [
              { text: '单聊与群聊通话', link: '/callkit-harmonyos/guide/calling' },
            ],
          },
          {
            text: '进阶',
            items: [
              { text: '自定义 RTC 与事件监听', link: '/callkit-harmonyos/guide/advanced' },
            ],
          },
          {
            text: '更新日志',
            items: [
              { text: '查看更新日志', link: '/callkit-harmonyos/guide/changelog' },
            ],
          },
        ],
        '/callkit-harmonyos/api/': [
          { text: 'API 总览', link: '/callkit-harmonyos/api/' },
          { text: 'CallKitClient 核心 API', link: '/callkit-harmonyos/api/callkit-client' },
          { text: '配置 CallKitConfig', link: '/callkit-harmonyos/api/configuration' },
          { text: '回调与枚举', link: '/callkit-harmonyos/api/listener' },
        ],
      },
      editLink: {
        pattern: ({ relativePath }) => {
          if (!relativePath.startsWith('callkit-harmonyos/'))
            throw new Error(`No CallKit HarmonyOS source mapping for ${relativePath}`)
          return `https://github.com/Easemob-Community/easemob-chatcallkit-harmonyos/edit/dev/docs/${relativePath.slice('callkit-harmonyos/'.length)}`
        },
        text: '在 GitHub 上编辑此页',
      },
    },
  },
}
