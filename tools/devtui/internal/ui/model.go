// Package ui is the screen: a list for each section, what the highlighted
// entry does, and the jobs started from here.
package ui

import (
	"os/exec"
	"strings"
	"time"

	"charm.land/bubbles/v2/textinput"
	tea "charm.land/bubbletea/v2"

	"footballbananaz/devtui/internal/catalog"
	"footballbananaz/devtui/internal/launch"
)

type mode int

const (
	modeList    mode = iota
	modeFilter       // typing a filter for the list
	modeArgs         // typing the arguments of the entry to start
	modeConfirm      // an entry that asks before it starts
	modeOutput       // reading one job's output
	modeQuit         // quitting with jobs still running
)

type tickMsg time.Time
type homeMsg HomeInfo
type tabMsg struct {
	name string
	err  error
}

// Model is the whole screen.
type Model struct {
	cat  catalog.Catalog
	jobs *launch.Jobs
	warn string // a problem met while loading the catalogue

	w, h    int
	section int
	cursor  map[string]int
	filter  map[string]string
	marked  map[string]bool // tests marked to run together
	scroll  int             // of the right-hand pane

	onJobs    bool // the jobs pane has the keys
	jobCursor int

	mode      mode
	input     textinput.Model
	pending   catalog.Entry
	typed     string
	viewJob   *launch.Job
	outScroll int // lines up from the end; 0 follows the output

	status      string
	home        HomeInfo
	homeLoaded  bool
	homeLoading bool
}

// New makes the screen for a loaded catalogue.
func New(cat catalog.Catalog, env launch.Env, warn string) Model {
	in := textinput.New()
	in.Prompt = ""
	in.CharLimit = 400
	return Model{
		cat:     cat,
		jobs:    &launch.Jobs{Env: env},
		warn:    warn,
		section: 1,
		cursor:  map[string]int{},
		filter:  map[string]string{},
		marked:  map[string]bool{},
		input:   in,
	}
}

func tick() tea.Cmd {
	return tea.Tick(300*time.Millisecond, func(t time.Time) tea.Msg { return tickMsg(t) })
}

func (m Model) loadHome() tea.Cmd {
	root := m.jobs.Env.Root
	return func() tea.Msg { return homeMsg(GatherHome(root)) }
}

func (m Model) Init() tea.Cmd { return tea.Batch(tick(), m.loadHome()) }

func (m Model) sectionName() string { return catalog.Sections[m.section] }

// entries is the current section's list with the filter applied.
func (m Model) entries() []catalog.Entry {
	all := m.cat.Entries[m.sectionName()]
	f := strings.ToLower(m.filter[m.sectionName()])
	if f == "" {
		return all
	}
	var out []catalog.Entry
	for _, e := range all {
		if strings.Contains(strings.ToLower(e.Name+" "+e.Tag+" "+e.About), f) {
			out = append(out, e)
		}
	}
	return out
}

func (m Model) current() (catalog.Entry, bool) {
	list := m.entries()
	i := m.cursor[m.sectionName()]
	if i < 0 || i >= len(list) {
		return catalog.Entry{}, false
	}
	return list[i], true
}

func (m *Model) move(by int) {
	if m.onJobs {
		m.jobCursor = clamp(m.jobCursor+by, 0, len(m.jobs.List)-1)
		return
	}
	if m.sectionName() == catalog.Home {
		m.scroll = max(0, m.scroll+by)
		return
	}
	name := m.sectionName()
	m.cursor[name] = clamp(m.cursor[name]+by, 0, len(m.entries())-1)
	m.scroll = 0
}

func (m *Model) setSection(i int) {
	m.section = (i + len(catalog.Sections)) % len(catalog.Sections)
	m.scroll = 0
	m.onJobs = false
}

func clamp(v, lo, hi int) int {
	if hi < lo {
		return lo
	}
	return min(max(v, lo), hi)
}

