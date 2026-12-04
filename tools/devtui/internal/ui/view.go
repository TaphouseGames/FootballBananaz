package ui

import (
	"fmt"
	"strings"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/x/ansi"

	"footballbananaz/devtui/internal/catalog"
	"footballbananaz/devtui/internal/launch"
)

var (
	accent   = lipgloss.NewStyle().Foreground(lipgloss.Color("#F5C518")).Bold(true)
	dim      = lipgloss.NewStyle().Foreground(lipgloss.Color("#8A8A8A"))
	good     = lipgloss.NewStyle().Foreground(lipgloss.Color("#5FD787"))
	bad      = lipgloss.NewStyle().Foreground(lipgloss.Color("#FF6B6B"))
	caution  = lipgloss.NewStyle().Foreground(lipgloss.Color("#FFAF5F"))
	selected = lipgloss.NewStyle().Foreground(lipgloss.Color("#1A1A1A")).Background(lipgloss.Color("#F5C518")).Bold(true)
	heading  = lipgloss.NewStyle().Bold(true)
)

// line is one row of a pane: plain text and how to draw it.
type line struct {
	text  string
	style lipgloss.Style
	raw   bool // text is already styled and cut to width
}

func plain(s string) line { return line{text: s} }

// wrap breaks text into lines of at most w columns, all in one style.
func wrap(text string, w int, style lipgloss.Style) []line {
	var out []line
	for _, l := range strings.Split(ansi.Wrap(strings.ReplaceAll(text, "\t", "    "), max(w, 8), ""), "\n") {
		out = append(out, line{text: l, style: style})
	}
	return out
}

func fit(s string, w int) string {
	s = ansi.Truncate(s, w, "…")
	if gap := w - lipgloss.Width(s); gap > 0 {
		s += strings.Repeat(" ", gap)
	}
	return s
}

// box draws a titled frame w columns wide and h rows high round the lines.
func box(title string, lines []line, w, h int, active bool) string {
	frame := dim
	if active {
		frame = accent
	}
	inner := w - 4
	top := "╭─ " + ansi.Truncate(title, max(w-6, 1), "…") + " "
	top += strings.Repeat("─", max(0, w-1-lipgloss.Width(top))) + "╮"
	var b strings.Builder
	b.WriteString(frame.Render(top) + "\n")
	for i := 0; i < h-2; i++ {
		content := strings.Repeat(" ", inner)
		if i < len(lines) {
			l := lines[i]
			if l.raw {
				content = l.text
			} else {
				content = l.style.Render(fit(l.text, inner))
			}
		}
		b.WriteString(frame.Render("│") + " " + content + " " + frame.Render("│") + "\n")
	}
	b.WriteString(frame.Render("╰" + strings.Repeat("─", w-2) + "╯"))
	return b.String()
}

func (m Model) jobsHeight() int {
	if len(m.jobs.List) == 0 {
		return 0
	}
	return min(len(m.jobs.List), 5) + 2
}

// bodyHeight is the height of the two panes, frames included.
func (m Model) bodyHeight() int { return max(m.h-3-m.jobsHeight(), 5) }

func (m Model) View() tea.View {
	var s string
	switch {
	case m.w < 40 || m.h < 12:
		s = "The window is too small for the dev TUI."
	case m.mode == modeOutput && m.viewJob != nil:
		s = m.outputView()
	default:
		s = m.mainView()
	}
	v := tea.NewView(s)
	v.AltScreen = true
	v.WindowTitle = "Bananaz dev"
	return v
}

func (m Model) mainView() string {
	parts := []string{m.header()}
	bh := m.bodyHeight()
	if m.sectionName() == catalog.Home {
		lines := m.homeLines(m.w - 4)
		parts = append(parts, box("Home", scrolled(lines, m.scroll, bh-2), m.w, bh, !m.onJobs))
	} else {
		lw := clamp(m.w/3, 28, 44)
		rw := m.w - lw
		title := "—"
		var detail []line
		if e, ok := m.current(); ok {
			title = e.Name
			detail = m.detailLines(e, rw-4)
		}
		left := box(m.listTitle(), m.listLines(lw-4, bh-2), lw, bh, !m.onJobs)
		right := box(title, scrolled(detail, m.scroll, bh-2), rw, bh, false)
		parts = append(parts, lipgloss.JoinHorizontal(lipgloss.Top, left, right))
	}
	if jh := m.jobsHeight(); jh > 0 {
		parts = append(parts, box("Jobs", m.jobLines(m.w-4, jh-2), m.w, jh, m.onJobs))
	}
	parts = append(parts, m.footer())
	return strings.Join(parts, "\n")
}

