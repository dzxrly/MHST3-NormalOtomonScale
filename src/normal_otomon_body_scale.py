#!/usr/bin/env python3
"""
normal_otomon_body_scale.py
────────────────────────────────────────────────────────────────
批量将 Otomon BasicParam 的 _BodyScale 还原为指定值（默认 1.0），
并为 REFramework 生成按形态匹配的骑乘镜头默认倍率。

实现说明:
  使用 PyREUser3 的 repack JSON 格式解析和封包 .user.3，避免手写二进制
  游标解析造成字段错位。repack 格式保留完整实例表和引用关系，适合原地修改。

扫描规则:
  {natives}/STM/GameDesign/Otomon/Ot*/**/CommonData/*_BasicParam.user.3
  {natives}/STM/GameDesign/Otomon/Ot*/**/WorldData/WOt*_ParamPack.user.3

用法示例:
  python normal_otomon_body_scale.py \\
      --natives src/data/unpak/natives \\
      --output  ./out \\
      --scale   1.0
"""

from __future__ import annotations

import argparse
import json
import math
import re
import shutil
import sys
from pathlib import Path
from typing import Any

from pyreuser3 import REUser3Converter

# ─── 常量 ──────────────────────────────────────────────────────────────────────
USR_MAGIC = 0x00525355
RSZ_MAGIC = 0x005A5352
SCRIPT_DIR = Path(__file__).resolve().parent
DATA_DIR = SCRIPT_DIR / "data"
RSZ_SCHEMA_PATH = DATA_DIR / "rszmhst3.json"
IL2CPP_DUMP_PATH = DATA_DIR / "il2cpp_dump.json"


class CachedREUser3Converter(REUser3Converter):
    """在批量解析和封包时复用大型元数据。"""

    def __init__(self, schema_path: Path, il2cpp_dump_path: Path):
        super().__init__(
            schema_path=schema_path,
            il2cpp_dump_path=il2cpp_dump_path,
            user_magic=USR_MAGIC,
            rsz_magic=RSZ_MAGIC,
        )
        self._cached_repack_exporter = None
        self._cached_packer = None

    def _repack_exporter(self):
        if self._cached_repack_exporter is None:
            exporter = self._new_exporter(
                user3_root=Path.cwd(),
                output_root=Path.cwd(),
                exclude_regexes=[],
                json_format="repack",
            )
            self._prepare_exporter_metadata(exporter=exporter)
            self._cached_repack_exporter = exporter
        return self._cached_repack_exporter

    def parse_pack_file(self, user3_path: str | Path) -> dict[str, Any]:
        return self._repack_exporter()._parse_user3_pack(user3_path=Path(user3_path))

    def pack(self, data: Any) -> bytes:
        if self._cached_packer is None:
            self._cached_packer = self._new_packer(output_root=None)
        return self._cached_packer.pack(data=data)


def patch_body_scale(
    src_path: Path,
    dst_path: Path,
    user3: CachedREUser3Converter,
    scale: float,
    dry_run: bool,
) -> float:
    """写入体型补丁，返回用于计算镜头倍率的原始体型。"""
    data = user3.parse_pack_file(user3_path=src_path)
    original = None
    for idx, entry in data["_instances"].items():
        fields = entry.get("fields", {})
        if "_BodyScale" not in fields:
            continue
        old = fields["_BodyScale"]
        if isinstance(old, dict) or not math.isfinite(old) or old <= 0:
            raise ValueError(f"{src_path}: 无效的 _BodyScale {old!r}")
        if original is None:
            original = old
        if not dry_run:
            fields["_BodyScale"] = float(scale)
        print(
            f"  PATCH  [{idx}]._BodyScale  (repack)  {old:.6g} → {scale:.6g}"
            + ("  [DRY RUN]" if dry_run else "")
        )
    if original is None:
        raise ValueError(f"{src_path}: 未找到 _BodyScale 字段")
    if not dry_run:
        dst_path.parent.mkdir(
            parents=True,
            exist_ok=True,
        )
        dst_path.write_bytes(data=user3.pack(data=data))
    return original


