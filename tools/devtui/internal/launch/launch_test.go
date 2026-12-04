package launch

import (
	"encoding/json"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
	"time"

	"footballbananaz/devtui/internal/catalog"
)

var env = Env{Root: "/mnt/c/Users/x/game", Godot: "/mnt/c/godot.exe", Blender: "/mnt/c/blender.exe"}

func TestArgvPlacesTypedArguments(t *testing.T) {
	got := env.Argv([]string{"godot", "--path", ".", "res://tools/kit_painter.tscn", "--", "{args}"}, []string{"player=tyrone"}, "")
	want := []string{"/mnt/c/godot.exe", "--path", ".", "res://tools/kit_painter.tscn", "--", "player=tyrone"}
	if !reflect.DeepEqual(got, want) {
		t.Errorf("got %v", got)
	}
}

func TestArgvAppendsWithoutPlaceholder(t *testing.T) {
	got := env.Argv([]string{"bash", "tools/make_mascot.sh"}, []string{"lemon"}, "")
	want := []string{"bash", "tools/make_mascot.sh", "lemon"}
	if !reflect.DeepEqual(got, want) {
		t.Errorf("got %v", got)
	}
}

func TestArgvFillsOutputFolder(t *testing.T) {
	got := env.Argv([]string{"godot", "--", "{args}"}, []string{"out={out}", "home=BAN"}, "kit_gallery")
	want := []string{"/mnt/c/godot.exe", "--", "out=C:/Users/x/game/tools/devtui/out/kit_gallery", "home=BAN"}
	if !reflect.DeepEqual(got, want) {
		t.Errorf("got %v", got)
	}
}

func TestArgvKeepsGodotAsAnArgument(t *testing.T) {
	got := env.Argv([]string{"python.exe", "x.py", "godot"}, nil, "")
	if got[2] != "godot" {
		t.Errorf("got %v", got)
	}
}

func TestWinPath(t *testing.T) {
	if got := WinPath("/mnt/c/Users/x/game", '\\'); got != `C:\Users\x\game` {
		t.Errorf("got %s", got)
	}
	if got := WinPath("/home/andre/x", '\\'); got != "/home/andre/x" {
		t.Errorf("got %s", got)
	}
}

func TestClaudeCommand(t *testing.T) {
	if got := ClaudeCommand(nil, "make-mascot", " strawberry "); got != `claude '/make-mascot strawberry'` {
		t.Errorf("got %s", got)
	}
	if got := ClaudeCommand([]string{"--model", "opus"}, "make-team-players", ""); got != `claude '--model' 'opus' '/make-team-players'` {
		t.Errorf("got %s", got)
	}
	if got := ClaudeCommand(nil, "make-team-players", "it's a head"); got != `claude '/make-team-players it'\''s a head'` {
		t.Errorf("got %s", got)
	}
}

func TestTabRequest(t *testing.T) {
	var req struct {
		Name, Folder string
		Argv         []string
	}
	if err := json.Unmarshal([]byte(TabRequest("/mnt/c/Users/x/game", "Ubuntu", "zsh", "make-mascot", "claude '/make-mascot'")), &req); err != nil {
		t.Fatal(err)
	}
	if req.Folder != `C:\Users\x\game` || req.Name != "make-mascot" {
		t.Errorf("folder %q name %q", req.Folder, req.Name)
	}
	want := []string{"wsl.exe", "-d", "Ubuntu", "--cd", "/mnt/c/Users/x/game", "--", "zsh", "-lic", "claude '/make-mascot'; exec zsh -l"}
	if !reflect.DeepEqual(req.Argv, want) {
		t.Errorf("argv %v", req.Argv)
	}
}

func TestVerdict(t *testing.T) {
	if Verdict(0, []byte("PASSED\n")) != Passed {
		t.Error("a clean run did not pass")
	}
	if Verdict(1, []byte("FAILED: x\n")) != Failed {
		t.Error("exit code 1 passed")
	}
	if Verdict(0, []byte("SCRIPT ERROR: Invalid assignment\nPASSED\n")) != Failed {
		t.Error("a script error passed")
	}
}

