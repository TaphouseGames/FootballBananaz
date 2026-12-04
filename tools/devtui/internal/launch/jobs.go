package launch

import (
	"bytes"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"

	"footballbananaz/devtui/internal/catalog"
)

type State int

const (
	Waiting State = iota
	Running
	Passed
	Failed
	Stopped
	TimedOut
)

func (s State) Over() bool { return s != Waiting && s != Running }

// MaxChecks is how many scripts of tests/ run side by side. More than two
// Godot processes slow each other enough to push tests past their limits.
const MaxChecks = 2

// Verdict judges a finished process by its exit code and what it printed.
// Godot prints "SCRIPT ERROR" for a runtime error and can still exit with 0.
func Verdict(exit int, log []byte) State {
	if exit != 0 || bytes.Contains(log, []byte("SCRIPT ERROR")) {
		return Failed
	}
	return Passed
}

// Timeout is how long a script of tests/ may run: a Godot test with a script
// error can hang instead of exiting.
func Timeout(e catalog.Entry) time.Duration {
	if e.Section != catalog.Checks {
		return 0
	}
	if e.Seconds > 0 {
		return time.Duration(e.Seconds*3+120) * time.Second
	}
	return 15 * time.Minute
}

// Job is one started entry: one process, or several for an entry with steps.
type Job struct {
	ID      int
	Entry   catalog.Entry
	Typed   string
	LogPath string

	env Env

	mu      sync.Mutex
	state   State
	started time.Time
	ended   time.Time
	cmds    []*exec.Cmd
	stop    chan struct{}
	stopped bool
	timeout bool
	problem string
}

func (j *Job) State() State {
	j.mu.Lock()
	defer j.mu.Unlock()
	return j.state
}

// Problem is why a job could not start, "" otherwise.
func (j *Job) Problem() string {
	j.mu.Lock()
	defer j.mu.Unlock()
	return j.problem
}

// Elapsed is how long the job has run, or ran.
func (j *Job) Elapsed() time.Duration {
	j.mu.Lock()
	defer j.mu.Unlock()
	switch {
	case j.started.IsZero():
		return 0
	case j.ended.IsZero():
		return time.Since(j.started)
	}
	return j.ended.Sub(j.started)
}

// Tail gives the last lines of the job's output.
func (j *Job) Tail(lines int) []string {
	f, err := os.Open(j.LogPath)
	if err != nil {
		return nil
	}
	defer f.Close()
	const most = 512 << 10
	if info, err := f.Stat(); err == nil && info.Size() > most {
		f.Seek(-most, io.SeekEnd)
	}
	data, _ := io.ReadAll(f)
	text := strings.ReplaceAll(string(data), "\r\n", "\n")
	all := strings.Split(strings.TrimRight(text, "\n"), "\n")
	if len(all) > lines {
		all = all[len(all)-lines:]
	}
	return all
}

// Stop ends the job's processes; a waiting job is taken off the queue.
func (j *Job) Stop() {
	j.mu.Lock()
	defer j.mu.Unlock()
	if j.state.Over() || j.stopped {
		return
	}
	j.stopped = true
	if j.state == Waiting {
		j.state = Stopped
		return
	}
	close(j.stop)
	j.killLocked()
}

func (j *Job) killLocked() {
	for _, c := range j.cmds {
		if c.Process != nil {
			pid := c.Process.Pid
			syscall.Kill(-pid, syscall.SIGTERM)
			time.AfterFunc(2*time.Second, func() { syscall.Kill(-pid, syscall.SIGKILL) })
		}
	}
}

