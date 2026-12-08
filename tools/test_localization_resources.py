"""Public bilingual-resource contracts, independent of Xcode and camera hardware."""

import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import build_localization

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "ios/OpenPocketCine/Resources/Localizable.xcstrings"


class BilingualResourcesTests(unittest.TestCase):
    def catalog(self):
        self.assertTrue(CATALOG.is_file(), "Bilingual catalog has not been implemented")
        return json.loads(CATALOG.read_text(encoding="utf-8"))

    def test_operator_actions_exist_in_both_languages(self):
        strings = self.catalog()["strings"]
        expected = {
            "Continue": "继续", "Cancel": "取消", "Settings": "设置",
            "Controls": "控制", "Gimbal": "云台", "System": "系统", "Idle": "待机",
            "Head Tracking (Experimental)": "头部跟随（实验性）",
            "Manual camera Wi-Fi": "手动连接相机 Wi-Fi", "Copy password": "复制密码",
            "Active link": "当前连接", "Look": "LUT 风格", "Choose look": "选择 LUT 风格",
            "Invert pan": "平移轴反向", "Invert tilt": "俯仰轴反向",
            "YAW": "平移", "PITCH": "俯仰", "Calibrate Head Lock": "校准头部朝向",
            "Follow": "默认增稳", "Tilt locked": "俯仰锁定", "Recenter": "云台回中",
            "SHUTTER": "快门", "EXPOSURE": "曝光", "WB": "白平衡", "FOCUS": "对焦",
            "Head yaw %lld degrees, pitch %lld degrees": "头部水平转角 %lld 度，俯仰角 %lld 度",
            ", gimbal yaw %lld degrees, pitch %lld degrees": "，云台平移角 %lld 度，俯仰角 %lld 度",
        }
        for key, chinese in expected.items():
            with self.subTest(key=key):
                localizations = strings[key]["localizations"]
                self.assertEqual(localizations["en"]["stringUnit"]["value"], key)
                self.assertEqual(localizations["zh-Hans"]["stringUnit"]["value"], chinese)

    def test_english_is_retained_and_chinese_placeholders_are_safe(self):
        catalog = self.catalog()
        self.assertEqual(catalog["sourceLanguage"], "en")
        for key, entry in catalog["strings"].items():
            with self.subTest(key=key):
                languages = entry["localizations"]
                english = languages["en"]["stringUnit"]["value"]
                chinese = languages["zh-Hans"]["stringUnit"]["value"]
                self.assertEqual(english, key)
                self.assertTrue(chinese.strip())
                self.assertEqual(build_localization.format_arguments(english),
                                 build_localization.format_arguments(chinese))


class CatalogBuilderTests(unittest.TestCase):
    def test_duplicate_keys_agree_and_keep_english(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ("first", "second"):
                (root / f"{name}.zh-Hans.json").write_text(
                    json.dumps({"Continue": "继续"}), encoding="utf-8")
            with patch.object(build_localization, "FRAGMENTS", root):
                catalog = build_localization.build()
            languages = catalog["strings"]["Continue"]["localizations"]
            self.assertEqual(languages["en"]["stringUnit"]["value"], "Continue")
            self.assertEqual(languages["zh-Hans"]["stringUnit"]["value"], "继续")

    def test_conflicts_and_missing_format_arguments_are_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            first = root / "first.zh-Hans.json"
            second = root / "second.zh-Hans.json"
            first.write_text(json.dumps({"Continue": "继续"}), encoding="utf-8")
            second.write_text(json.dumps({"Continue": "不同译文"}), encoding="utf-8")
            with patch.object(build_localization, "FRAGMENTS", root):
                with self.assertRaisesRegex(ValueError, "Conflicting translation"):
                    build_localization.build()
                second.write_text(json.dumps({"Delete %lld clips": "删除片段"}), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "Format mismatch"):
                    build_localization.build()

    def test_conflicting_duplicate_in_one_file_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "one.zh-Hans.json").write_text(
                '{"Continue":"继续","Continue":"另一个译文"}', encoding="utf-8")
            with patch.object(build_localization, "FRAGMENTS", root):
                with self.assertRaisesRegex(ValueError, "Conflicting duplicate"):
                    build_localization.build()

    def test_format_argument_positions_and_unknown_conversions_are_checked(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            fragment = root / "one.zh-Hans.json"
            with patch.object(build_localization, "FRAGMENTS", root):
                for translated in ("第 %@ 步：%lld", "第 %lld 步：%@ %s",
                                   "第 %lld 步：%@ % d", "第 %lld 步：%@ % s"):
                    fragment.write_text(json.dumps({"Step %lld: %@": translated}), encoding="utf-8")
                    with self.subTest(translated=translated), self.assertRaises(ValueError):
                        build_localization.build()
                fragment.write_text(json.dumps({"Step %lld: %@": "%2$@，第 %1$lld 步"}), encoding="utf-8")
                self.assertIn("Step %lld: %@", build_localization.build()["strings"])


if __name__ == "__main__":
    unittest.main()
