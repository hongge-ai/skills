# Hongge Skills

Practical agent skills by [hongge-ai](https://github.com/hongge-ai). Install a skill directly with the [Skills CLI](https://github.com/vercel-labs/skills). No manual clone or separate npm package required.

## Install · 安装

```sh
npx skills add hongge-ai/skills --skill windows-green-install
```

Choose your agent when prompted. Add `-g` for a user-wide install. To browse without installing:

按提示选择 AI 助手。加 `-g` 可安装到用户级。只查看可用技能：

```sh
npx skills add hongge-ai/skills --list
```

## [windows-green-install](skills/windows-green-install/SKILL.md)

**Windows · PowerShell 7.2+** · Instructions in Chinese. Inspect packages, stage supported payloads and keep the previous version for rollback. ZIP extraction is built in. NSIS/7z, Inno Setup and MSI require separate trusted extraction tools. Not every installer can be made portable.

> Inspect the installer I attached. Can I run it as a portable app? Don't launch it or change system settings.

**Windows 绿色安装**：先识别，再解包到独立目录。支持升级备份、版本回滚和系统变化对比。安装本技能不会自动安装任何 Windows 软件。暂存目录不是沙箱；应用启动后仍可能写入系统。

> 帮我判断这个安装包能不能绿色安装。先只分析，不运行程序，也不要修改系统设置。

Before extraction, the agent checks the vendor default when available and offers a recommended portable destination, a custom path, or cancellation. 解包前先报告默认位置，支持选择推荐目录、自定义目录或取消。

Choose shortcuts for the current user: Start menu, desktop, both, or neither. Existing links are never overwritten. 可选仅开始菜单、仅桌面、两者或都不创建；未明确选择时不创建，保留已有快捷方式。

## Releases · 仓库版号规则

Use [Actions → Publish skills → Run workflow](https://github.com/hongge-ai/skills/actions/workflows/release.yml) on `main`. No version input is needed. Each release advances the highest stable `vX.Y.Z` tag by one decimal step. Ordinary pushes do not publish releases.

统一使用仓库标签，不单独标注技能版号。只通过上述工作流正式发布，无需手填版本号。每次发版加 `0.0.1`，末两位逢十进一，主版本不限位数。预发布标签不参与计算。示例：`v1.0.0 → v1.0.1`、`v1.0.9 → v1.1.0`、`v1.9.9 → v2.0.0`。不要手工创建标签或重复触发同一次发布。

## Repository layout · 仓库结构

Each skill lives in `skills/<name>/` with its own `SKILL.md` and optional scripts. Review the files before running them. Report issues without including private paths, logs or audit snapshots.