func (j *Job) start() {
	steps := j.Entry.AllSteps()
	typed := strings.Fields(j.Typed)
	if j.Entry.OutDir != "" {
		os.MkdirAll(j.env.OutDir(j.Entry.OutDir), 0o755)
	}
	os.MkdirAll(filepath.Dir(j.LogPath), 0o755)
	log, err := os.Create(j.LogPath)
	j.mu.Lock()
	j.started = time.Now()
	j.state = Running
	if err != nil {
		j.fail("cannot write " + j.LogPath + ": " + err.Error())
		j.mu.Unlock()
		return
	}
	j.mu.Unlock()

	// The last step is the one the job is about (the game's window, the
	// test): when it ends, the job is over and the steps before it are ended.
	results := make(chan int, 1)
	for i, step := range steps {
		argv := j.env.Argv(step.Run, typed, j.Entry.OutDir)
		last := i == len(steps)-1
		go func(step catalog.Step, argv []string) {
			if step.Delay > 0 {
				select {
				case <-time.After(time.Duration(step.Delay) * time.Second):
				case <-j.stop:
					if last {
						results <- -1
					}
					return
				}
			}
			fmt.Fprintf(log, "$ %s\n", strings.Join(argv, " "))
			cmd := exec.Command(argv[0], argv[1:]...)
			cmd.Dir = j.env.Root
			cmd.Stdout, cmd.Stderr = log, log
			cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}
			j.mu.Lock()
			if j.stopped {
				j.mu.Unlock()
				if last {
					results <- -1
				}
				return
			}
			err := cmd.Start()
			if err == nil {
				j.cmds = append(j.cmds, cmd)
			}
			j.mu.Unlock()
			if err != nil {
				fmt.Fprintf(log, "could not start: %v\n", err)
				if last {
					results <- -1
				}
				return
			}
			err = cmd.Wait()
			if last {
				results <- cmd.ProcessState.ExitCode()
			} else if err != nil {
				fmt.Fprintf(log, "[%s ended: %v]\n", step.Name, err)
			}
		}(step, argv)
	}

	go func() {
		var after <-chan time.Time
		if d := Timeout(j.Entry); d > 0 {
			after = time.After(d)
		}
		var exit int
		select {
		case exit = <-results:
		case <-after:
			j.mu.Lock()
			j.timeout = true
			j.killLocked()
			j.mu.Unlock()
			exit = <-results
		}
		j.mu.Lock()
		j.killLocked() // the steps beside the last one
		j.mu.Unlock()
		log.Close()
		data, _ := os.ReadFile(j.LogPath)
		j.mu.Lock()
		defer j.mu.Unlock()
		j.ended = time.Now()
		switch {
		case j.timeout:
			j.state = TimedOut
		case j.stopped:
			j.state = Stopped
		default:
			j.state = Verdict(exit, data)
		}
	}()
}

func (j *Job) fail(why string) {
	j.problem = why
	j.state = Failed
	j.ended = time.Now()
}

// Jobs keeps what was started, newest last, and the queue of tests.
type Jobs struct {
	Env  Env
	List []*Job
	next int
}

// Add starts an entry, or queues it when it is a script of tests/.
func (js *Jobs) Add(e catalog.Entry, typed string) *Job {
	js.next++
	stamp := time.Now().Format("150405")
	name := strings.Map(func(r rune) rune {
		if r == ' ' || r == '/' || r == '(' || r == ')' {
			return '_'
		}
		return r
	}, e.Name)
	j := &Job{
		ID:      js.next,
		Entry:   e,
		Typed:   typed,
		env:     js.Env,
		stop:    make(chan struct{}),
		LogPath: filepath.Join(js.Env.OutRoot(), "logs", fmt.Sprintf("%s-%s.log", stamp, name)),
	}
	js.List = append(js.List, j)
	if e.Section != catalog.Checks {
		j.start()
	}
	js.Pump()
	return j
}

// Pump starts waiting tests while there is room. Call it now and then.
func (js *Jobs) Pump() {
	running, alone := 0, false
	for _, j := range js.List {
		if j.Entry.Section == catalog.Checks && j.State() == Running {
			running++
			alone = alone || j.Entry.Alone
		}
	}
	for _, j := range js.List {
		if j.State() != Waiting {
			continue
		}
		if alone || running >= MaxChecks || (j.Entry.Alone && running > 0) {
			return // in order: nothing overtakes a test that waits
		}
		j.start()
		running++
		alone = j.Entry.Alone
	}
}

// Busy counts jobs that are running or waiting; windowed says which kind.
func (js *Jobs) Busy(windowed bool) int {
	n := 0
	for _, j := range js.List {
		if !j.State().Over() && j.Entry.Windowed == windowed {
			n++
		}
	}
	return n
}

// StopCaptured ends everything except the windows, which are left open.
func (js *Jobs) StopCaptured() {
	for _, j := range js.List {
		if !j.Entry.Windowed {
			j.Stop()
		}
	}
}

// ClearOver forgets the jobs that have ended.
func (js *Jobs) ClearOver() {
	kept := js.List[:0]
	for _, j := range js.List {
		if !j.State().Over() {
			kept = append(kept, j)
		}
	}
	js.List = kept
}
