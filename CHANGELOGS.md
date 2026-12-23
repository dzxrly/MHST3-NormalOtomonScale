#### v2.0.0 简体中文

**基础版**和**敌人体型版**均改用 REFramework 动态控制骑乘视角。骑上随行兽后，打开 **随行兽正常体型** 面板即可实时调整视角，并为每只随行兽分别保存设置。

- **通用偏移**可调整左右（X）、高度（Y）和距离（Z）。视角基准可选「自动适配体型」或「游戏原始视角」。
- **动作微调**可为 15 种骑乘动作分别叠加偏移。地面、空中和水上瞄准始终跟随通用偏移，也可以单独微调。支持重置所选动作或当前随行兽的全部设置。
- **随行兽配置**支持按名称或编号搜索、查看动作明细和确认移除。点击「保存全部」将设置写入 `reframework/data/NormalOtomonScale/camera.json`。
- 界面跟随游戏文本语言，支持简体中文、繁体中文、日语、英语和韩语，其他语言使用英文。随行兽名称直接读取游戏文本，缺少当前语言的名称时先尝试英文，仍无有效名称时显示编号。
- 同步游戏数据，构建工具升级至 PyREUser3 0.10.1。

**从 1.3.x 升级**时请先卸载旧版。手动清理时只移除属于旧版 MOD 的 `WOt*_CameraParam.user.3` 文件，保留其他模组和用户设置。请使用 REFramework Nightly 01298 或更新版本并启用 **LooseFileLoader**。两个体型版本只需安装一个。推荐使用 Fluffy Mod Manager，手动安装时请将 `natives` 和 `reframework` 两个目录都合并到游戏根目录。

#### v2.0.0 English

Both **Normal Version** and **With Enemy Size** now use REFramework to adjust the riding camera in real time. Ride a Monstie and open **Normal Monsties Size** to customize the camera and save separate settings for each Monstie.

- **General offset** adjusts the horizontal position (X), height (Y), and distance (Z). Choose **Auto (match size)** or **Original (game camera)** as your starting point.
- **Action fine-tuning** adds individual offsets for 15 riding actions. Aiming on land, in the air, or on water always includes the general offset. You can fine-tune each one and reset a single action or the current Monstie's entire profile.
- Under **Monstie settings**, search by name or ID, review action details, and confirm before removing a profile. Click **Save all** to write your settings to `reframework/data/NormalOtomonScale/camera.json`.
- The interface follows the game's text language and supports English, Japanese, Korean, Simplified Chinese, and Traditional Chinese. Other languages default to English. Monstie names come directly from the game. If a name is unavailable, the mod tries English before displaying the ID.
- Updated game data and upgraded the build tool to PyREUser3 0.10.1.

**Upgrading from 1.3.x** requires uninstalling the previous version first. For manual upgrades, remove only this mod's old `WOt*_CameraParam.user.3` files and keep your settings and other mods. Enable **LooseFileLoader** in REFramework Nightly 01298 or later. Install one variant with Fluffy Mod Manager, or merge both `natives` and `reframework` into the game root directory.

<details>
<summary>历史记录 / Previous Notes</summary>

- **v1.3.1** 更新游戏数据至 v1.1.01。 / Updated game data for v1.1.01.

</details>
