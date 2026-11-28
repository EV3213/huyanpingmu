# iPhone / iPad 免费安装教程（免签侧载 · 不需要付费开发者账户）

iOS 不像 Android 能直接装 APK：所有 App 都必须经过签名才能装到真机上。
但我们完全可以用**免费的 Apple ID** 来签名——不需要 ¥688/年的开发者账户。

整套流程：**GitHub Actions 云端编译 → 下载免签 ipa → 用自己的 Apple ID 签名 → 装进 iPhone / iPad**。

---

## 第一步：下载免签 ipa（不用 Mac 也行）

编译在 GitHub 的免费云端服务器上完成，任何人都能拿到产物：

1. 打开仓库的 Actions 页面：<https://github.com/EV3213/huyanpingmu/actions/workflows/ios.yml>
2. 点最新一次成功（绿色 ✓）的运行，拉到页面底部 **Artifacts** 区
3. 下载 **EyeGuard-unsigned-ipa**（这是一个 zip，解压得到 `EyeGuard-unsigned.ipa`）

> 没登录 GitHub 的话，下载 artifact 前会要求先登录（免费注册即可）。

---

## 第二步：选一种签名方式

免签 ipa 本身**装不上手机**，需要用你自己的 Apple ID 签一次名。三种方式任选：

### 方式 A：爱思助手（Windows 电脑，最简单，推荐）

1. 电脑上装「爱思助手」（<https://www.i4.cn>），用数据线连接 iPhone / iPad
2. 打开「应用游戏 → 正版应用」页面右侧的「**自签/安装本地应用**」
3. 选择 `EyeGuard-unsigned.ipa`，签名方式选「Apple ID 自签」
4. 输入你的 Apple ID 账号密码（爱思用它向 Apple 申请免费证书），点安装
5. 装完后在手机上：**设置 → 通用 → VPN 与设备管理** → 信任你的 Apple ID 证书

### 方式 B：Sideloadly（Windows / macOS）

1. 下载 <https://sideloadly.io>，数据线连接设备
2. 把 ipa 拖进窗口，填入你的 Apple ID，点 Start
3. 装完后同样要在 **设置 → 通用 → VPN 与设备管理** 里信任证书

### 方式 C：AltStore（后续可自动续签，略折腾）

1. 电脑装 AltServer，手机装 AltStore（同一路自签流程）
2. 手机和电脑连同一 Wi-Fi，把 ipa 通过 AltStore 安装
3. 优点：电脑开着时，AltStore 会在 7 天到期前**自动续签**，不用每周手动重装

---

## 重要须知

| 事项 | 说明 |
|---|---|
| 有效期 | 免费 Apple ID 签名 **7 天过期**，过期后 App 打不开，重新签一次即可（数据和设置还在） |
| 设备数量 | 一个免费 Apple ID 最多同时签 3 个 App，7 天内最多签 10 次 |
| 账号安全 | Apple ID 只用于向苹果申请证书；建议专门注册一个普通 Apple ID 来签名，不要用主账号 |
| iPad 版 | iPadOS 版本用同一份 ipa 流程，如需独立大屏包，改 `platforms/ipados/project.yml` 后同样走 Actions |
| 摄像头权限 | 首次打开选允许；拒绝也能用（自动降级为纯计时模式） |
| 后台限制 | iOS 系统限制：App 退到后台后检测暂停，改为本地通知提醒 |

---

## 常见问题

**Q：提示「无法验证应用」/「未受信任的开发者」？**
设置 → 通用 → VPN 与设备管理 → 找到你的 Apple ID → 点「信任」。

**Q：7 天到了打不开？**
不用卸载，用爱思 / Sideloadly 对**同一个 ipa 重新签一次名再装**即可。App 沙盒数据不会丢。

**Q：爱思签名报错 -402620395 / 证书下载失败？**
苹果免费证书名额紧张，换个时段重试，或在爱思里换一个 Apple ID。

**Q：想彻底不折腾？**
等以后上 TestFlight（需要 ¥688/年 开发者账户），届时一个链接就能装，90 天自动续。