def _camera_ratios(
    otomon_root: Path,
    user3: CachedREUser3Converter,
    ratios_by_resource: dict[str, float],
) -> dict[str, float]:
    """由世界参数包的实际体型引用区分共用体型与独立形态。"""
    ratios = {}
    for path in sorted(
        otomon_root.glob(pattern="Ot*/**/WorldData/WOt*_ParamPack.user.3")
    ):
        match = re.fullmatch(
            pattern=r"W(Ot\d{4}_\d{2}_\d{2})_ParamPack\.user\.3",
            string=path.name,
        )
        if not match:
            raise ValueError(f"无法识别形态编号: {path}")
        key = match[1].upper()
        if key in ratios:
            raise ValueError(f"重复的形态编号 {key}: {path}")

        data = user3.parse_pack_file(user3_path=path)
        (root_id,) = data["_roots"]
        instances = data["_instances"]
        ref = instances[str(root_id)]["fields"]["_OtomonBasicParam"]
        resource = instances[str(ref["ref_instance_id"])]["path"]
        if resource not in ratios_by_resource:
            raise ValueError(f"{path}: 找不到引用的体型资源 {resource}")
        ratios[key] = ratios_by_resource[resource]
    if not ratios:
        raise ValueError(f"未找到世界参数包: {otomon_root}")
    return ratios


def apply_enemy_body_scale(
    base_scale: float, enemy_scale: float | dict, enemy_path: Path
) -> float:
    if isinstance(enemy_scale, dict):
        raise ValueError(f"{enemy_path}: 无效的 _WorldBodyScale {enemy_scale!r}")
    return round(
        number=base_scale + (enemy_scale - 1.0),
        ndigits=4,
    )


def scan_and_patch(
    natives_dir: Path,
    output_dir: Path,
    user3: CachedREUser3Converter,
    scale: float,
    dry_run: bool,
    apply_enemy_scale: bool = False,
    json_dir: str = "",
) -> None:
    stm = natives_dir / "STM"
    otomon_root = stm / "GameDesign" / "Otomon"
    if not otomon_root.is_dir():
        raise SystemExit(f"[ERROR] 目录不存在: {otomon_root}")
    if not math.isfinite(scale):
        raise ValueError(f"无效的目标体型: {scale}")

    output_natives = output_dir / "natives"
    autorun = output_dir / "reframework" / "autorun"
    if not dry_run:
        for path in output_natives.rglob(pattern="CameraData"):
            raise SystemExit(
                f"[ERROR] 输出目录包含旧版镜头数据，请更换输出目录: {path}"
            )
        if not (SCRIPT_DIR / "autorun").is_dir():
            raise SystemExit(f"[ERROR] 缺少脚本目录: {SCRIPT_DIR / 'autorun'}")

    ratios_by_resource = {}
    for ot_dir in sorted(otomon_root.glob(pattern="Ot*")):
        current_scale = scale
        if apply_enemy_scale and json_dir:
            em_name = ot_dir.name.replace(
                "Ot",
                "Em",
            )
            enemy_dir = (
                Path(json_dir) / "natives" / "STM" / "GameDesign" / "Enemy" / em_name
            )
            enemy_path = next(
                enemy_dir.glob(
                    pattern=f"**/CommonData/{em_name}_BasicParam.user.3.json"
                ),
                None,
            )
            if enemy_path:
                enemy_data = json.loads(s=enemy_path.read_text(encoding="utf-8"))
                enemy_scale = enemy_data[0]["app.user_data.EnemyBasicParam"][
                    "_WorldBodyScale"
                ]
                current_scale = apply_enemy_body_scale(
                    base_scale=scale,
                    enemy_scale=enemy_scale,
                    enemy_path=enemy_path,
                )
                if not math.isfinite(current_scale):
                    raise ValueError(f"{enemy_path}: 无效的目标体型 {current_scale!r}")

        for src_path in sorted(
            ot_dir.glob(pattern="**/CommonData/*_BasicParam.user.3")
        ):
            print(f"[{ot_dir.name}]  {src_path.relative_to(ot_dir)}")
            original = patch_body_scale(
                src_path=src_path,
                dst_path=output_natives / src_path.relative_to(natives_dir),
                user3=user3,
                scale=current_scale,
                dry_run=dry_run,
            )
            # ParamPack 的资源路径相对于 STM，且省略末尾的版本号 .3。
            resource = src_path.relative_to(stm).with_suffix(suffix="").as_posix()
            ratios_by_resource[resource] = 1.0 + 0.5 * (current_scale / original - 1.0)

    ratios = _camera_ratios(
        otomon_root=otomon_root,
        user3=user3,
        ratios_by_resource=ratios_by_resource,
    )
    version = json.loads(
        s=(DATA_DIR / "user_version.json").read_text(encoding="utf-8")
    )["mod_version"]
    defaults = autorun / "NormalOtomonScale" / "defaults.lua"
    if not dry_run:
        shutil.copytree(
            src=SCRIPT_DIR / "autorun",
            dst=autorun,
            dirs_exist_ok=True,
        )
        defaults.parent.mkdir(
            parents=True,
            exist_ok=True,
        )
        entries = "".join(
            f"        {key} = {value!r},\n" for key, value in sorted(ratios.items())
        )
        defaults.write_text(
            data=f"return {{\n    version = {version!r},\n    ratios = {{\n{entries}    }},\n}}\n",
            encoding="utf-8",
        )
    print(
        f"完成  体型补丁: {len(ratios_by_resource)}  镜头倍率: {len(ratios)}  版本: {version}"
    )
    print(f"默认倍率表: {defaults}")
    if dry_run:
        print("（DRY RUN 模式，未写入任何文件）")


