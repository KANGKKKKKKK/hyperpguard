感谢您使用 HyperPGuard。

这一版只有一件事：**换签名密钥**。功能与 2.0.4 完全一致。

## 为什么要换

2.0.4 及更早的版本用仓库里自带的 `debug.keystore` 签名，而这个文件一直是公开的（口令也写在公开的 `build.sh` 里）。签名在 Android 上就是「更新身份」——拿到密钥的人可以签一个版本号更高的包，系统会当成同签名升级接受；本模块装上后作用域覆盖 21 个系统应用进程，这个风险不该留着。

2.1.0 起改用只在本地与 CI Secret 里存在的 release keystore，仓库里不再放可用密钥。

## 升级方式（必须卸载重装）

签名变了，**不能覆盖安装**，系统会报签名不一致：

1. 记下当前开关状态（或先用「配置导入导出」导出一份到 Download）
2. 卸载旧版 HyperPGuard（`pm uninstall -k` 保留数据的路径也行）
3. 安装 2.1.0
4. 打开 LSPosed，把 HyperPGuard 的模块开关重新打开（重装后它是关的）
5. 直接打开 HyperPGuard：首次打开会自己向 LSPosed 请求全部作用域，LSPosed 管理器随后弹一条通知，点确认即可
6. 回模块点一次「重启」或「全部重启」，让目标进程重新注入

## 卸载会丢什么、不会丢什么

- **不会丢**：开关配置。模块把配置写在系统设置 `Settings.Global` 的 `hyperpguard_conf` 里，`Config.get` 在本地 SharedPreferences 缺失时会回落到它，卸载应用不会清系统设置。
- **会丢**：LSPosed 里的模块开关（重装后是关的，需要手动打开）。作用域不用逐个勾：打开应用时它会自己请求全部作用域，LSPosed 弹通知确认即可。
- **会丢（普通卸载时）**：界面本地的 SharedPreferences（`shared_prefs/pg.xml`，UI 侧的读写缓存）。它不是权威源，卸载后由 `Settings.Global` 的 `hyperpguard_conf` 回填；用 `pm uninstall -k` 时连这份缓存也保留。`自定义规则` 若只存在本地副本，请先用导出功能备份。

## 风险提示

只要有人用公开的旧密钥做出仿冒包并发到第三方渠道，装了旧版的用户就可能被当成正常升级装上。**只从本仓库 Releases 或 LSPosed 索引仓下载**；2.1.0 之后证书指纹变为：

```
SHA-256: 78:E4:B8:7D:66:62:81:75:D1:D3:B1:90:14:BA:7E:A8:A3:DC:75:9B:58:C5:06:75:15:F2:DB:DD:98:17:27:AF
```

可用 `apksigner verify --print-certs HyperPGuard.apk` 核对。

全部提交：https://github.com/vivibibi30/hyperpguard/compare/v2.0.4...v2.1.0
