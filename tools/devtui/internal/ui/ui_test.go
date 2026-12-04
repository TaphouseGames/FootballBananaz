package ui

import "testing"

func TestReflow(t *testing.T) {
	in := "# Title\nOne line\nand its end.\n\n- an item\n  that goes on\n- another\n\n```\ncode a\ncode b\n```\nAfter\nthe code.\n1. first\nmore of it\n   indented stays\n"
	want := "# Title\nOne line and its end.\n\n- an item\n  that goes on\n- another\n\n```\ncode a\ncode b\n```\nAfter the code.\n1. first more of it\n   indented stays\n"
	if got := Reflow(in); got != want {
		t.Errorf("got:\n%s", got)
	}
}

func TestIsErrorLine(t *testing.T) {
	for line, want := range map[string]bool{
		"SCRIPT ERROR: Invalid assignment": true,
		"   ERROR: Condition failed":       true,
		"WARNING: invalid UID":             false,
		"no ERROR: here":                   false,
	} {
		if IsErrorLine(line) != want {
			t.Errorf("%q: want %v", line, want)
		}
	}
}

func TestUserDataDir(t *testing.T) {
	got := UserDataDir("/mnt/c/Users/Sam/Documents/git/game")
	if got != "/mnt/c/Users/Sam/AppData/Roaming/Godot/app_userdata/footballBananaz" {
		t.Errorf("got %s", got)
	}
	if UserDataDir("/home/sam/game") != "" {
		t.Error("a folder outside Windows gave a user folder")
	}
}
