"""Isolated unit tests for scripts/di-theme-optimize.py; never touch real user configs."""
import gzip
import importlib.util
import os
from pathlib import Path
import tempfile
from unittest.mock import patch
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "di-theme-optimize.py"
SPEC = importlib.util.spec_from_file_location("di_theme_optimize", SCRIPT)
opt = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(opt)

SAMPLE_SVG = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
  <g id="layer1">
    <g id="top">
      <rect id="rect4152" style="opacity:0.02;fill:#1a1a1a;fill-opacity:1" />
      <rect id="rect972" style="opacity:0.15;fill:#ffffff;stroke-width:0.7" />
    </g>
    <g id="topleft">
      <path id="rect4159" style="opacity:0.02;fill:#1a1a1a;fill-opacity:1" />
      <path id="path1" style="opacity:0.15;fill:#ffffff" />
    </g>
    <rect id="center" style="opacity:0.02;fill:#1a1a1a;fill-opacity:1" />
    <g id="shadow-top">
      <rect id="rect986" style="opacity:0.8;fill:#000000" />
    </g>
    <g id="mask-top">
      <rect id="rect4265" style="opacity:1;fill:#000000;fill-opacity:1" />
    </g>
  </g>
</svg>
"""


class ThemeOptimizeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.cfg_dir = self.root / "config"
        self.data_dir = self.root / "data"
        self.cache_dir = self.root / "cache"
        self.cfg_dir.mkdir()
        self.data_dir.mkdir()
        self.cache_dir.mkdir()

        self.theme_dir = self.data_dir / "plasma" / "desktoptheme" / "MacTahoe-Dark"
        (self.theme_dir / "dialogs").mkdir(parents=True)
        (self.theme_dir / "dialogs" / "background.svgz").write_bytes(gzip.compress(SAMPLE_SVG.encode("utf-8")))
        (self.theme_dir / "plasmarc").write_text(
            "[ContrastEffect]\nenabled=false\ncontrast=0.2\nsaturation=10\n\n[AdaptiveTransparency]\nenabled=true\n",
            encoding="utf-8",
        )
        (self.cfg_dir / "plasmarc").write_text("[Theme]\nname=MacTahoe-Dark\n", encoding="utf-8")
        (self.cfg_dir / "kwinrc").write_text("[Plugins]\nblurEnabled=false\n\n[Effect-blur]\nBlurStrength=5\nNoiseStrength=2\n", encoding="utf-8")
        (self.cfg_dir / "plasmashellrc").write_text(
            "[PlasmaViews][Panel 329]\npanelOpacity=0\n\n[PlasmaViews][Panel 331]\npanelOpacity=0\n",
            encoding="utf-8",
        )
        (self.cfg_dir / "plasma-org.kde.plasma.desktop-appletsrc").write_text(
            "[Containments][329]\nplugin=org.kde.panel\n\n"
            "[Containments][329][Applets][360]\nplugin=com.arvin.dynamicisland\n\n"
            "[Containments][331]\nplugin=org.kde.panel\n",
            encoding="utf-8",
        )
        (self.cache_dir / "plasma_theme_MacTahoe-Dark.kcache").write_bytes(b"cache")
        (self.cache_dir / "plasma-svgelements-MacTahoe-Dark").write_bytes(b"cache")

        self.conf_path = self.root / "theme-optimize.conf"
        self.conf_path.write_text(
            "[theme]\nname = auto\ndialog_opacity = 0.50\nstrip_dialog_border = false\n\n"
            "[contrast_effect]\nenabled = true\ncontrast = 0.30\nintensity = 0.45\nsaturation = 1.40\n\n"
            "[panel]\nopacity_mode = translucent\nscope = dynamic_island\n\n"
            "[kwin_blur]\nenabled = true\nblur_strength = 10\nnoise_strength = 0\n",
            encoding="utf-8",
        )
        self.env_patch = patch.dict(
            os.environ,
            {
                "XDG_CONFIG_HOME": str(self.cfg_dir),
                "XDG_DATA_HOME": str(self.data_dir),
                "XDG_CACHE_HOME": str(self.cache_dir),
            },
        )
        self.env_patch.start()
        self.addCleanup(self.env_patch.stop)

    def test_load_config_validation(self):
        cfg = opt.load_optimizer_config(self.conf_path)
        self.assertEqual(cfg["dialog_opacity"], 0.5)
        self.assertFalse(cfg["strip_dialog_border"])
        bad = self.root / "bad.conf"
        bad.write_text("[theme]\ndialog_opacity = 2.5\n", encoding="utf-8")
        with self.assertRaises(ValueError):
            opt.load_optimizer_config(bad)

    def test_dry_run_makes_no_writes(self):
        before_svg = (self.theme_dir / "dialogs" / "background.svgz").read_bytes()
        with patch.object(opt, "find_qdbus", return_value=None):
            rc = opt.main(["--config", str(self.conf_path), "--dry-run", "--no-reload"])
        self.assertEqual(rc, 0)
        self.assertEqual((self.theme_dir / "dialogs" / "background.svgz").read_bytes(), before_svg)
        self.assertTrue((self.cache_dir / "plasma_theme_MacTahoe-Dark.kcache").exists())
        self.assertFalse((self.data_dir / "plasma-dynamic-island" / "theme-backups" / "MacTahoe-Dark").exists())

    def test_apply_and_restore_roundtrip(self):
        with patch.object(opt, "find_qdbus", return_value=None):
            rc = opt.main(["--config", str(self.conf_path), "--apply", "--no-reload"])
        self.assertEqual(rc, 0)

        svg_info = opt.inspect_dialog_svg(self.theme_dir / "dialogs" / "background.svgz")
        self.assertEqual(svg_info["fills"], {"center": "0.5", "rect4152": "0.5", "rect4159": "0.5"})
        self.assertEqual(svg_info["borders"], {"rect972": "0.15", "path1": "0.15"})

        # Shadow and mask elements must stay untouched
        raw_svg = gzip.open(self.theme_dir / "dialogs" / "background.svgz", "rt", encoding="utf-8").read()
        self.assertIn('id="rect986" style="opacity:0.8;fill:#000000"', raw_svg)
        self.assertIn('id="rect4265" style="opacity:1;fill:#000000;fill-opacity:1"', raw_svg)

        rc_path = self.theme_dir / "plasmarc"
        self.assertEqual(opt.get_ini_value(rc_path, "ContrastEffect", "enabled"), "true")
        self.assertEqual(opt.get_ini_value(rc_path, "ContrastEffect", "saturation"), "1.4")
        self.assertEqual(opt.get_ini_value(rc_path, "ContrastEffect", "intensity"), "0.45")
        self.assertEqual(opt.get_ini_value(rc_path, "AdaptiveTransparency", "enabled"), "true")

        # Only Panel 329 (hosting Dynamic Island) switches to translucent (2); Panel 331 stays 0
        psrc = self.cfg_dir / "plasmashellrc"
        self.assertEqual(opt.get_ini_value(psrc, "PlasmaViews][Panel 329", "panelOpacity"), "2")
        self.assertEqual(opt.get_ini_value(psrc, "PlasmaViews][Panel 331", "panelOpacity"), "0")

        kwinrc = self.cfg_dir / "kwinrc"
        self.assertEqual(opt.get_ini_value(kwinrc, "Plugins", "blurEnabled"), "true")
        self.assertEqual(opt.get_ini_value(kwinrc, "Effect-blur", "BlurStrength"), "10")
        self.assertEqual(opt.get_ini_value(kwinrc, "Effect-blur", "NoiseStrength"), "0")
        self.assertFalse((self.cache_dir / "plasma_theme_MacTahoe-Dark.kcache").exists())

        with patch.object(opt, "find_qdbus", return_value=None):
            rc = opt.main(["--config", str(self.conf_path), "--restore", "--no-reload"])
        self.assertEqual(rc, 0)
        restored_svg = opt.inspect_dialog_svg(self.theme_dir / "dialogs" / "background.svgz")
        self.assertEqual(restored_svg["fills"], {"center": "0.02", "rect4152": "0.02", "rect4159": "0.02"})
        self.assertEqual(opt.get_ini_value(rc_path, "ContrastEffect", "enabled"), "false")
        self.assertEqual(opt.get_ini_value(rc_path, "ContrastEffect", "saturation"), "10")
        self.assertEqual(opt.get_ini_value(psrc, "PlasmaViews][Panel 329", "panelOpacity"), "0")
        self.assertEqual(opt.get_ini_value(kwinrc, "Plugins", "blurEnabled"), "false")

    def test_resolve_theme_from_kdedefaults(self):
        (self.cfg_dir / "plasmarc").write_text("[Wallpapers]\n", encoding="utf-8")
        (self.cfg_dir / "kdedefaults").mkdir()
        (self.cfg_dir / "kdedefaults" / "plasmarc").write_text("[Theme]\nname=MacTahoe-Dark\n", encoding="utf-8")
        self.assertEqual(opt.resolve_theme_name("auto"), "MacTahoe-Dark")

    def test_strip_dialog_border_option(self):
        self.conf_path.write_text(
            self.conf_path.read_text(encoding="utf-8").replace("strip_dialog_border = false", "strip_dialog_border = true"),
            encoding="utf-8",
        )
        with patch.object(opt, "find_qdbus", return_value=None):
            rc = opt.main(["--config", str(self.conf_path), "--apply", "--no-reload"])
        self.assertEqual(rc, 0)
        svg_info = opt.inspect_dialog_svg(self.theme_dir / "dialogs" / "background.svgz")
        self.assertEqual(svg_info["borders"], {"rect972": "0", "path1": "0"})


if __name__ == "__main__":
    unittest.main()
