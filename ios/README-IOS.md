# Reloc iOS 套壳 IPA（未签名）

把 Reloc2 的 Go 代理核心用 gomobile 内嵌进 SwiftUI App，
在本机 127.0.0.1:8463 启动代理、127.0.0.1:8464 提供选点页。

## 构建

GitHub Actions（macos runner）自动构建未签名 IPA：
Actions → Build unsigned IPA → 下载 artifact `Reloc-unsigned-ipa`。
本地有 Mac 时：`sh ios/scripts/prepare-mobile.sh` 后按 workflow 步骤执行。

## 安装（必须签名）

未签名 IPA 不能直接装。三种方式：
- 免费 Apple ID 自签（AltStore / SideStore / 爱思助手）：7 天过期，需续签
- 巨魔 TrollStore（系统版本需支持）：永久
- 付费开发者证书（$99/年）：1 年

## 使用

1. 打开 App 点「启动代理」，保持前台
2. 设置 → Wi-Fi → (i) → 配置代理 → 手动：127.0.0.1，端口 8463
3. 回 App 打开选点页选点储存，按提示刷新定位
4. 用完把配置代理改回关闭

## 限制（如实说明）

- iOS 后台挂起：App 切后台/锁屏后不久代理会中断，
  刷新定位期间需保持 App 前台；这不如服务器/软路由部署稳定
- 蜂窝网络下 Wi-Fi 手动代理不生效，只能在 Wi-Fi 下用
- 仅改 Wi-Fi/基站网络定位，不是 GPS；室外 GPS 强时回真实位置
- 已修复 CVE-2026-114015 的 iOS（27.3.1 / 18.7.13 / 17.7.12 起）不可用
- 仅限自己拥有或获授权的设备与网络
