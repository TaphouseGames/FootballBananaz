package catalog

import (
	"fmt"
	"path/filepath"

	"github.com/BurntSushi/toml"
)

// Note is what catalog.toml adds to a script of tests/ or to a skill.
type Note struct {
	Seconds int    `toml:"seconds"`
	Note    string `toml:"note"`
	Known   bool   `toml:"known_failure"`
	Alone   bool   `toml:"run_alone"`
	Args    string `toml:"args"`
	Default string `toml:"default"`
}

// Manifest is catalog.toml.
type Manifest struct {
	Godot      string          `toml:"godot"`
	Blender    string          `toml:"blender"`
	ClaudeArgs []string        `toml:"claude_args"`
	Tool       []Entry         `toml:"tool"`
	Play       []Entry         `toml:"play"`
	Pipeline   []Entry         `toml:"pipeline"`
	Check      map[string]Note `toml:"check"`
	Skill      map[string]Note `toml:"skill"`
}

// LoadManifest reads <root>/tools/devtui/catalog.toml.
func LoadManifest(root string) (Manifest, error) {
	var m Manifest
	path := filepath.Join(root, "tools", "devtui", "catalog.toml")
	md, err := toml.DecodeFile(path, &m)
	if err != nil {
		return m, err
	}
	if extra := md.Undecoded(); len(extra) > 0 {
		return m, fmt.Errorf("%s: unknown key %s", path, extra[0])
	}
	return m, nil
}

// Catalog is everything the TUI lists, by section.
type Catalog struct {
	Manifest Manifest
	Entries  map[string][]Entry
}

// Load reads the skills, the tests and catalog.toml of the project at root.
func Load(root string) (Catalog, error) {
	m, err := LoadManifest(root)
	c := Catalog{Manifest: m, Entries: map[string][]Entry{}}

	skills := LoadSkills(root)
	for i := range skills {
		if n, ok := m.Skill[skills[i].Name]; ok {
			applyNote(&skills[i], n)
		}
	}
	c.Entries[Skills] = skills

	checks := LoadChecks(root)
	for i := range checks {
		if n, ok := m.Check[checks[i].Name]; ok {
			applyNote(&checks[i], n)
		}
	}
	c.Entries[Checks] = checks

	c.Entries[Tools] = inSection(m.Tool, Tools)
	c.Entries[Play] = inSection(m.Play, Play)
	c.Entries[Pipeline] = inSection(m.Pipeline, Pipeline)
	return c, err
}

func applyNote(e *Entry, n Note) {
	e.Seconds, e.Note, e.Known, e.Alone = n.Seconds, n.Note, n.Known, n.Alone
	if n.Args != "" {
		e.Args = n.Args
	}
	if n.Default != "" {
		e.Default = n.Default
	}
}

func inSection(list []Entry, section string) []Entry {
	out := make([]Entry, len(list))
	for i, e := range list {
		e.Section = section
		out[i] = e
	}
	return out
}
