<div align="center">

# MHST3 Normal Monsties Size

</div>

<div align="center">

[![Static Badge](https://img.shields.io/badge/Nexusmods-Normal%20Monsties%20Size-%23d28934?style=for-the-badge)](https://www.nexusmods.com/monsterhunterstories3twistedreflection/mods/172) ![Dynamic JSON Badge](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Fdzxrly%2FMHST3-NormalOtomonScale%2Fmain%2Fversion.json&query=%24.version&style=for-the-badge&label=VERSION) [![GitHub License](https://img.shields.io/github/license/dzxrly/MHST3-NormalOtomonScale?style=for-the-badge)](https://github.com/dzxrly/MHST3-NormalOtomonScale/blob/main/LICENSE)

</div>

<div align="center">

<a href="https://github.com/dzxrly/PyREUser3">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/dzxrly/PyREUser3/branding/powered-by-pyreuser3-dark.svg">
    <img alt="Powered by PyREUser3" src="https://raw.githubusercontent.com/dzxrly/PyREUser3/branding/powered-by-pyreuser3-light.svg">
  </picture>
</a>

</div>

> [!CAUTION]
> Please backup your save before using! / 警告：使用前请备份存档！

A mod for `Monster Hunter Stories 3` that keep all monsties in normal size. / 用于`怪物猎人物语3`的锁定随行兽为正常体型MOD。

> [!NOTE]
> The mod now comes in two variants. They are **mutually exclusive alternatives**. Please choose ONLY ONE version to install. / 
> 此 MOD 现在提供两个独立的变体版本。它们是**二选一**的关系，请仅挑选其中**一个**压缩包进行安装即可。
>
> 1. **Normal Version (`NormalOtomonScale_v...zip`)**: Keeps all monsties at standard 1.0x size. / 基础版本：将所有随行兽体型锁定为标准的 1.0 倍。
> 2. **With Enemy Size (`NormalOtomonScale_with_enemy_size_v...zip`)**: Calculates and applies original wild enemy scaling. / 应用敌人缩放版本：根据野外同类怪物的体型缩放数据，计算并应用不同的体型比例。
>
> In either version, ride a Monstie and open **Normal Monsties Size** in REFramework to adjust its camera offset and distance. Action fine-tuning adds extra offsets on top, and aiming always includes the general offset while remaining individually adjustable. The UI follows the game's text language (Japanese, English, Korean, Traditional/Simplified Chinese) and falls back to English. Click **Save all** to write `reframework/data/NormalOtomonScale/camera.json`.
>
> 两个版本都支持自定义骑乘视角。骑上随行兽后，打开 REFramework 的 **随行兽正常体型** 面板调整左右、高度与距离。动作微调会在通用偏移上额外叠加，瞄准也会始终叠加通用偏移并可单独微调。界面随游戏文本语言切换（日/英/韩/繁/简），其他语言回退英文。点击**保存全部**，设置会写入 `reframework/data/NormalOtomonScale/camera.json`。

---

## Requirements:

- [REFramework](https://github.com/praydog/REFramework-nightly/releases) (≥ Nightly 01298)
- Ensure that the **LooseFileLoader** feature is enabled in REFramework to load native files.

## Mod Download:

[https://github.com/dzxrly/MHST3-NormalOtomonScale/releases/latest](https://github.com/dzxrly/MHST3-NormalOtomonScale/releases/latest)

## How To Install:

1. Install [REFramework](https://github.com/praydog/REFramework-nightly/releases) and enable **LooseFileLoader**.
2. Download **one** zip file, either Normal Version or With Enemy Size.
3. Uninstall the old version before upgrading. For manual upgrades, remove only the old mod's `WOt*_CameraParam.user.3` files. Keep other mods and your settings.
4. Install with Fluffy Mod Manager (recommended) or merge both `natives` and `reframework` from the zip into your Monster Hunter Stories 3 **root directory**.

---

## 前置：

- [REFramework](https://github.com/praydog/REFramework-nightly/releases) （≥ Nightly 01298）
- 请确保在 REFramework 的设置中开启了 **LooseFileLoader** 功能，以允许加载 Native 文件。

## MOD下载:

[https://github.com/dzxrly/MHST3-NormalOtomonScale/releases/latest](https://github.com/dzxrly/MHST3-NormalOtomonScale/releases/latest)

## 安装方式：

1. 安装 [REFramework](https://github.com/praydog/REFramework-nightly/releases) 并开启 **LooseFileLoader** 功能。
2. 从基础版和敌人体型版中**选择一个**下载。
3. 升级前先卸载旧版。若之前是手动安装，只移除属于旧版 MOD 的 `WOt*_CameraParam.user.3` 文件，保留其他模组和用户设置。
4. 推荐使用 Fluffy Mod Manager 安装。手动安装时，将压缩包中的 `natives` 和 `reframework` 两个目录都合并到游戏**根目录**。

---

## Local Build / 本地构建

This section is only for building from source. Regular players should follow the installation steps above.

本节仅适用于从源码本地构建。普通玩家请按上方安装方式操作。

Run the following command from the project root directory to install dependencies from `src/requirements.txt`.

在项目根目录执行以下命令，从 `src/requirements.txt` 安装依赖。

```sh
python -m pip install -r src/requirements.txt
```

Prepare a type dump file at `src/data/il2cpp_dump.json` that matches the current game data. Keep the file if it already exists. If it is missing and GitHub CLI is configured, you can run `python src/tools/build_data.py download`. That command overwrites any existing file at the same path.

准备与当前游戏数据匹配的类型转储文件 `src/data/il2cpp_dump.json`。如果该文件已经存在，请直接保留。如果文件缺失且已配置 GitHub CLI，可以运行 `python src/tools/build_data.py download`。该命令会覆盖同路径下的已有文件。

Prepare two different empty output directories, such as `.temp/normal` and `.temp/enemy`, and run the commands you need from the project root directory.

准备两个不同的空输出目录（例如 `.temp/normal` 和 `.temp/enemy`），在项目根目录按需执行以下变体命令。

```sh
# Normal / 基础版
python src/normal_otomon_body_scale.py --natives src/data/unpak/natives --output .temp/normal --scale 1.0

# With Enemy Size / 敌人体型版
python src/normal_otomon_body_scale.py --natives src/data/unpak/natives --output .temp/enemy --scale 1.0 --apply-enemy-scale --json-dir src/data/json
```

Each command generates only `natives/` and `reframework/autorun/` (including `NormalOtomonScale/defaults.lua`) in its output directory. The full release package additionally includes `cover.png` and `modinfo.ini` for Fluffy Mod Manager.

每条命令只会在对应的输出目录中生成 `natives/` 和 `reframework/autorun/`（含 `NormalOtomonScale/defaults.lua`）。完整安装包还会额外包含供 Fluffy Mod Manager 使用的 `cover.png` 和 `modinfo.ini`。

---

<div align="center">

## Contributors

<a href="https://github.com/dzxrly/MHST3-NormalOtomonScale/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=dzxrly/MHST3-NormalOtomonScale" />
</a>

</div>
