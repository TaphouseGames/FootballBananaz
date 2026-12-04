package ui

import (
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
)

// HomeInfo is what the Home section shows.
type HomeInfo struct {
	Branch  string
	Changes []string
	Commits []string
	Godot   []string // running Godot processes
	Counts  []string
	LogName string
	Errors  []string // error lines of the newest log
	LogTail []string
}

func run(dir, name string, args ...string) []string {
	cmd := exec.Command(name, args...)
	cmd.Dir = dir
	out, err := cmd.Output()
	if err != nil {
		return nil
	}
	text := strings.TrimRight(strings.ReplaceAll(string(out), "\r\n", "\n"), "\n")
	if text == "" {
		return nil
	}
	return strings.Split(text, "\n")
}

func count(pattern string) int {
	m, _ := filepath.Glob(pattern)
	return len(m)
}

// UserDataDir is the game's user:// folder on Windows, seen from WSL, for a
// project under /mnt/<drive>/Users/<name>/; "" elsewhere.
func UserDataDir(root string) string {
	parts := strings.Split(root, "/")
	if len(parts) < 5 || parts[1] != "mnt" || parts[3] != "Users" {
		return ""
	}
	return filepath.Join("/", "mnt", parts[2], "Users", parts[4],
		"AppData", "Roaming", "Godot", "app_userdata", "footballBananaz")
}

// IsErrorLine picks out what Godot prints for an error.
func IsErrorLine(line string) bool {
	l := strings.TrimSpace(line)
	return strings.HasPrefix(l, "ERROR:") || strings.HasPrefix(l, "SCRIPT ERROR:") ||
		strings.HasPrefix(l, "USER ERROR:") || strings.HasPrefix(l, "USER SCRIPT ERROR:")
}

// GatherHome looks the project over. It starts a few Windows programs, so it
// takes a second or two and is run off the UI's thread.
func GatherHome(root string) HomeInfo {
	var h HomeInfo

	status := run(root, "git.exe", "status", "--short", "--branch")
	if len(status) > 0 {
		h.Branch = strings.TrimPrefix(status[0], "## ")
		h.Changes = status[1:]
	}
	h.Commits = run(root, "git.exe", "log", "--oneline", "-6")

	for _, line := range run(root, "tasklist.exe", "/FO", "CSV", "/NH") {
		if !strings.Contains(strings.ToLower(line), "godot") {
			continue
		}
		f := strings.Split(strings.Trim(line, `"`), `","`)
		if len(f) >= 5 {
			h.Godot = append(h.Godot, f[0]+"  pid "+f[1]+"  "+f[4])
		}
	}

	clips := 0
	filepath.WalkDir(filepath.Join(root, "assets", "audio", "players"), func(p string, d os.DirEntry, err error) error {
		if err == nil && !d.IsDir() && !strings.HasSuffix(p, ".import") {
			clips++
		}
		return nil
	})
	h.Counts = []string{
		plural(count(filepath.Join(root, "resources", "teams", "*.tres")), "team") + ", " +
			plural(count(filepath.Join(root, "resources", "rosters", "*.tres")), "roster"),
		plural(count(filepath.Join(root, "resources", "plays", "offense", "*.tres")), "offense play") + ", " +
			plural(count(filepath.Join(root, "resources", "plays", "defense", "*.tres")), "defense play"),
		plural(clips, "player voice clip"),
		plural(count(filepath.Join(root, ".claude", "skills", "*", "SKILL.md")), "skill") + ", " +
			plural(count(filepath.Join(root, "tests", "*.gd")), "script") + " in tests/",
	}

	if dir := UserDataDir(root); dir != "" {
		logs, _ := filepath.Glob(filepath.Join(dir, "logs", "godot*.log"))
		sort.Slice(logs, func(a, b int) bool { return modTime(logs[a]) > modTime(logs[b]) })
		if len(logs) > 0 {
			h.LogName = filepath.Base(logs[0])
			data, _ := os.ReadFile(logs[0])
			lines := strings.Split(strings.TrimRight(strings.ReplaceAll(string(data), "\r\n", "\n"), "\n"), "\n")
			for _, l := range lines {
				if IsErrorLine(l) {
					h.Errors = append(h.Errors, strings.TrimSpace(l))
				}
			}
			if len(lines) > 200 {
				lines = lines[len(lines)-200:]
			}
			h.LogTail = lines
		}
	}
	return h
}

func modTime(path string) int64 {
	info, err := os.Stat(path)
	if err != nil {
		return 0
	}
	return info.ModTime().UnixNano()
}

func plural(n int, word string) string {
	s := strconv.Itoa(n) + " " + word
	if n != 1 {
		s += "s"
	}
	return s
}
