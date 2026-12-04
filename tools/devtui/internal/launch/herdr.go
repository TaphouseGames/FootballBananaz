package launch

import (
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

// herdr is a Windows program whose terminals here run a WSL shell. Tried on
// 2026-12-04 with herdr-app 0.1.18: tab.new wants a Windows folder, and its
// argv is started on the Windows side, so the command goes through wsl.exe
// into a login shell. Without "space" the tab lands in the selected space,
// which is the one the TUI's key was pressed in.

// ShellQuote makes one word of s for a POSIX shell.
func ShellQuote(s string) string {
	if s == "" {
		return "''"
	}
	return "'" + strings.ReplaceAll(s, "'", `'\''`) + "'"
}

// ClaudeCommand is the shell line of a Claude session that starts on a
// skill: claude <extra words> '/<skill> <args>'.
func ClaudeCommand(extra []string, skill, args string) string {
	prompt := "/" + skill
	if args = strings.TrimSpace(args); args != "" {
		prompt += " " + args
	}
	words := []string{"claude"}
	for _, w := range extra {
		words = append(words, ShellQuote(w))
	}
	return strings.Join(append(words, ShellQuote(prompt)), " ")
}

// TabRequest is the JSON herdr-app's tab.new takes for a tab named name that
// runs the shell line command in root. The shell stays open afterwards.
func TabRequest(root, distro, shell, name, command string) string {
	if shell == "" {
		shell = "bash"
	}
	line := command + "; exec " + shell + " -l"
	req := map[string]any{
		"name":   name,
		"folder": WinPath(root, '\\'),
		"argv":   []string{"wsl.exe", "-d", distro, "--cd", root, "--", shell, "-lic", line},
	}
	data, _ := json.Marshal(req)
	return string(data)
}

// OpenTab opens the tab. The error carries the request, so it can be run by
// hand when herdr is not there.
func OpenTab(root, name, command string) error {
	distro := os.Getenv("WSL_DISTRO_NAME")
	if distro == "" {
		distro = "Ubuntu"
	}
	req := TabRequest(root, distro, filepath.Base(os.Getenv("SHELL")), name, command)
	if _, err := exec.LookPath("herdr-app.exe"); err != nil {
		return fmt.Errorf("herdr-app.exe is not on PATH; run it yourself: %s", command)
	}
	out, err := exec.Command("herdr-app.exe", "do", "tab.new", req).CombinedOutput()
	text := strings.TrimSpace(string(out))
	if err != nil {
		return fmt.Errorf("herdr: %s", text)
	}
	var reply struct {
		Error string `json:"error"`
	}
	if json.Unmarshal(out, &reply) == nil && reply.Error != "" {
		return fmt.Errorf("herdr: %s", reply.Error)
	}
	return nil
}
