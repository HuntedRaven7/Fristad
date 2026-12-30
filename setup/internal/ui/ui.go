// Package ui is the Bubble Tea front end: checks, choices, install, done. It
// holds no install logic; it shows the checks and drives steps.Engine.
package ui

import (
	"context"
	"fmt"
	"io"
	"strings"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"

	"github.com/HuntedRaven7/Fristad/setup/internal/checks"
	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/state"
	"github.com/HuntedRaven7/Fristad/setup/internal/steps"
)

type page int

const (
	pageChecks page = iota
	pageChoices
	pageInstall
	pageDone
)

const tailLines = 8

// Deps are the pieces main wires up.
type Deps struct {
	Ctx       context.Context
	Checks    func(context.Context) []checks.Result
	State     *state.State
	StepsEnv  steps.Env
	LogWriter io.Writer // the log file
	LogPath   string
	Version   string
}

// Result is what main needs after the program ends.
type Result struct {
	Reboot bool
	Err    error
}

type (
	checksMsg []checks.Result
	eventMsg  steps.Event
	lineMsg   string
	endedMsg  struct{ err error }
)

type model struct {
	d        Deps
	page     page
	results  []checks.Result
	form     *form
	reused   bool // choices came from an earlier run
	plan     []steps.Step
	status   map[string]string
	tail     []string
	msgs     chan tea.Msg
	err      error
	reboot   bool
	quitting bool
	cancel   context.CancelFunc
}

var (
	titleStyle = lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color("#8C42FB"))
	okStyle    = lipgloss.NewStyle().Foreground(lipgloss.Color("#2F9FFB"))
	warnStyle  = lipgloss.NewStyle().Foreground(lipgloss.Color("3"))
	failStyle  = lipgloss.NewStyle().Foreground(lipgloss.Color("1"))
	dimStyle   = lipgloss.NewStyle().Faint(true)
)

// Run shows the TUI until the user quits.
func Run(d Deps) (Result, error) {
	ctx, cancel := context.WithCancel(d.Ctx)
	defer cancel()
	d.Ctx = ctx
	m := &model{d: d, msgs: make(chan tea.Msg, 512), status: map[string]string{}, cancel: cancel}
	final, err := tea.NewProgram(m).Run()
	if err != nil {
		return Result{}, err
	}
	fm := final.(*model)
	return Result{Reboot: fm.reboot, Err: fm.err}, nil
}

func (m *model) Init() tea.Cmd {
	return func() tea.Msg { return checksMsg(m.d.Checks(m.d.Ctx)) }
}

func (m *model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case checksMsg:
		m.results = msg
		return m, nil
	case eventMsg:
		m.onEvent(steps.Event(msg))
		return m, m.listen()
	case lineMsg:
		m.tail = append(m.tail, string(msg))
		if len(m.tail) > tailLines {
			m.tail = m.tail[len(m.tail)-tailLines:]
		}
		return m, m.listen()
	case endedMsg:
		m.page = pageDone
		if msg.err != nil {
			m.err = msg.err
		}
		return m, nil
	case tea.KeyMsg:
		return m.key(msg)
	}
	return m, nil
}

func (m *model) key(k tea.KeyMsg) (tea.Model, tea.Cmd) {
	s := k.String()
	if s == "ctrl+c" {
		m.cancel()
		m.quitting = true
		return m, tea.Quit
	}
	switch m.page {
	case pageChecks:
		switch {
		case s == "q":
			return m, tea.Quit
		case s == "enter" && m.results != nil && !checks.Blocked(m.results):
			if m.d.State.Choices != nil {
				m.reused = true
				return m.startInstall(*m.d.State.Choices)
			}
			m.form = newForm(choices.Default())
			m.page = pageChoices
		}
	case pageChoices:
		switch s {
		case "up", "k":
			m.form.move(-1)
		case "down", "j":
			m.form.move(1)
		case "left", "h":
			m.form.cycle(-1)
		case "right", "l":
			m.form.cycle(1)
		case " ":
			m.form.toggle()
		case "q":
			return m, tea.Quit
		case "enter":
			return m.startInstall(m.form.choices())
		}
	case pageInstall:
		// Nothing to press; ctrl+c cancels.
	case pageDone:
		switch s {
		case "r":
			if m.err == nil {
				m.reboot = true
				return m, tea.Quit
			}
		case "q", "enter":
			return m, tea.Quit
		}
	}
	return m, nil
}

func (m *model) startInstall(c choices.Choices) (tea.Model, tea.Cmd) {
	if err := c.Validate(); err != nil {
		m.err = err
		m.page = pageDone
		return m, nil
	}
	m.d.State.Choices = &c
	if err := m.d.State.Save(); err != nil {
		m.err = fmt.Errorf("could not save choices: %w", err)
		m.page = pageDone
		return m, nil
	}
	m.plan = steps.Plan(m.d.StepsEnv, c)
	m.page = pageInstall
	for _, s := range m.plan {
		m.status[s.ID] = "pending"
	}
	go m.runEngine()
	return m, m.listen()
}

