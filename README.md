# JIT Test Client

JIT RPOQ 的测试客户端：一个「假装自己是游戏」的小应用，用来验证 JIT RPOQ 1.5.0 起支持的「应用主动申请 JIT」链路。

它自己不含任何 JIT 能力，只负责发起申请、接住回跳、把过程显示出来。

## 基本信息

| 项目 | 值 |
| --- | --- |
| Bundle ID | `com.rpoq.jittest` |
| 回跳 scheme | `jittest` |
| 最低系统 | iOS 17.0 |
| 构建 | XcodeGen + GitHub Actions（macos-15） |

## 它能做什么

- **申请开启 JIT**：拼接 `jitrpoq://enable?bundle=com.rpoq.jittest&name=...&from=JITTestClient&back=jittest://jit-done` 并跳转
- **参数调试**：开关自动回跳、要求脚本、内置 jit26；自定义脚本以 Base64 经 `script64` 发送
- **对照模式**：「仅启动应用」走 `jitrpoq://launch`；「旧式链接」只带 `bundle`，复现 1.4.x 的降级行为
- **安装检测**：跳转前用 `canOpenURL("jitrpoq://")` 判断启动器是否存在
- **回跳记录**：`jittest://jit-done` 收到即计数，并保留原始 URL
- **链接预览**：界面上直接显示当前拼出的链接，可复制

## 申请链接格式

```
jitrpoq://enable?bundle=<目标应用 bundle>&name=<显示名称>&from=<来源标识>&back=<回跳地址>
```

可选参数：

| 参数 | 说明 |
| --- | --- |
| `script64` | Base64 编码的内联 JS，启动器优先执行 |
| `script` | URL 编码的内联 JS |
| `scriptname` | 内置脚本名，如 `jit26` |
| `require_script` | 设为 `1` 表示必须执行脚本 |
| `auto` | 设为 `0` 关闭自动回跳 |

## 依赖

需要在同一台设备上安装 JIT RPOQ 1.5.0 及以上，并已导入配对文件、连上 LocalDevVPN，否则申请会在对应阶段失败。

## 许可

MIT，见 LICENSE。
