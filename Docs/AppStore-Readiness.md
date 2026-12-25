# 知序 iOS 提审准备（2026-12-25，北京）

这是一份提审前检查表，不代表已签名、已在 App Store Connect 创建记录或已提交审核。当前开发分支继续使用用户认可的 unsigned iPhoneOS Release IPA；正式上传由用户后续明确授权，main 不动。

## 已具备（以实际源码 / #793 的构建证据为准）

- Xcode 26.6 / iOS 26 SDK 的设备 Release 构建，iOS 最低 17.0；App 与 Widget 的 ARM64 可执行文件、原生 Metal 和两个离线模型均已打包查验。
- App 的正式 bundle ID 在 `project.yml` 为 `com.focusclock.user.app`，Widget 为同前缀的 `.widget`。已有 App Group、HealthKit、Live Activities 配置；两 target 均含正确命名的 `PrivacyInfo.xcprivacy`，分别声明所用 UserDefaults reason。App manifest 还申报 Other User Content。真实签名和设备权限不由这些源码声明单独证明。
- 默认离线可用；在线模式、健康数据各自独立授权。Mori 外观颜色为本机偏好，实际 #791 二进制包含新偏好 key，沿用主 App 已申报的自身设置 UserDefaults reason，不加入聊天/健康数据处理。Worker 代码没有主动记录请求正文；使用 Cloudflare IP 限流并转发到 DeepSeek。不能仅凭本地代码推断云平台或上游保留策略，也不承诺绝对零收集。

- #791 新增独立本机task/history逐行损坏与重复ID恢复、原字符串备份后才保存，以及widget入队完成仅经应用历史回读成功后ack；真实宿主12未来计划/历史归属重启和两集合恢复已过，不能据此宣称数据断电级持久。正式设备应验证迁移/损坏恢复、部份历史保留，并查实际本App本地完成写失败及现代widget journal失败处理；目前正式签名及提交均未进行。最新#793完整验包135765426字节，主App及Widget ARM64未签名、两份PrivacyInfo及双模型/Metal均实际核验。

- #792 新的专注历史App私有保护文件路径、真实同目录原子替换及临时写同步、原始损坏字节先备份，旧偏好迁移后权威文件优先；真实Mac Host实际损坏/迁移/删除/不可写全部通过。维持专注历史原有系统备份政策（不同于专门备份排除的Mori对话），仅本App保留可选readiness数据，不加入共享Widget journal。#793真实Mac新增8无记录短轮/休息终止、8双写结果、不同ID legacy与queue、损坏key与新owner策略过，实际设备文件保护/开始暂停/终止/断电测试未做，不能宣称完整持久性保证。

## 提审还必须完成

- [ ] Apple Developer 账户、真实团队 ID、App 与扩展的 distribution provisioning/signing、App Group、HealthKit/Live Activities 能力、真实设备签名验证。当前 unsigned IPA 不是可上传 App Store 的签名档案，免费签名不能保证 App Group 跨进程。
- [ ] App Store Connect 产品记录、描述、截图、年龄分级、支持 URL、公开隐私政策 URL、App Privacy 披露与提交时 SDK 要求复核。隐私政策准确说明同意、数据类型、用途、接收方、存储/保留及删除和撤回途径，尤其在线 AI 与健康数据的边界。截图只在用户明确要求时制作；不因这份清单自动启用模拟器。
- [ ] 核实生产 Cloudflare 日志/保留、DeepSeek 隐私/保留、删除请求链路、生产服务认证和配额。不能依赖只按 IP 限流作为商业服务全部保护。正式在线功能仅于实际确实有明确知情同意、经核实策略且通过配置检查时启用。
- [ ] 本轮已实现独立明确确认的本机历史清除、受保护/备份排除的原子存储迁移、失败保留，以及按实际接收方的 v2 明确同意/跨服务历史隔离。真实 Mac Foundation 迁移/清除/损坏及不可写保留、32停靠恢复政策、仅同一接收方 wire 与 Xcode26.6 iPhoneOS Release 已在#791真实CI通过；签名真机核验实际保护/排除属性、断电/锁屏、清除及撤回、以前备份限制与远端数据权利流程仍不可省略。参见 [Worker 与客户端隐私核查](Worker-Privacy-Audit.md)。
- [ ] 实际授权设备验证：计时与后台/重启记录、小组件与灵动岛、健康授权及拒绝、离线模型、在线错误/撤回、真实手势与全部固定动效验收。非模拟器静态检查与编译不等价于这些验证。
- [ ] 准备签名 archive、验证分发包及 App Store Connect 的实际检查结果。用户尚未要求购买或正式发布；不得代替用户付款、上传提交或改 main。

## 官方要求（2026-12-25 核查，正式提审前复核）

- [当前上传最低 Xcode 26 / iOS 26 SDK 要求](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)
- [Apple App Store 提交要求](https://developer.apple.com/app-store/submitting/)（2027 年 4 月起 SDK 27 等后续要求，以提交日公告为准）
- [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)：5.1.2 第三方 AI 的个人数据分享及明确同意，5.1.3 健康数据限制。
- [Apple App Privacy 管理与公开隐私政策](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)
- [WidgetKit/App Intents 官方交互与进程规则](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities)：LiveActivityIntent 在 App 进程执行；Widget 参数在渲染创建时须赋值，动作结果交由真实共享数据。
- [Privacy Manifest 文件名规范](https://developer.apple.com/documentation/BundleResources/privacy-manifest-files?changes=_9__2)