func TestTimeoutOnlyForTests(t *testing.T) {
	if Timeout(catalog.Entry{Section: catalog.Play}) != 0 {
		t.Error("a server would be stopped after a while")
	}
	if got := Timeout(catalog.Entry{Section: catalog.Checks, Seconds: 30}); got != 210*time.Second {
		t.Errorf("got %v", got)
	}
}

func wait(t *testing.T, j *Job) State {
	t.Helper()
	for i := 0; i < 400; i++ {
		if s := j.State(); s.Over() {
			return s
		}
		time.Sleep(25 * time.Millisecond)
	}
	t.Fatalf("job %s did not end", j.Entry.Name)
	return 0
}

func TestJobRunsAndKeepsOutput(t *testing.T) {
	js := &Jobs{Env: Env{Root: t.TempDir()}}
	ok := js.Add(catalog.Entry{Section: catalog.Pipeline, Name: "say", Run: []string{"sh", "-c", "echo hello {args}"}}, "there")
	bad := js.Add(catalog.Entry{Section: catalog.Pipeline, Name: "bad", Run: []string{"sh", "-c", "exit 3"}}, "")
	if wait(t, ok) != Passed {
		t.Error("echo did not pass")
	}
	if wait(t, bad) != Failed {
		t.Error("exit 3 did not fail")
	}
	tail := strings.Join(ok.Tail(10), "\n")
	if !strings.Contains(tail, "hello") {
		t.Errorf("output was %q", tail)
	}
	if _, err := os.Stat(filepath.Join(js.Env.OutRoot(), "logs")); err != nil {
		t.Error("no log folder")
	}
}

func TestStopEndsEveryStep(t *testing.T) {
	js := &Jobs{Env: Env{Root: t.TempDir()}}
	j := js.Add(catalog.Entry{Section: catalog.Play, Name: "match", Steps: []catalog.Step{
		{Name: "server", Run: []string{"sleep", "30"}},
		{Name: "client", Run: []string{"sleep", "30"}},
	}}, "")
	time.Sleep(200 * time.Millisecond)
	j.Stop()
	if wait(t, j) != Stopped {
		t.Error("the job was not stopped")
	}
}

func TestLastStepEndingEndsTheJob(t *testing.T) {
	js := &Jobs{Env: Env{Root: t.TempDir()}}
	j := js.Add(catalog.Entry{Section: catalog.Play, Name: "match", Steps: []catalog.Step{
		{Name: "server", Run: []string{"sleep", "30"}},
		{Name: "client", Run: []string{"true"}},
	}}, "")
	if wait(t, j) != Passed {
		t.Error("the job did not end with its last step")
	}
}

func TestQueueRunsTwoTestsAtATime(t *testing.T) {
	js := &Jobs{Env: Env{Root: t.TempDir()}}
	check := func(name string, alone bool) catalog.Entry {
		return catalog.Entry{Section: catalog.Checks, Name: name, Run: []string{"sleep", "0.3"}, Alone: alone}
	}
	a, b, c := js.Add(check("a", false), ""), js.Add(check("b", false), ""), js.Add(check("c", true), "")
	d := js.Add(check("d", false), "")
	if a.State() != Running || b.State() != Running || c.State() != Waiting || d.State() != Waiting {
		t.Fatalf("states %v %v %v %v", a.State(), b.State(), c.State(), d.State())
	}
	wait(t, a)
	wait(t, b)
	js.Pump()
	if c.State() != Running || d.State() != Waiting {
		t.Fatalf("after two ended: c %v d %v (c runs alone)", c.State(), d.State())
	}
	wait(t, c)
	js.Pump()
	if d.State() != Running {
		t.Errorf("d is %v", d.State())
	}
	d.Stop()
	wait(t, d)
}
