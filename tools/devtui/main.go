// The dev TUI of Football Bananaz: the project's skills, tools, tests, ways to
// start the game and asset scripts on one screen. Start it with tools/dev.sh.
package main

import (
	"flag"
	"fmt"
	"os"

	tea "charm.land/bubbletea/v2"

	"footballbananaz/devtui/internal/catalog"
	"footballbananaz/devtui/internal/launch"
	"footballbananaz/devtui/internal/ui"
)

func main() {
	rootFlag := flag.String("root", "", "the game's project folder (default: found from the current folder)")
	list := flag.Bool("list", false, "print what the TUI would list and quit")
	flag.Parse()

	root := *rootFlag
	if root == "" {
		found, ok := launch.FindRoot(".")
		if !ok {
			fmt.Fprintln(os.Stderr, "No project.godot here or above; start from inside the project or pass -root.")
			os.Exit(1)
		}
		root = found
	}

	cat, err := catalog.Load(root)
	warn := ""
	if err != nil {
		warn = "catalog.toml: " + err.Error()
	}
	env := launch.Env{Root: root, Godot: cat.Manifest.Godot, Blender: cat.Manifest.Blender}
	if g := os.Getenv("GODOT"); g != "" {
		env.Godot = g
	}
	if warn == "" {
		if _, err := os.Stat(env.Godot); err != nil {
			warn = "Godot is not at " + env.Godot + " (set `godot` in tools/devtui/catalog.toml or $GODOT)."
		}
	}

	if *list {
		if warn != "" {
			fmt.Println("!", warn)
		}
		for _, s := range catalog.Sections {
			for _, e := range cat.Entries[s] {
				fmt.Printf("%-9s %-28s %-8s %s\n", s, e.Name, e.Tag, e.About)
			}
		}
		return
	}

	if _, err := tea.NewProgram(ui.New(cat, env, warn)).Run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
