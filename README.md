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

## Repository layout · 仓库结构

Each skill lives in `skills/<name>/` with its own `SKILL.md` and optional scripts. Review the files before running them. Report issues without including private paths, logs or audit snapshots.
