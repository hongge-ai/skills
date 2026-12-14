---
name: windows-green-install
description: Inspect Windows installers and stage portable apps without running setup. Use for portable installation, upgrades and rollback on Windows. Windows 绿色安装、免安装解包、portable 部署、批量识别安装包、绿色升级及版本回滚。用户要求直接解压、不注册到 Windows 或不走安装器时使用。默认只识别，不运行安装器或改系统设置。
---

# Windows 绿色部署 v2

用 PowerShell 7.2+。按用户指定范围操作；分析请求只分析。部署前确认用户指定的父目录，不假设盘符。所有示例变量替换为实际路径，$s 指本技能 scripts 绝对目录。只使用本地可信、无链接的父目录。绝不执行安装器（包括 /layout、静默、管理安装），不提权、不注册协议、不改 ACL、服务、任务、PATH、防火墙，不删除快捷方式或更新组件，不自动下载工具。不强杀、不截全屏、不读取用户配置、令牌、私密日志。遇到必须注册、安装驱动或服务、来源可疑或布局无法确认，停止并解释。

## 1 只读识别

优先官方便携发行版，用户指定源时不擅自替换。检查发行来源、Authenticode 签名、厂商发布的散列和目标架构；自算散列只用于追踪，不证明可信。批量用 `& "$s\package.ps1" -Path @($pkg1,$pkg2)`。Hint 是文件头与前 4 MiB 特征推断，不是最终格式。Burn、Squirrel 外壳、MSIX、未知 PE 仅提示，建议找独立版；不要把商店存根当应用。

## 2 暂存，不覆盖

先核对原目录和空间（包括展开大小、缓存和备份）。禁止不可信包；暂存不是沙箱。先用可信工具列清单，拒绝异常路径、链接、重复覆盖、异常展开体积和不明确的多架构。不要把安装包作为工具。工具路径必须来自可信安装位置；校验工具和同目录依赖，工具 SHA256 对照独立可信清单，不要临时自算后作为信任依据。

```powershell
$r = & "$s\package.ps1" -Path $pkg -StageParent $parent # ZIP 内置
# 非 ZIP 改用以下命令；7z/NSIS 用 7z.exe，Inno 用匹配版本 innoextract，MSI 用 lessmsi
$r = & "$s\package.ps1" -Path $pkg -StageParent $parent -Tool $trustedExe -ToolSHA256 $trustedHash
$stage = Split-Path $r.Tree
```

二选一。NSIS 只自动识别插件目录中唯一的 app*.7z；多选时加 -Payload 准确文件名，确认架构。普通 NSIS 只留外层供检查。MSI 保留 SourceDir；Inno 保留全部分支，遇到 code$ 占位名或需合并的虚拟目录停止自动发布。不要按体积选入口、拍平或擅自改名。核实包内主程序版本、PE 架构、签名、依赖、相对路径与厂商说明。不要把解出文件当成功。

## 3 首次启动前先审计

用户不允许系统写入时，禁止在宿主试运行，使用已有隔离环境或仅交付暂存结果。仅授权测试可信主程序时继续。优先官方便携数据开关，禁止假设通用参数有效。检查更新策略，保留安全更新；可能调用安装器则提示风险，优先官方便携更新或手动升级，不保证改名能禁用更新。

```powershell
$baseline = Join-Path $stage 'before.json'
& "$s\audit.ps1" -App $name -Before $baseline
# 经授权后手动启动，验证主要功能，正常退出，再次启动并退出
& "$s\audit.ps1" -App $name -Compare $baseline
```

已知协议时两次均加 -Scheme 实际协议名。GUI 由用户确认窗口和基本功能，CLI 用厂商文档的无副作用版本命令；已有实例转交不算成功。仅在明确要求时抓目标窗口。审计仅比较常见系统项目摘要、匹配 AppData 目录名和指定协议，不覆盖所有键值、文件、延迟任务或其他账户；变化不等于归因，未知不能判干净。发现变化只报告，不自动清理。检查是否记录绝对路径，搬移会失效时不要发布。

## 4 发布与升级

仅在验证通过、进程已退出、入口明确、用户接受影响后传 -Verified。这是人工确认，不是自动测试。Name 用中文、英文、数字、下划线或连字符，Entry 是相对 tree 的主 exe。仅在用户要求升级且已确认旧数据备份与迁移方案时加 -Upgrade。旧版非受管目录不覆盖；新旧目录完全分离，便携数据不会自动合并。先核对源、入口和目标解析后的绝对路径。不要并发操作同一目标。

```powershell
$result = & "$s\release.ps1" -Parent $parent -Name $name -Stage $stage -Entry $entry -Verified
$result
```

发布后在最终路径复验并重新对比原基线。保存返回的 Backup 目录名。需要回滚时确认备份和当前目录归属，退出应用后执行 `& "$s\release.ps1" -Parent $parent -Name $name -Rollback $backupName`，当前目录也保留为新备份。两次目录重命名不是原子事务；中断后检查目标和备份，不盲目重试。回滚不恢复外部数据或系统设置。首次发布失败保留现场。仅在确认归属和绝对路径后清理本次临时文件，保留备份和用户数据。

## 5 交付

报告来源、版本、散列、入口、验证范围、审计差异/未知项、数据目录、更新和删除方式、备份位置。发布目录 .green.json 记录来源及入口；不要将其当可信签名。分级：A+ 已验证数据随目录迁移；A 官方免安装；B 解包可运行；C 有运行期系统集成；D 必须安装。不足以判断时写未验证。卸载前退出并备份数据，外部配置不自动删除。旧版已设置的协议限制不自动解除，单独核查。
