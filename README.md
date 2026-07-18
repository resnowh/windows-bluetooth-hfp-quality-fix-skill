# Windows Bluetooth HFP Fix

阻止 Windows 游戏或语音软件调用蓝牙耳机麦克风时，把播放音质从高质量立体声切换到低音质 Hands-Free 模式。

该脚本按耳机名称查找 Bluetooth Hands-Free Audio Gateway（HFP AG，服务 UUID `0000111E`），可查看状态、禁用 HFP 或恢复 HFP。它不会硬编码某台电脑的设备实例 ID，也不会修改音频注册表权限。

## 适用场景

- 启动《绝地潜兵 2》等游戏后，蓝牙耳机声音突然变闷、变成电话音质。
- Discord、语音聊天或录音软件启用耳机麦克风后，立体声播放退化。
- Windows 中同时存在正常媒体设备和 `Hands-Free AG` / `Hands-Free` 设备。

这是 Bluetooth Classic HFP 的带宽限制：使用耳机麦克风时，Windows 会进入双向通话模式。禁用 HFP 可以保留高质量播放，但耳机自带麦克风将不可用。请改用电脑麦克风、USB 麦克风或其他输入设备。

## 要求

- Windows 10 或 Windows 11
- Windows PowerShell 5.1 或 PowerShell 7
- 系统提供 `Get-PnpDevice` 和 `pnputil.exe`
- 禁用或恢复设备时使用管理员 PowerShell

## 使用方法

先在普通 PowerShell 中查看匹配结果：

```powershell
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Status
```

确认结果中只有一个目标 `Hands-Free AG` 后，预演禁用操作：

```powershell
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Disable -WhatIf
```

以管理员身份打开 PowerShell，执行禁用：

```powershell
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Disable
```

脚本会再次显示目标并要求确认。如果 `pnputil` 返回 `3010`，操作已经成功，但必须重启 Windows 才能完成。重启后再次运行 `Status`；目标 HFP AG 应显示 `CM_PROB_DISABLED`，正常媒体播放设备应保持可用。

## 恢复耳机麦克风

先预演，再以管理员身份恢复：

```powershell
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Enable -WhatIf
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Enable
```

如果 Windows 要求重启，请重启或断开后重新连接耳机。`Hands-Free AG` 恢复为 `CM_PROB_NONE` 后，耳机麦克风即可再次使用。

## 常见状态

- `CM_PROB_DISABLED`：HFP AG 已禁用，应用无法再触发低音质通话模式。
- `CM_PROB_NONE`：HFP AG 正常启用，应用仍可调用耳机麦克风。
- `CM_PROB_PHANTOM`：禁用 AG 后遗留的休眠 HFP 端点，通常无需处理。
- `3010`：设备操作成功，需要重启。
- `Access denied`：请使用管理员 PowerShell，不要通过取得音频注册表所有权来绕过权限。

脚本只操作同时匹配耳机名称与 HFP AG UUID 的设备。如果没有唯一匹配项，它会停止而不是修改设备。
