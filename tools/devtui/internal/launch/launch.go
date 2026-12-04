// Package launch turns catalogue entries into processes: the command line of
// each, the jobs that run them, and the herdr tab for a skill.
package launch

import (
	"os"
	"path/filepath"
	"strings"
)

// Env is where things are on this machine.
type Env struct {
	Root    string // the project's root, as a WSL path
	Godot   string
	Blender string
}

// OutRoot is where logs and pictures of the TUI's runs go.
func (e Env) OutRoot() string { return filepath.Join(e.Root, "tools", "devtui", "out") }

// OutDir is the folder "{out}" stands for in an entry with that output name.
func (e Env) OutDir(name string) string { return filepath.Join(e.OutRoot(), name) }

// Argv fills in a `run` line: the program names, the typed arguments and the
// output folder. outName is "" for an entry without one.
func (e Env) Argv(run []string, typed []string, outName string) []string {
	out := ""
	if outName != "" {
		out = WinPath(e.OutDir(outName), '/')
	}
	fill := func(s string) string {
		if out == "" {
			return s
		}
		return strings.ReplaceAll(s, "{out}", out)
	}
	var argv []string
	placed := false
	for i, w := range run {
		switch {
		case i == 0 && w == "godot":
			argv = append(argv, e.Godot)
		case i == 0 && w == "blender":
			argv = append(argv, e.Blender)
		case w == "{args}":
			placed = true
			for _, t := range typed {
				argv = append(argv, fill(t))
			}
		default:
			argv = append(argv, fill(w))
		}
	}
	if !placed {
		for _, t := range typed {
			argv = append(argv, fill(t))
		}
	}
	return argv
}

// WinPath turns /mnt/c/Users/x into C:<sep>Users<sep>x. Windows programs
// started from WSL want their file arguments this way. A path outside /mnt
// comes back unchanged.
func WinPath(p string, sep rune) string {
	parts := strings.Split(p, "/")
	if len(parts) < 3 || parts[0] != "" || parts[1] != "mnt" || len(parts[2]) != 1 {
		return p
	}
	drive := strings.ToUpper(parts[2]) + ":"
	return drive + string(sep) + strings.Join(parts[3:], string(sep))
}

// FindRoot walks up from dir to the folder that holds project.godot.
func FindRoot(dir string) (string, bool) {
	dir, err := filepath.Abs(dir)
	if err != nil {
		return "", false
	}
	for {
		if _, err := os.Stat(filepath.Join(dir, "project.godot")); err == nil {
			return dir, true
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			return "", false
		}
		dir = parent
	}
}