func (m *model) runEngine() {
	sink := &lineSink{out: m.msgs}
	log := io.MultiWriter(m.d.LogWriter, sink)
	events := make(chan steps.Event)
	go func() {
		for ev := range events {
			m.msgs <- eventMsg(ev)
		}
	}()
	e := &steps.Engine{State: m.d.State, LogPath: m.d.LogPath}
	err := e.Run(m.d.Ctx, m.plan, log, events)
	close(events)
	m.msgs <- endedMsg{err: err}
}

func (m *model) listen() tea.Cmd {
	return func() tea.Msg { return <-m.msgs }
}

func (m *model) onEvent(ev steps.Event) {
	switch ev.Kind {
	case steps.Started:
		m.status[ev.Step.ID] = "running"
	case steps.Skipped:
		m.status[ev.Step.ID] = "skipped"
	case steps.Finished:
		m.status[ev.Step.ID] = "done"
	case steps.Failed:
		m.status[ev.Step.ID] = "failed"
	}
}

// lineSink turns log writes into lineMsgs without ever blocking the install.
type lineSink struct {
	out  chan tea.Msg
	rest string
}

func (l *lineSink) Write(p []byte) (int, error) {
	l.rest += string(p)
	for {
		line, after, ok := strings.Cut(l.rest, "\n")
		if !ok {
			break
		}
		l.rest = after
		select {
		case l.out <- lineMsg(line):
		default:
		}
	}
	return len(p), nil
}

func (m *model) View() string {
	var b strings.Builder
	b.WriteString(titleStyle.Render("Fristad setup") + dimStyle.Render("  "+m.d.Version) + "\n\n")
	switch m.page {
	case pageChecks:
		m.viewChecks(&b)
	case pageChoices:
		m.viewChoices(&b)
	case pageInstall:
		m.viewInstall(&b)
	case pageDone:
		m.viewDone(&b)
	}
	return b.String()
}

func (m *model) viewChecks(b *strings.Builder) {
	if m.results == nil {
		b.WriteString("Checking this machine...\n")
		return
	}
	for _, r := range m.results {
		mark, style := "ok  ", okStyle
		switch r.Status {
		case checks.Warn:
			mark, style = "warn", warnStyle
		case checks.Fail:
			mark, style = "FAIL", failStyle
		}
		fmt.Fprintf(b, "%s  %s", style.Render(mark), r.Title)
		if r.Status != checks.Pass {
			fmt.Fprintf(b, "\n      %s\n      %s", r.Detail, dimStyle.Render(r.Doc))
		}
		b.WriteString("\n")
	}
	switch {
	case checks.Blocked(m.results):
		b.WriteString("\n" + failStyle.Render("Setup cannot continue.") + " Fix the failed checks (see the links), then run the setup command again. Nothing was changed.\n\n[q] quit\n")
	case m.d.State.Choices != nil:
		b.WriteString("\nResuming an earlier run with its saved choices.\n\n[enter] continue  [q] quit\n")
	default:
		b.WriteString("\n[enter] continue  [q] quit\n")
	}
}

func (m *model) viewChoices(b *strings.Builder) {
	b.WriteString("Choose your defaults. They are applied at first login by the Fristad wizard.\n\n")
	for i, r := range m.form.rows {
		cur := "  "
		if i == m.form.cursor {
			cur = titleStyle.Render("> ")
		}
		switch r.kind {
		case rowSingle:
			fmt.Fprintf(b, "%s%-8s < %s >\n", cur, r.label, r.options[r.index].Label)
		case rowToggle:
			box := "[ ]"
			if r.on {
				box = "[x]"
			}
			fmt.Fprintf(b, "%s%s %s\n", cur, box, r.label)
		}
	}
	b.WriteString(dimStyle.Render("\n↑/↓ move  ←/→ change  space toggle  enter install  q quit") + "\n")
}

func (m *model) viewInstall(b *strings.Builder) {
	for _, s := range m.plan {
		mark := map[string]string{"pending": " ", "running": "…", "done": okStyle.Render("✓"), "skipped": dimStyle.Render("–"), "failed": failStyle.Render("✗")}[m.status[s.ID]]
		fmt.Fprintf(b, " %s %s\n", mark, s.Title)
	}
	b.WriteString("\n" + dimStyle.Render("log: "+m.d.LogPath) + "\n")
	for _, l := range m.tail {
		b.WriteString(dimStyle.Render("  "+truncate(l, 100)) + "\n")
	}
}

func (m *model) viewDone(b *strings.Builder) {
	if m.err != nil {
		b.WriteString(failStyle.Render("Setup stopped.") + "\n\n" + m.err.Error() + "\n\nRun the setup command again to resume.\n\n[q] quit\n")
		return
	}
	b.WriteString(okStyle.Render("Fristad is installed.") + "\n\n")
	b.WriteString("After a reboot, greetd shows the login screen. Log in to the Hyprland desktop; the first-login wizard\n")
	b.WriteString("applies your choices (theme, apps, editor, channel). Run it again any time with `ujust first-boot`.\n")
	b.WriteString("Run `ujust update` for a snapshot and the latest packages.\n\n[r] reboot now  [q] quit\n")
}

func truncate(s string, n int) string {
	if r := []rune(s); len(r) > n {
		return string(r[:n]) + "…"
	}
	return s
}