func scrolled(lines []line, by, rows int) []line {
	by = clamp(by, 0, len(lines)-rows)
	return lines[by:]
}

func (m Model) header() string {
	s := accent.Render(" Bananaz dev ") + " "
	for i, name := range catalog.Sections {
		label := fmt.Sprintf(" %d %s ", i+1, name)
		if i == m.section {
			s += selected.Render(label)
		} else {
			s += dim.Render(label)
		}
	}
	right := ""
	if m.homeLoaded && m.home.Branch != "" {
		branch, _, _ := strings.Cut(m.home.Branch, "...")
		right = branch
		if len(m.home.Changes) > 0 {
			right += caution.Render(fmt.Sprintf(" ±%d", len(m.home.Changes)))
		} else {
			right += good.Render(" ✓")
		}
	}
	gap := m.w - lipgloss.Width(s) - lipgloss.Width(right) - 1
	if gap < 1 {
		return s
	}
	return s + strings.Repeat(" ", gap) + right
}

func (m Model) listTitle() string {
	t := m.sectionName()
	if f := m.filter[t]; f != "" {
		t += " /" + f
	}
	if n := m.markedCount(); n > 0 && m.sectionName() == catalog.Checks {
		t += fmt.Sprintf(" (%d marked)", n)
	}
	return t
}

func (m Model) markedCount() int {
	n := 0
	for _, on := range m.marked {
		if on {
			n++
		}
	}
	return n
}

// lastJob is the newest job of an entry started in this sitting.
func (m Model) lastJob(e catalog.Entry) *launch.Job {
	for i := len(m.jobs.List) - 1; i >= 0; i-- {
		if j := m.jobs.List[i]; j.Entry.Name == e.Name && j.Entry.Section == e.Section {
			return j
		}
	}
	return nil
}

func stateIcon(j *launch.Job) string {
	switch j.State() {
	case launch.Waiting:
		return dim.Render("…")
	case launch.Running:
		return accent.Render("●")
	case launch.Passed:
		return good.Render("✓")
	case launch.Failed, launch.TimedOut:
		if j.Entry.Known {
			return caution.Render("✗")
		}
		return bad.Render("✗")
	}
	return dim.Render("■")
}

func (m Model) listLines(w, rows int) []line {
	list := m.entries()
	if len(list) == 0 {
		return []line{{text: "Nothing here.", style: dim}}
	}
	cur := m.cursor[m.sectionName()]
	first := clamp(cur-rows/2, 0, len(list)-rows)
	var out []line
	for i := first; i < len(list) && len(out) < rows; i++ {
		e := list[i]
		mark := "  "
		if i == cur {
			mark = "▸ "
		}
		if m.marked[e.Name] && e.Section == catalog.Checks {
			mark += "◆ "
		}
		tail, tailW := "", 0
		if e.Tag == "gallery" || e.Tag == "probe" {
			tail, tailW = " "+e.Tag, len(e.Tag)+1
		}
		if e.Known {
			tail, tailW = tail+" !", tailW+2
		}
		icon := " "
		if j := m.lastJob(e); j != nil {
			icon = stateIcon(j)
		}
		name := fit(mark+e.Name, w-tailW-2)
		if i == cur && !m.onJobs {
			out = append(out, line{raw: true, text: selected.Render(name+tail) + " " + icon})
		} else if i == cur {
			out = append(out, line{raw: true, text: heading.Render(name) + dim.Render(tail) + " " + icon})
		} else {
			out = append(out, line{raw: true, text: name + dim.Render(tail) + " " + icon})
		}
	}
	return out
}

func command(run []string) string { return strings.Join(run, " ") }

