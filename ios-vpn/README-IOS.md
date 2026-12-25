# Reloc iOS VPN 模式套壳 IPA（未签名）

Packet Tunnel 扩展内嵌 Reloc2 Go 核心，隧道只通过
NEProxySettings 发布全系统代理设置：仅 5 个定位域名
（gs-loc.apple.com 等）走扩展内 127.0.0.1:8463 本地 MITM 代理，
其余流量直通，不读数据包。Wi-Fi 与蜂窝下都生效，
无需手动配置 Wi-Fi 代理；扩展由系统常驻，不怕 App 切后台。

## 签名门槛（关键，如实说明）

- 必须带 entitlement：`com.apple.developer.networking.networkextension`
  = `packet-tunnel-provider`（主 App 与扩展都要），
  外加 App Groups `group.com.zhanghhua.reloc` 共享坐标文件。
- **免费 Apple ID 自签带不了这个 entitlement**：个人团队不开放
  NetworkExtension 能力，AltStore/SideStore/爱思重签后 VPN 起不来
  （装得上、点启动报错）。这点和 Wi-Fi 代理版不同。
- **付费开发者账号（$99/年）**：在开发者后台给两个 App ID 开
  Network Extensions + App Groups，生成描述文件后签名即可用，
  有效期 1 年；上架 App Store 还需公司账号（Guideline 5.4），
  个人自用签名不受此限。
- **巨魔 TrollStore**（系统版本需支持）：可带任意 entitlement
  永久安装，VPN 模式可用，是免费路线里唯一能跑通的。

## 构建

GitHub Actions（macos runner）构建未签名 IPA，artifact
`Reloc-vpn-unsigned-ipa`。未签名 IPA 不能直接装，
按上面签名门槛选方式。本地无 Mac 未实际编译验证，
首次构建可能需微调 gomobile 接口名与扩展嵌入路径。

## 使用

1. 打开 App 点「启动 VPN」，首次系统弹窗点允许
2. 打开选点页（扩展提供 127.0.0.1:8464）选点储存，刷新定位
3. 用完点「停止 VPN」

## 与 Wi-Fi 代理版区别

| | Wi-Fi 版 | VPN 版 |
|---|---|---|
| 蜂窝网络 | 不生效 | 生效 |
| 手动改代理 | 每次要改/关 | 不用 |
| 后台 | App 切后台代理中断 | 扩展常驻 |
| 免费自签 | 可用（7 天） | 不可用，需付费账号或巨魔 |

## 限制

- 仅改 Wi-Fi/基站网络定位，不是 GPS
- 已修复 CVE-2026-114015 的 iOS 不可用
- 与其他 VPN 互斥，同时只能开一个
- 仅限自己拥有或获授权的设备与网络
