package catalog

import (
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

func TestParseSkill(t *testing.T) {
	meta, body := ParseSkill("---\nname: make-mascot\ndescription: Make a mascot: the same way.\n  And more.\n---\n\n# Make a mascot\ntext\n")
	if meta["name"] != "make-mascot" {
		t.Errorf("name = %q", meta["name"])
	}
	if meta["description"] != "Make a mascot: the same way. And more." {
		t.Errorf("description = %q", meta["description"])
	}
	if !strings.HasPrefix(body, "# Make a mascot") {
		t.Errorf("body = %q", body)
	}
}

func TestParseSkillWithoutFrontmatter(t *testing.T) {
	meta, body := ParseSkill("# Just text\n")
	if len(meta) != 0 || body != "# Just text\n" {
		t.Errorf("meta %v body %q", meta, body)
	}
}

func TestParseCheckHeadless(t *testing.T) {
	src := "extends SceneTree\n## Checks the hurdle: jump height.\n##\n## Run:  godot --headless --fixed-fps 60 --path . --script res://tests/hurdle_check.gd\n\nenum Kind { A }\n## not header\n"
	e, ok := ParseCheck("hurdle_check", src)
	if !ok {
		t.Fatal("not recognised")
	}
	want := []string{"godot", "--headless", "--fixed-fps", "60", "--path", ".", "--script", "res://tests/hurdle_check.gd", "--", "{args}"}
	if !reflect.DeepEqual(e.Run, want) {
		t.Errorf("run = %v", e.Run)
	}
	if e.Windowed || e.Tag != "check" || e.About != "Checks the hurdle: jump height." {
		t.Errorf("windowed %v tag %q about %q", e.Windowed, e.Tag, e.About)
	}
	if strings.Contains(e.Detail, "not header") {
		t.Errorf("detail ran past the header: %q", e.Detail)
	}
}

func TestParseCheckGallery(t *testing.T) {
	src := "extends SceneTree\n## Pictures of the kits.\n## Run:  godot --path . --resolution 1100x700 --script res://tests/kit_gallery.gd -- out=<folder>\n## Optional user args after \"--\":\n##   home=<short name>\n"
	e, ok := ParseCheck("kit_gallery", src)
	if !ok {
		t.Fatal("not recognised")
	}
	want := []string{"godot", "--path", ".", "--resolution", "1100x700", "--script", "res://tests/kit_gallery.gd", "--", "{args}"}
	if !reflect.DeepEqual(e.Run, want) {
		t.Errorf("run = %v", e.Run)
	}
	if !e.Windowed || e.Tag != "gallery" || e.OutDir != "kit_gallery" || e.Default != "out={out}" {
		t.Errorf("windowed %v tag %q out %q default %q", e.Windowed, e.Tag, e.OutDir, e.Default)
	}
}

func TestParseCheckBracketedArgs(t *testing.T) {
	src := "extends SceneTree\n## Checks the painter.\n##\n##   --path . --script res://tests/kit_painter_check.gd [-- player=<id> out=<dir>]\n"
	e, ok := ParseCheck("kit_painter_check", src)
	if !ok {
		t.Fatal("not recognised")
	}
	want := []string{"godot", "--path", ".", "--script", "res://tests/kit_painter_check.gd", "--", "{args}"}
	if !reflect.DeepEqual(e.Run, want) {
		t.Errorf("run = %v", e.Run)
	}
}

func TestParseCheckSkipsHelpersAndShelved(t *testing.T) {
	if _, ok := ParseCheck("hold_states", "extends RefCounted\n## Shared helper.\n"); ok {
		t.Error("a helper was taken for a check")
	}
	shelved := "#extends SceneTree\n## Run:  godot --headless --path . --script res://tests/jump_dive_check.gd\n"
	if _, ok := ParseCheck("jump_dive_check", shelved); ok {
		t.Error("a shelved test was taken for a check")
	}
}

// The real project: every skill has a description, every test that is run by
// itself is found, and catalog.toml loads without unknown keys.
func TestProject(t *testing.T) {
	root, err := filepath.Abs("../../../..")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(filepath.Join(root, "project.godot")); err != nil {
		t.Skip("not inside the game's repository")
	}
	c, err := Load(root)
	if err != nil {
		t.Fatal(err)
	}
	if len(c.Entries[Skills]) < 2 {
		t.Errorf("%d skills", len(c.Entries[Skills]))
	}
	for _, s := range c.Entries[Skills] {
		if s.About == "" {
			t.Errorf("skill %s has no description", s.Name)
		}
	}

	found := map[string]bool{}
	for _, e := range c.Entries[Checks] {
		found[e.Name] = true
		if e.About == "" {
			t.Errorf("%s has no summary", e.Name)
		}
	}
	paths, _ := filepath.Glob(filepath.Join(root, "tests", "*.gd"))
	notRun := map[string]bool{"hold_states": true, "playbook_probe": true, "jump_dive_check": true, "jump_dive_gallery": true}
	for _, p := range paths {
		name := strings.TrimSuffix(filepath.Base(p), ".gd")
		if !found[name] && !notRun[name] {
			t.Errorf("tests/%s.gd was not recognised", name)
		}
	}
	for name := range c.Manifest.Check {
		if !found[name] {
			t.Errorf("catalog.toml has a note for %q, which is no test", name)
		}
	}
	for _, section := range []string{Tools, Play, Pipeline} {
		if len(c.Entries[section]) == 0 {
			t.Errorf("no entries in %s", section)
		}
		for _, e := range c.Entries[section] {
			if e.Name == "" || e.About == "" || len(e.AllSteps()) == 0 {
				t.Errorf("%s entry %q lacks a name, a description or a command", section, e.Name)
			}
		}
	}
}