func (m Model) detailLines(e catalog.Entry, w int) []line {
	var out []line
	add := func(ls ...line) { out = append(out, ls...) }
	if e.About != "" && e.Section != catalog.Checks { // a test's header, below, opens with it
		add(wrap(e.About, w, lipgloss.NewStyle())...)
		add(plain(""))
	}
	if e.Known {
		add(wrap("Fails for a known reason: a red result here is not a regression by itself.", w, caution)...)
	}
	if e.Note != "" {
		add(wrap(e.Note, w, caution)...)
	}
	if e.Alone {
		add(wrap("Runs alone: it waits until no other test is running.", w, dim)...)
	}
	if e.Seconds > 0 {
		add(line{text: "Usually takes " + (time.Duration(e.Seconds) * time.Second).String() + ".", style: dim})
	}
	if e.Confirm != "" {
		add(wrap("Asks before it starts.", w, dim)...)
	}
	if e.Known || e.Note != "" || e.Alone || e.Seconds > 0 || e.Confirm != "" {
		add(plain(""))
	}
	if e.TakesArgs() {
		add(line{text: "Arguments", style: heading})
		add(wrap(e.Args, w, dim)...)
		add(plain(""))
	}
	add(line{text: "Starts", style: heading})
	if e.Skill {
		add(wrap("claude \"/"+e.Name+" <arguments>\" in a new herdr tab of this space", w, dim)...)
	}
	for _, s := range e.AllSteps() {
		text := command(s.Run)
		if s.Delay > 0 {
			text = fmt.Sprintf("after %d s: %s", s.Delay, text)
		}
		add(wrap(text, w, dim)...)
	}
	if e.OutDir != "" {
		add(wrap("{out} is tools/devtui/out/"+e.OutDir+"  (o opens it)", w, dim)...)
	}
	if e.Detail != "" {
		add(plain(""), line{text: strings.Repeat("─", w), style: dim})
		add(wrap(Reflow(e.Detail), w, lipgloss.NewStyle())...)
	}
	return out
}

func stateWord(j *launch.Job) string {
	switch j.State() {
	case launch.Waiting:
		return "waiting"
	case launch.Running:
		return "running"
	case launch.Passed:
		if j.Entry.Section == catalog.Checks {
			return "passed"
		}
		return "ended"
	case launch.Failed:
		if p := j.Problem(); p != "" {
			return p
		}
		if j.Entry.Known {
			return "failed (known)"
		}
		return "failed"
	case launch.TimedOut:
		return "timed out"
	}
	return "stopped"
}

func (m Model) jobLines(w, rows int) []line {
	first := clamp(m.jobCursor-rows+1, 0, len(m.jobs.List)-rows)
	if !m.onJobs {
		first = max(0, len(m.jobs.List)-rows) // the newest ones
	}
	var out []line
	for i := first; i < len(m.jobs.List) && len(out) < rows; i++ {
		j := m.jobs.List[i]
		name := j.Entry.Name
		if j.Typed != "" {
			name += " " + j.Typed
		}
		right := fmt.Sprintf("%-16s %7s", ansi.Truncate(stateWord(j), 16, "…"), j.Elapsed().Round(time.Second))
		text := fit(name, w-len(right)-3)
		if m.onJobs && i == m.jobCursor {
			text = selected.Render(text)
		}
		out = append(out, line{raw: true, text: stateIcon(j) + " " + text + " " + dim.Render(right)})
	}
	return out
}

func (m Model) homeLines(w int) []line {
	if !m.homeLoaded {
		return []line{{text: "Looking the project over…", style: dim}}
	}
	h := m.home
	var out []line
	add := func(ls ...line) { out = append(out, ls...) }
	section := func(title string) { add(plain(""), line{text: title, style: heading}) }

	if m.warn != "" {
		add(wrap(m.warn, w, bad)...)
	}
	add(line{text: "Git", style: heading})
	add(plain("  " + h.Branch))
	if len(h.Changes) == 0 {
		add(line{text: "  nothing changed", style: good})
	}
	for i, c := range h.Changes {
		if i == 10 {
			add(line{text: fmt.Sprintf("  … and %d more", len(h.Changes)-10), style: dim})
			break
		}
		add(line{text: "  " + c, style: caution})
	}
	for _, c := range h.Commits {
		add(line{text: "  " + c, style: dim})
	}

	section("Godot processes")
	if len(h.Godot) == 0 {
		add(line{text: "  none running", style: dim})
	}
	for _, g := range h.Godot {
		add(plain("  " + g))
	}

	section("Project")
	for _, c := range h.Counts {
		add(plain("  " + c))
	}

	if h.LogName != "" {
		section("Last run of the game: " + h.LogName)
		if len(h.Errors) == 0 {
			add(line{text: "  no errors", style: good})
		} else {
			add(line{text: "  " + plural(len(h.Errors), "error line"), style: bad})
			for _, e := range lastLines(h.Errors, 8) {
				add(line{text: "  " + e, style: bad})
			}
		}
		add(plain(""))
		for _, l := range lastLines(h.LogTail, 14) {
			add(line{text: "  " + l, style: dim})
		}
	}
	return out
}

func lastLines(l []string, n int) []string {
	if len(l) > n {
		return l[len(l)-n:]
	}
	return l
}

