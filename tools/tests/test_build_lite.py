"""Tests for tools/build_lite.py. Run: python3 -m unittest discover -s tools/tests"""
import contextlib
import io
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import build_lite as bl  # noqa: E402

GAMEDATA = r"(?:LoadGameConfigFile|new\s+GameData\w*)"
TRANSLATIONS = r"Load(?:Plugin)?Translations?"


def write(path, text, encoding="utf-8"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding=encoding, newline="") as f:
        f.write(text)


class PackageCase(unittest.TestCase):
    """Points build_lite at an empty temporary package folder and collects its warnings."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.out = os.path.join(tmp.name, "left4dead2")
        self.sm = os.path.join(self.out, "addons", "sourcemod")
        os.makedirs(os.path.join(self.sm, "translations"))
        saved = (bl.OUT, bl.SM, bl.warnings[:])
        bl.OUT, bl.SM = self.out, self.sm
        bl.warnings.clear()

        def restore():
            bl.OUT, bl.SM = saved[0], saved[1]
            bl.warnings[:] = saved[2]
        self.addCleanup(restore)

    def quietly(self, func):
        with contextlib.redirect_stdout(io.StringIO()):
            func()
        return list(bl.warnings)


class WantedNames(PackageCase):
    def names(self, source, regex, extra=None):
        sp = os.path.join(self.out, "scripting", "x.sp")
        write(sp, source)
        for rel, text in (extra or {}).items():
            write(os.path.join(self.out, "scripting", rel), text)
        return bl.wanted_names(sp, regex)

    def test_old_and_new_gamedata_calls(self):
        # The packager once missed 20 gamedata files because it only knew LoadGameConfigFile.
        source = '''
            Handle a = LoadGameConfigFile("old_style");
            GameData b = new GameData("new_style");
            GameDataWrapper c = new GameDataWrapper("wrapped");
        '''
        self.assertEqual(self.names(source, GAMEDATA), {"old_style", "new_style", "wrapped"})

    def test_defines_and_joined_defines(self):
        # Translation names built with "..." were the cause of the witch notifier error.
        source = '''
            #define PLUGIN_NAME "witch_notify"
            #define TRANSLATION_FILE PLUGIN_NAME ... ".phrases"   // joined
            #define GAMEDATA "my_gamedata"
            public void OnPluginStart() {
                LoadTranslations(TRANSLATION_FILE);
                LoadTranslation("direct.phrases");
                LoadPluginTranslations("other.phrases");
                new GameData(GAMEDATA);
            }
        '''
        self.assertEqual(self.names(source, TRANSLATIONS),
                         {"witch_notify.phrases", "direct.phrases", "other.phrases"})
        self.assertEqual(self.names(source, GAMEDATA), {"my_gamedata"})

    def test_names_only_known_at_runtime_are_skipped(self):
        source = 'LoadTranslations(sBuffer); LoadGameConfigFile(UNKNOWN_DEFINE);'
        self.assertEqual(self.names(source, TRANSLATIONS), set())
        self.assertEqual(self.names(source, GAMEDATA), set())

    def test_reads_the_subfolder_named_like_the_plugin(self):
        names = self.names('#include "x/part.sp"', TRANSLATIONS,
                           {os.path.join("x", "part.sp"): 'LoadTranslations("part.phrases");'})
        self.assertEqual(names, {"part.phrases"})


class LatinAmericanSpanish(PackageCase):
    def test_es_folder_is_copied_to_las(self):
        root = os.path.join(self.sm, "translations")
        write(os.path.join(root, "es", "a.phrases.txt"), '"Phrases"\n{\n\t"Hi"\n\t{\n\t\t"es"\t"Hola"\n\t}\n}\n')
        write(os.path.join(root, "es", "kept.phrases.txt"), "spain")
        write(os.path.join(root, "las", "kept.phrases.txt"), "latam")
        bl.add_latam_spanish()
        with open(os.path.join(root, "las", "a.phrases.txt"), encoding="utf-8") as f:
            self.assertIn('"las"\t"Hola"', f.read())
        with open(os.path.join(root, "las", "kept.phrases.txt"), encoding="utf-8") as f:
            self.assertEqual(f.read(), "latam")   # an existing Latin American file is never overwritten

    def test_single_file_translations_get_a_las_line(self):
        path = os.path.join(self.sm, "translations", "one.phrases.txt")
        write(path, '"Phrases"\n{\n\t"Hi"\n\t{\n\t\t"en"\t"Hello"\n\t\t"es"\t"Hola"\n\t}\n}\n')
        bl.add_latam_spanish()
        with open(path, encoding="utf-8") as f:
            text = f.read()
        self.assertIn('\t\t"es"\t"Hola"\n\t\t"las"\t"Hola"\n', text)
        bl.add_latam_spanish()   # running it twice must not add a second copy
        with open(path, encoding="utf-8") as f:
            self.assertEqual(f.read().count('"las"'), 1)


class Checks(PackageCase):
    def test_accents_in_game_cfg_files_are_reported(self):
        write(os.path.join(self.out, "cfg", "server.cfg"), "// Contraseña de RCON\n")
        write(os.path.join(self.out, "cfg", "clean.cfg"), "// Contrasena de RCON\n")
        write(os.path.join(self.out, "cfg", "stripper", "maps", "c1m1.cfg"), "; cañón\n")
        found = self.quietly(bl.check_cfg_ascii)
        self.assertEqual(len(found), 1)
        self.assertIn("server.cfg:1", found[0])

    def test_one_platform_gamedata_is_reported(self):
        gamedata = os.path.join(self.sm, "gamedata")
        write(os.path.join(gamedata, "both.txt"), '"linux" "a"\n"windows" "b"\n')
        write(os.path.join(gamedata, "linux_only.txt"), '"linux" "a"\n')
        write(os.path.join(gamedata, "no_platform.txt"), '"Keys" { }\n')
        found = self.quietly(bl.check_platforms)
        self.assertEqual(len(found), 1)
        self.assertIn("linux_only.txt has only Linux", found[0])

    def test_one_platform_extension_is_reported(self):
        ext = os.path.join(self.sm, "extensions")
        for name in ("both.ext.so", "both.ext.dll", "lonely.ext.dll"):
            write(os.path.join(ext, name), "")
        found = self.quietly(bl.check_platforms)
        self.assertEqual(found, ["extension lonely.ext has no .so build"])


class News(unittest.TestCase):
    ES = """# Novedades

