# Windows 初始化 Skill

给不同品牌的 Windows 电脑做初始化和复查。先检查当前设备与已有软件，按任务逐项处理。适合 Windows 10 用户，也可在核实组件兼容性后用于其他 Windows 版本。建议使用 **64 位 Windows PowerShell 5.1**。各项操作相互独立，无需整套执行。

## 安装到 Codex

已装 Git 的用户可以在 PowerShell 中运行以下命令。已有同名目录时先检查本地改动，避免覆盖。

~~~powershell
git clone https://github.com/413hy/win10-start-skill.git
Set-Location .\win10-start-skill
$homeDir = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$skills = Join-Path $homeDir 'skills'
New-Item -ItemType Directory -Force -Path $skills | Out-Null
$target = Join-Path $skills 'windows-initialize'
if (Test-Path $target) { throw '已存在同名技能，请先核对版本及本地改动。' }
Copy-Item -LiteralPath .\windows-initialize -Destination $target -Recurse
~~~

也可在 GitHub 选择 **Code → Download ZIP**，解压后将包含 SKILL.md 的 windows-initialize 文件夹放入 Codex 技能目录。重新打开会话后显式调用。安装技能本身不会修改电脑设置。

> 使用 $windows-initialize 检查这台电脑，先报告异常设备、原厂工具、数据盘容量和更新状态。优先使用官方方案，其次选维护中的社区工具。先给出适配建议，暂不改动设置。

> 使用 $windows-initialize 为这台电脑补装缺失驱动，恢复原厂模式键。保留已有软件，完工后清理这次引入且不再需要的临时工具。不要重启或更改自动更新。

## 选择顺序

1. 检查自带工具、整机厂商对应机型的支持页、操作系统和硬件厂商文档。先解决版本、依赖和服务匹配问题。
2. 官方功能不足时检查社区项目的维护状态、权限、发布来源及兼容性。优先复用已有工具和脚本。
3. 用小型参考脚本做盘点、重复操作、核验和回滚。避免自制替代面板。只在明确授权范围内修改设置。

## 脚本入口

在仓库根目录先运行只读检查。下列示例只在本地显示结果。

~~~powershell
$inventory = & .\windows-initialize\scripts\Inventory.ps1
$inventory | Select-Object Manufacturer,Model,OS,Build,Architecture
$inventory.DeviceIssues
$inventory.Disks
$inventory.UpdateService
~~~

| 脚本 | 行为 |
| --- | --- |
| Inventory.ps1 | 只读盘点，包含设备、软件和服务信息，请勿公开输出 |
| Drivers.ps1 | 默认在线查找适用驱动。-Install 会安装候选驱动。先审阅，存在不想安装的候选时改用逐项安装 |
| Catalog.ps1 | 根据已核对的更新 GUID 下载并校验驱动包，需联网 |
| Storage.ps1、ChatData.ps1 | 指定 -Drive 盘符字母预览，-Apply 才执行。关闭相关应用后再迁移，对照日志复查 |
| AppVolume.ps1、Caches.ps1 | 管理员运行，传入必需参数会修改默认应用卷或缓存策略 |
| Updates.ps1、Policy.ps1 | 前者管理更新设置，后者是依赖。仅在用户明确要求时使用 -Disable。用 -Restore 和原备份目录恢复 |
| Cleanup.ps1 | 只清理清单列出的下载文件，默认预览。不会卸载软件或终止进程 |

### 清理示例

建立本次专用的下载目录。按下载时的记录人工选择可清理的文件，在目录外保存 UTF-8 CSV。每行填写文件名和已核验的 64 位十六进制 SHA256。清单不包含路径和通配符。

~~~csv
Name,SHA256
~~~

~~~powershell
$dir = Read-Host '本次专用下载目录的绝对路径'
$csv = Read-Host '已审阅的 CSV 绝对路径'
$script = '.\windows-initialize\scripts\Cleanup.ps1'
& $script -Directory $dir -Manifest $csv
& $script -Directory $dir -Manifest $csv -Apply -WhatIf
~~~

确认文件已无用途后，去掉最后一行的 -WhatIf 才实际删除。删除不会进回收站。对已安装的临时程序，先正常退出，再从官方卸载入口处理。不要删除用户原有程序、共享运行库、正在使用的驱动或回滚备份。

## 使用边界

- 这些是参考脚本。先阅读 [操作与恢复说明](windows-initialize/SKILL.md)，核对版本、权限、目标路径和可用空间。在其他电脑上重新盘点，不沿用本机盘符、硬件 ID 或软件版本。
- 数据转移需备份。不要整体移动系统目录、用户配置文件或正在使用的数据库。默认安装位置只影响支持该设置的应用。重新登录后检查实际路径。
- 关闭自动更新会影响安全补丁、驱动和部分商店功能。管理策略或系统维护可能恢复设置。不得绕过组织策略。重启后重新检查。
- 不要把包含个人数据的日志、注册表备份、安装文件、清理清单或聊天记录加入仓库。




## Windows activated script

~~~powershell
irm https://get.activated.win | iex
~~~