func (m Model) footer() string {
	switch m.mode {
	case modeFilter:
		return "\n" + accent.Render(" / ") + m.input.View() + dim.Render("   enter keep · esc clear")
	case modeArgs:
		return dim.Render(" "+ansi.Truncate(m.pending.Args, m.w-2, "…")) + "\n" +
			accent.Render(" "+m.pending.Name+" › ") + m.input.View() + dim.Render("   enter start · esc cancel")
	case modeConfirm:
		return "\n" + caution.Render(" "+m.pending.Confirm) + "  " + accent.Render("y") + dim.Render(" yes · any other key no")
	case modeQuit:
		return "\n" + caution.Render(fmt.Sprintf(" %s still running or waiting. Stop and quit?", plural(m.jobs.Busy(false), "job"))) +
			"  " + accent.Render("y") + dim.Render(" yes · any other key no")
	}
	keys := " a/enter start · / filter · ←→ section · tab jobs · q quit"
	switch {
	case m.onJobs:
		keys = " enter output · x stop · c clear ended · o open folder · tab back"
	case m.sectionName() == catalog.Home:
		keys = " R look again · ↑↓ scroll · ←→ section · q quit"
	case m.sectionName() == catalog.Checks:
		keys = " a/enter start · space mark · r run marked · x stop · o pictures · / filter · tab jobs · q quit"
	case m.sectionName() == catalog.Skills:
		keys = " a/enter open in a new Claude tab · pgup/pgdn read on · / filter · ←→ section · q quit"
	}
	status := m.status
	if status == "" && m.warn != "" {
		status = m.warn
	}
	return " " + ansi.Truncate(status, m.w-2, "…") + "\n" + dim.Render(ansi.Truncate(keys, m.w-1, "…"))
}

func (m Model) outputView() string {
	j := m.viewJob
	rows := m.h - 3
	all := j.Tail(4000)
	end := clamp(len(all)-m.outScroll, min(rows, len(all)), len(all))
	start := max(0, end-rows)
	var b strings.Builder
	title := stateIcon(j) + " " + heading.Render(j.Entry.Name)
	if j.Typed != "" {
		title += " " + j.Typed
	}
	title += dim.Render(fmt.Sprintf("  %s · %s", stateWord(j), j.Elapsed().Round(time.Second)))
	b.WriteString(" " + ansi.Truncate(title, m.w-2, "…") + "\n")
	b.WriteString(dim.Render(strings.Repeat("─", m.w)) + "\n")
	for i := start; i < start+rows; i++ {
		if i < end {
			text := ansi.Truncate(ansi.Strip(strings.ReplaceAll(all[i], "\t", "    ")), m.w-1, "…")
			switch {
			case IsErrorLine(text) || strings.Contains(text, "FAIL"):
				text = bad.Render(text)
			case strings.Contains(text, "PASS"):
				text = good.Render(text)
			case strings.HasPrefix(text, "$ "):
				text = dim.Render(text)
			}
			b.WriteString(text)
		}
		b.WriteString("\n")
	}
	where := "following"
	if end < len(all) {
		where = fmt.Sprintf("%d lines below", len(all)-end)
	}
	b.WriteString(dim.Render(ansi.Truncate(fmt.Sprintf(" esc back · ↑↓ pgup/pgdn scroll · end follow · x stop · %s · %s",
		where, launch.WinPath(j.LogPath, '\\')), m.w-1, "…")))
	return b.String()
}

// Reflow joins the lines of each paragraph, so text that was wrapped by hand
// for one width wraps cleanly at another. Headings, list items, tables,
// indented lines and fenced code stay as they are.
func Reflow(text string) string {
	var out []string
	fenced, open := false, false // open: the last line can take more words
	for _, l := range strings.Split(text, "\n") {
		t := strings.TrimSpace(l)
		if strings.HasPrefix(t, "```") {
			fenced = !fenced
			out, open = append(out, l), false
			continue
		}
		own := fenced || t == "" || l != strings.TrimLeft(l, " \t") ||
			strings.HasPrefix(t, "#") || strings.HasPrefix(t, "|") || strings.HasPrefix(t, "- ") ||
			strings.HasPrefix(t, "* ") || strings.HasPrefix(t, "Run") || listNumber(t)
		if !own && open {
			out[len(out)-1] += " " + t
			continue
		}
		out = append(out, l)
		// A list item goes on over the next plain lines; other own lines end there.
		open = !fenced && t != "" && (!own || strings.HasPrefix(t, "- ") || strings.HasPrefix(t, "* ") || listNumber(t))
	}
	return strings.Join(out, "\n")
}

func listNumber(t string) bool {
	i := 0
	for i < len(t) && t[i] >= '0' && t[i] <= '9' {
		i++
	}
	return i > 0 && i < len(t) && t[i] == '.'
}
