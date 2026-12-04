// Package catalog reads what the dev TUI can start: the project's skills, the
// scripts in tests/ and the tools, play and pipeline entries of catalog.toml.
package catalog

// Sections, in the order the TUI shows them.
const (
	Home     = "Home"
	Skills   = "Skills"
	Tools    = "Tools"
	Checks   = "Checks"
	Play     = "Play"
	Pipeline = "Pipeline"
)

var Sections = []string{Home, Skills, Tools, Checks, Play, Pipeline}

// Step is one process of an entry that starts several (server, bot, client).
type Step struct {
	Name  string   `toml:"name"`
	Run   []string `toml:"run"`
	Delay int      `toml:"delay"` // seconds to wait before starting it
}

// Entry is one line of a section's list.
type Entry struct {
	Section string `toml:"-"`
	Name    string `toml:"name"`
	About   string `toml:"about"` // one or two sentences
	Detail  string `toml:"-"`     // the long text of the right-hand pane
	Tag     string `toml:"-"`     // check, gallery or probe
	Skill   bool   `toml:"-"`     // opens a Claude session instead of a process

	// Run is the command. "godot" and "blender" as its first word stand for
	// the executables named in catalog.toml; "{args}" is where the typed
	// arguments go (at the end when it is absent) and "{out}" is the entry's
	// output folder.
	Run   []string `toml:"run"`
	Steps []Step   `toml:"step"`

	Args    string `toml:"args"`    // what may be typed, shown as a hint
	Default string `toml:"default"` // what the argument line starts with

	Windowed bool   `toml:"windowed"` // opens a window; left running when the TUI quits
	Confirm  string `toml:"confirm"`  // asked before starting, when set
	Seconds  int    `toml:"seconds"`  // the usual run time, 0 when unknown
	Note     string `toml:"note"`
	Known    bool   `toml:"known_failure"` // fails for a known reason
	Alone    bool   `toml:"run_alone"`     // no other Godot process beside it
	OutDir   string `toml:"-"`             // folder under tools/devtui/out, "" for none
}

// AllSteps gives the entry's processes: Steps, or Run as the only one.
func (e Entry) AllSteps() []Step {
	if len(e.Steps) > 0 {
		return e.Steps
	}
	if len(e.Run) > 0 {
		return []Step{{Name: e.Name, Run: e.Run}}
	}
	return nil
}

// TakesArgs says whether to ask for an argument line before starting.
func (e Entry) TakesArgs() bool { return e.Args != "" || e.Default != "" }