func (m Model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.WindowSizeMsg:
		m.w, m.h = msg.Width, msg.Height
		return m, nil
	case tickMsg:
		m.jobs.Pump()
		return m, tick()
	case homeMsg:
		m.home, m.homeLoaded, m.homeLoading = HomeInfo(msg), true, false
		return m, nil
	case tabMsg:
		if msg.err != nil {
			m.status = msg.err.Error()
		} else {
			m.status = "Opened a Claude tab for " + msg.name + "."
		}
		return m, nil
	case tea.PasteMsg:
		if m.mode == modeArgs || m.mode == modeFilter {
			var cmd tea.Cmd
			m.input, cmd = m.input.Update(msg)
			return m, cmd
		}
		return m, nil
	case tea.KeyPressMsg:
		switch m.mode {
		case modeFilter, modeArgs:
			return m.typing(msg)
		case modeConfirm:
			return m.confirming(msg)
		case modeOutput:
			return m.reading(msg)
		case modeQuit:
			if k := msg.String(); k == "y" || k == "q" || k == "enter" {
				m.jobs.StopCaptured()
				return m, tea.Quit
			}
			m.mode = modeList
			return m, nil
		}
		return m.browsing(msg)
	}
	return m, nil
}

func (m Model) browsing(msg tea.KeyPressMsg) (tea.Model, tea.Cmd) {
	m.status = ""
	key := msg.String()
	switch key {
	case "ctrl+c", "q":
		if m.jobs.Busy(false) > 0 {
			m.mode = modeQuit
			return m, nil
		}
		return m, tea.Quit
	case "1", "2", "3", "4", "5", "6":
		m.setSection(int(key[0] - '1'))
	case "left", "h":
		m.setSection(m.section - 1)
	case "right", "l":
		m.setSection(m.section + 1)
	case "tab":
		m.onJobs = !m.onJobs && len(m.jobs.List) > 0
		m.jobCursor = clamp(m.jobCursor, 0, len(m.jobs.List)-1)
	case "up", "k":
		m.move(-1)
	case "down", "j":
		m.move(1)
	case "home", "g":
		m.move(-1 << 20)
	case "end", "G":
		m.move(1 << 20)
	case "pgup":
		m.scroll = max(0, m.scroll-m.bodyHeight()/2)
	case "pgdown":
		m.scroll += m.bodyHeight() / 2
	case "/":
		if m.sectionName() != catalog.Home && !m.onJobs {
			m.mode = modeFilter
			m.input.SetValue(m.filter[m.sectionName()])
			m.input.CursorEnd()
			return m, m.input.Focus()
		}
	case "esc":
		if m.onJobs {
			m.onJobs = false
		} else {
			m.filter[m.sectionName()] = ""
			m.cursor[m.sectionName()] = 0
		}
	case "a", "enter":
		if m.onJobs {
			return m.openOutput()
		}
		if e, ok := m.current(); ok {
			return m.begin(e)
		}
	case "space":
		if e, ok := m.current(); ok && e.Section == catalog.Checks && !m.onJobs {
			m.marked[e.Name] = !m.marked[e.Name]
			m.move(1)
		}
	case "r":
		return m.runMarked()
	case "R":
		if !m.homeLoading {
			m.homeLoading = true
			return m, m.loadHome()
		}
	case "x":
		if j := m.selectedJob(); j != nil {
			j.Stop()
			m.status = "Stopped " + j.Entry.Name + "."
		}
	case "c":
		m.jobs.ClearOver()
		m.jobCursor = clamp(m.jobCursor, 0, len(m.jobs.List)-1)
		m.onJobs = m.onJobs && len(m.jobs.List) > 0
	case "o":
		return m.openFolder()
	}
	return m, nil
}

// selectedJob is the job x and enter act on: the highlighted one in the jobs
// pane, or from a list the newest job of the highlighted entry.
func (m Model) selectedJob() *launch.Job {
	if m.onJobs {
		if m.jobCursor < len(m.jobs.List) {
			return m.jobs.List[m.jobCursor]
		}
		return nil
	}
	e, ok := m.current()
	if !ok {
		return nil
	}
	for i := len(m.jobs.List) - 1; i >= 0; i-- {
		if j := m.jobs.List[i]; j.Entry.Name == e.Name && j.Entry.Section == e.Section && !j.State().Over() {
			return j
		}
	}
	return nil
}

func (m Model) openOutput() (tea.Model, tea.Cmd) {
	if j := m.selectedJob(); j != nil {
		m.viewJob, m.outScroll, m.mode = j, 0, modeOutput
	}
	return m, nil
}

