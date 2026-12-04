package catalog

import (
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// ParseSkill splits a SKILL.md into its frontmatter values and its body.
// Values are single lines or indented continuations; that is all the
// project's skills use.
func ParseSkill(text string) (meta map[string]string, body string) {
	meta = map[string]string{}
	text = strings.ReplaceAll(text, "\r\n", "\n")
	if !strings.HasPrefix(text, "---\n") {
		return meta, text
	}
	end := strings.Index(text[4:], "\n---")
	if end < 0 {
		return meta, text
	}
	front := text[4 : 4+end]
	body = strings.TrimLeft(text[4+end+4:], "\n")
	key := ""
	for _, line := range strings.Split(front, "\n") {
		if key != "" && (strings.HasPrefix(line, " ") || strings.HasPrefix(line, "\t")) {
			meta[key] = strings.TrimSpace(meta[key] + " " + strings.TrimSpace(line))
			continue
		}
		k, v, ok := strings.Cut(line, ":")
		if !ok || strings.ContainsAny(k, " \t") {
			continue
		}
		key = k
		v = strings.TrimSpace(v)
		if v == ">" || v == "|" || v == ">-" || v == "|-" {
			v = ""
		}
		meta[key] = unquote(v)
	}
	return meta, body
}

func unquote(s string) string {
	if len(s) >= 2 && (s[0] == '"' || s[0] == '\'') && s[len(s)-1] == s[0] {
		return s[1 : len(s)-1]
	}
	return s
}

// LoadSkills reads every skill under <root>/.claude/skills.
func LoadSkills(root string) []Entry {
	paths, _ := filepath.Glob(filepath.Join(root, ".claude", "skills", "*", "SKILL.md"))
	sort.Strings(paths)
	var out []Entry
	for _, p := range paths {
		data, err := os.ReadFile(p)
		if err != nil {
			continue
		}
		meta, body := ParseSkill(string(data))
		name := meta["name"]
		if name == "" {
			name = filepath.Base(filepath.Dir(p))
		}
		args := meta["argument-hint"]
		if args == "" {
			args = "anything the skill should know (may be left empty)"
		}
		out = append(out, Entry{
			Section: Skills,
			Name:    name,
			About:   meta["description"],
			Detail:  body,
			Args:    args,
			Skill:   true,
		})
	}
	return out
}