Intro.

## 2026-12-13

- **Pasar el tank ya funciona.** La votación "elegir el tank" lo pasa.
- **`!pedirtank`**: pide el tank. Ver [registro](../CHANGELOG.es.md).
- Una línea sin negrita.

## 2026-12-05

- **Viejo**: no sale.
"""
    EN = """# News

## 2026-12-13

- **Passing the tank works.** The vote passes it.
"""

    def test_newest_section_both_languages(self):
        text = bl.news_config({"en": self.EN, "es": self.ES})
        self.assertIn('"date"\t"2026-12-13"', text)
        self.assertIn('"lead" "Pasar el tank ya funciona"', text)
        self.assertIn("'elegir el tank'", text)            # double quotes would break KeyValues
        self.assertIn('"lead" "!pedirtank"', text)          # no backticks
        self.assertIn("Ver registro", text)                  # links lose their address
        self.assertIn('"lead" "Una línea sin negrita"', text)
        self.assertNotIn("Viejo", text)
        self.assertIn('"lead" "Passing the tank works"', text)

    def test_no_dated_section(self):
        self.assertIsNone(bl.news_config({"es": "# Novedades\n\nnada\n"}))


class MapNames(unittest.TestCase):
    def test_table_from_the_include(self):
        text = bl.mapnames_text('''static const char g[][][] = {
	{"c8m1_apartment",        "No Mercy 1: Apartments"},
	{"c13m4_cutthroatcreek",  "Cold Stream 4: Cut-throat Creek"}
};''')
        self.assertIn("c8m1_apartment\tNo Mercy 1: Apartments\n", text)
        self.assertIn("c13m4_cutthroatcreek\tCold Stream 4: Cut-throat Creek\n", text)

    def test_the_real_include_has_every_official_map(self):
        text = bl.mapnames_text(bl.read_text(bl.MAPNAMES_INC))
        self.assertEqual(len([l for l in text.splitlines() if l and not l.startswith("#")]), 57)


class Manifest(unittest.TestCase):
    def test_every_line_is_a_known_kind_with_enough_arguments(self):
        import shlex
        needs = {"file": 2, "dir": 2, "smx": 2, "sp": 1, "ours": 1}
        with open(bl.MANIFEST, encoding="utf-8") as f:
            for number, raw in enumerate(f, 1):
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                kind, *args = shlex.split(line)
                self.assertIn(kind, needs, f"manifest.txt:{number}")
                self.assertGreaterEqual(len(args), needs[kind], f"manifest.txt:{number}")
                if kind == "ours":
                    self.assertTrue(os.path.isdir(os.path.join(bl.REPO, "plugins", args[0])),
                                    f"manifest.txt:{number}: plugins/{args[0]} does not exist")


if __name__ == "__main__":
    unittest.main()
