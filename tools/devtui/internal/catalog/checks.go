package catalog

import (
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// ParseCheck reads the header comment of a script in tests/. ok is false for
// a file that is not run by itself: no line with its own --script path, or
// "extends SceneTree" commented out.
func ParseCheck(name, text string) (e Entry, ok bool) {
	text = strings.ReplaceAll(text, "\r\n", "\n")
	lines := strings.Split(text, "\n")
	script := "res://tests/" + name + ".gd"
	var header []string
	var run []string
	extends := false
	for _, line := range lines {
		trimmed := strings.TrimSpace(line)
		if strings.HasPrefix(trimmed, "extends SceneTree") {
			extends = true
			continue
		}
		if !strings.HasPrefix(trimmed, "##") {
			if len(header) > 0 && trimmed != "" {
				break // the header is over at the first line of code
			}
			continue
		}
		c := strings.TrimPrefix(strings.TrimPrefix(trimmed, "##"), " ")
		header = append(header, c)
		if run == nil && strings.Contains(c, "--script "+script) {
			run = engineArgs(c)
		}
	}
	if !extends || run == nil {
		return Entry{}, false
	}
	headless := false
	for _, a := range run {
		if a == "--headless" {
			headless = true
		}
	}
	e = Entry{
		Section:  Checks,
		Name:     name,
		Detail:   strings.TrimSpace(strings.Join(header, "\n")),
		About:    firstSentence(header),
		Run:      append(append([]string{"godot"}, run...), "--", "{args}"),
		Windowed: !headless,
		Tag:      "check",
		Args:     "see the arguments below (may be left empty)",
	}
	switch {
	case strings.HasSuffix(name, "_gallery") || name == "screenshot_tour" ||
		name == "base_proof" || name == "stadium_perf":
		e.Tag = "gallery"
	case !strings.HasSuffix(name, "_check") && name != "smoke_test":
		e.Tag = "probe"
	}
	if strings.Contains(e.Detail, "out=") {
		e.OutDir = name
		if e.Windowed {
			e.Default = "out={out}"
		}
	}
	return e, true
}

// engineArgs takes the words of a "Run:" line that go to Godot itself: from
// the first one starting with "--" up to the "--" that opens the user args.
func engineArgs(line string) []string {
	var out []string
	for _, w := range strings.Fields(line) {
		if w == "--" || w == "[--" {
			break
		}
		if len(out) == 0 && !strings.HasPrefix(w, "--") {
			continue // "Run:", "godot"
		}
		out = append(out, w)
	}
	return out
}

func firstSentence(header []string) string {
	var words []string
	for _, l := range header {
		l = strings.TrimSpace(l)
		if l == "" || strings.HasPrefix(l, "Run") || strings.HasPrefix(l, "--") {
			if len(words) > 0 {
				break
			}
			continue
		}
		words = append(words, l)
		if strings.HasSuffix(l, ".") || strings.HasSuffix(l, ":") {
			break
		}
	}
	return strings.Join(words, " ")
}

// LoadChecks reads every runnable script in <root>/tests.
func LoadChecks(root string) []Entry {
	paths, _ := filepath.Glob(filepath.Join(root, "tests", "*.gd"))
	sort.Strings(paths)
	var out []Entry
	for _, p := range paths {
		data, err := os.ReadFile(p)
		if err != nil {
			continue
		}
		name := strings.TrimSuffix(filepath.Base(p), ".gd")
		if e, ok := ParseCheck(name, string(data)); ok {
			out = append(out, e)
		}
	}
	return out
}