# ─── CLI ───────────────────────────────────────────────────────────────────────
def main() -> None:
    ap = argparse.ArgumentParser(
        description="批量将 Otomon BasicParam _BodyScale 设为指定值",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )
    ap.add_argument(
        "--natives",
        required=True,
        metavar="DIR",
        help="游戏 natives 目录路径（内含 STM/GameDesign/Otomon/Ot*/…）",
    )
    ap.add_argument(
        "--output",
        required=True,
        metavar="DIR",
        help="输出根目录，包含 natives 和 reframework/autorun",
    )
    ap.add_argument(
        "--scale",
        type=float,
        default=1.0,
        metavar="FLOAT",
        help="_BodyScale 目标值（默认: 1.0）",
    )
    ap.add_argument(
        "--dry-run",
        action="store_true",
        help="预览模式：只打印将要执行的操作，不写入文件",
    )
    ap.add_argument(
        "--apply-enemy-scale",
        action="store_true",
        help="是否叠加敌人原始体型到基础 scale（需提供 JSON 数据）",
    )
    ap.add_argument(
        "--json-dir",
        default="src/data/json",
        metavar="DIR",
        help="JSON 数据根目录（应包含 Enums_Internal.json 与 natives 目录）",
    )
    args = ap.parse_args()

    schema_path = RSZ_SCHEMA_PATH
    if not schema_path.is_file():
        print(f"[ERROR] RSZ 模板不存在: {schema_path}")
        sys.exit(1)

    il2cpp_dump_path = IL2CPP_DUMP_PATH
    if not il2cpp_dump_path.is_file():
        print(f"[ERROR] il2cpp_dump.json 不存在: {il2cpp_dump_path}")
        sys.exit(1)

    natives_dir = Path(args.natives)
    if not natives_dir.is_dir():
        print(f"[ERROR] natives 目录不存在: {natives_dir}")
        sys.exit(1)

    output_dir = Path(args.output)

    print(f"RSZ 模板 : {schema_path}")
    print(f"IL2CPP   : {il2cpp_dump_path}")
    print(f"natives  : {natives_dir}")
    print(f"输出目录 : {output_dir / 'natives'}")
    print(f"_BodyScale: {args.scale}")
    if args.dry_run:
        print("模式     : DRY RUN（预览，不写文件）")
    print()

    try:
        user3 = CachedREUser3Converter(
            schema_path=schema_path,
            il2cpp_dump_path=il2cpp_dump_path,
        )
    except Exception as e:
        print(f"[ERROR] 初始化 PyREUser3 失败: {e}")
        sys.exit(1)

    scan_and_patch(
        natives_dir=natives_dir,
        output_dir=output_dir,
        user3=user3,
        scale=args.scale,
        dry_run=args.dry_run,
        apply_enemy_scale=args.apply_enemy_scale,
        json_dir=args.json_dir,
    )


if __name__ == "__main__":
    main()