func (m Model) openFolder() (tea.Model, tea.Cmd) {
	dir := ""
	if m.onJobs {
		if j := m.selectedJob(); j != nil {
			if j.Entry.OutDir != "" {
				dir = m.jobs.Env.OutDir(j.Entry.OutDir)
			} else {
				dir = m.jobs.Env.OutRoot() + "/logs"
			}
		}
	} else if e, ok := m.current(); ok && e.OutDir != "" {
		dir = m.jobs.Env.OutDir(e.OutDir)
	}
	if dir == "" {
		m.status = "This entry has no folder of its own to open."
		return m, nil
	}
	win := launch.WinPath(dir, '\\')
	m.status = "Opening " + win
	return m, func() tea.Msg {
		exec.Command("explorer.exe", win).Run() // explorer's exit code says nothing
		return nil
	}
}

// begin starts an entry, asking for its arguments and its confirmation first.
func (m Model) begin(e catalog.Entry) (tea.Model, tea.Cmd) {
	m.pending, m.typed = e, ""
	if e.TakesArgs() {
		m.mode = modeArgs
		m.input.SetValue(e.Default)
		m.input.CursorEnd()
		return m, m.input.Focus()
	}
	return m.confirmOrLaunch()
}

func (m Model) confirmOrLaunch() (tea.Model, tea.Cmd) {
	if m.pending.Confirm != "" {
		m.mode = modeConfirm
		return m, nil
	}
	return m.launch()
}

func (m Model) launch() (tea.Model, tea.Cmd) {
	m.mode = modeList
	e, typed := m.pending, m.typed
	if e.Skill {
		root, extra := m.jobs.Env.Root, m.cat.Manifest.ClaudeArgs
		m.status = "Opening a Claude tab for " + e.Name + "…"
		return m, func() tea.Msg {
			return tabMsg{e.Name, launch.OpenTab(root, e.Name, launch.ClaudeCommand(extra, e.Name, typed))}
		}
	}
	j := m.jobs.Add(e, typed)
	if j.State() == launch.Waiting {
		m.status = e.Name + " waits for a running test to end."
	} else {
		m.status = "Started " + e.Name + "."
	}
	return m, nil
}

func (m Model) runMarked() (tea.Model, tea.Cmd) {
	n := 0
	for _, e := range m.cat.Entries[catalog.Checks] {
		if m.marked[e.Name] {
			m.jobs.Add(e, e.Default)
			n++
		}
	}
	if n == 0 {
		m.status = "Nothing is marked. Space marks a test in Checks."
		return m, nil
	}
	m.marked = map[string]bool{}
	m.status = "Queued " + plural(n, "test") + ", two at a time."
	return m, nil
}

func (m Model) typing(msg tea.KeyPressMsg) (tea.Model, tea.Cmd) {
	switch msg.String() {
	case "esc":
		m.input.Blur()
		if m.mode == modeFilter {
			m.filter[m.sectionName()] = ""
			m.cursor[m.sectionName()] = 0
		}
		m.mode = modeList
		return m, nil
	case "enter":
		m.input.Blur()
		if m.mode == modeFilter {
			m.mode = modeList
			return m, nil
		}
		m.typed = strings.TrimSpace(m.input.Value())
		return m.confirmOrLaunch()
	case "ctrl+c":
		m.input.Blur()
		m.mode = modeList
		return m, nil
	}
	var cmd tea.Cmd
	m.input, cmd = m.input.Update(msg)
	if m.mode == modeFilter {
		m.filter[m.sectionName()] = m.input.Value()
		m.cursor[m.sectionName()] = 0
		m.scroll = 0
	}
	return m, cmd
}

func (m Model) confirming(msg tea.KeyPressMsg) (tea.Model, tea.Cmd) {
	if msg.String() == "y" {
		return m.launch()
	}
	m.mode = modeList
	m.status = "Not started."
	return m, nil
}

func (m Model) reading(msg tea.KeyPressMsg) (tea.Model, tea.Cmd) {
	page := max(1, m.h-4)
	switch msg.String() {
	case "esc", "q", "enter", "backspace":
		m.mode, m.viewJob = modeList, nil
	case "up", "k":
		m.outScroll++
	case "down", "j":
		m.outScroll = max(0, m.outScroll-1)
	case "pgup":
		m.outScroll += page
	case "pgdown":
		m.outScroll = max(0, m.outScroll-page)
	case "end", "G":
		m.outScroll = 0
	case "x":
		m.viewJob.Stop()
	case "ctrl+c":
		m.mode, m.viewJob = modeList, nil
	}
	return m, nil
}
