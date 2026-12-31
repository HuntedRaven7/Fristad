// Package ui is the Bubble Tea installer front end: checks, choices,
// erase confirmation, install, done. It holds no install logic; it
// shows the checks and drives steps.Engine.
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
	"github.com/HuntedRaven7/Fristad/setup/internal/disks"
	"github.com/HuntedRaven7/Fristad/setup/internal/images"
	"github.com/HuntedRaven7/Fristad/setup/internal/state"
	"github.com/HuntedRaven7/Fristad/setup/internal/steps"
)

type page int

const (
	pageChecks page = iota
	pageChoices
	pageConfirm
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
	Embedded  []images.Embedded
	Disks     []disks.Disk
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
	pending  choices.Choices
	secrets  steps.Secrets
	confirm  string // typed ERASE confirmation
	recovery string
	reused   bool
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
			m.form = newForm(choices.Default(), m.d.Embedded, m.d.Disks)
			m.page = pageChoices
		}
	case pageChoices:
		switch s {
		case "up":
			m.form.move(-1)
		case "down", "tab":
			m.form.move(1)
		case "left":
			m.form.cycle(-1)
		case "right":
			m.form.cycle(1)
		case " ":
			if !m.form.typeRune(s) {
				m.form.toggle()
			}
		case "enter":
			return m.toConfirm()
		case "esc":
			return m, tea.Quit
		default:
			m.form.typeRune(s)
		}
	case pageConfirm:
		switch s {
		case "esc":
			m.page = pageChoices
			m.confirm = ""
		case "backspace":
			if len(m.confirm) > 0 {
				m.confirm = m.confirm[:len(m.confirm)-1]
			}
		case "enter":
			if m.confirm == "ERASE" {
				return m.startInstall(m.pending)
			}
		default:
			if len(s) == 1 {
				m.confirm += s
			}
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

func (m *model) toConfirm() (tea.Model, tea.Cmd) {
	c := m.form.choices()
	if err := c.Validate(); err != nil {
		m.err = err
		m.page = pageDone
		return m, nil
	}
	secrets, err := m.form.secrets(c)
	if err != nil {
		m.err = err
		m.page = pageDone
		return m, nil
	}
	m.pending, m.secrets, m.confirm = c, secrets, ""
	m.page = pageConfirm
	return m, nil
}

func (m *model) startInstall(c choices.Choices) (tea.Model, tea.Cmd) {
	// Choices are recorded without secrets; passwords never persist.
	m.d.State.Choices = &c
	if err := m.d.State.Save(); err != nil {
		m.err = fmt.Errorf("could not save choices: %w", err)
		m.page = pageDone
		return m, nil
	}
	m.d.StepsEnv.Secrets = m.secrets
	m.d.StepsEnv.RecoveryKey = &m.recovery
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
	b.WriteString(titleStyle.Render("Fristad installer") + dimStyle.Render("  "+m.d.Version) + "\n\n")
	switch m.page {
	case pageChecks:
		m.viewChecks(&b)
	case pageChoices:
		m.viewChoices(&b)
	case pageConfirm:
		m.viewConfirm(&b)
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
		b.WriteString("\n" + failStyle.Render("Installer cannot continue.") + " Fix the failed checks, then reboot the ISO. Nothing was changed.\n\n[q] quit\n")
	default:
		b.WriteString("\n[enter] continue  [q] quit\n")
	}
}

func (m *model) viewChoices(b *strings.Builder) {
	b.WriteString("Install Fristad from this ISO. Everything is offline; the whole chosen disk is erased.\n\n")
	for i, r := range m.form.rows {
		cur := "  "
		if i == m.form.cursor {
			cur = titleStyle.Render("> ")
		}
		switch r.kind {
		case rowSingle:
			label := "(none)"
			if len(r.options) > 0 {
				label = r.options[r.index].Label
			}
			fmt.Fprintf(b, "%s%-24s < %s >\n", cur, r.label, label)
		case rowToggle:
			box := "[ ]"
			if r.on {
				box = "[x]"
			}
			fmt.Fprintf(b, "%s%s %s\n", cur, box, r.label)
		case rowText:
			fmt.Fprintf(b, "%s%-24s %s\n", cur, r.label, r.value)
		case rowPassword:
			fmt.Fprintf(b, "%s%-24s %s\n", cur, r.label, strings.Repeat("*", len(r.value)))
		}
	}
	b.WriteString(dimStyle.Render("\nup/down move  left/right change  space toggle  type to edit text/passwords  enter review  esc quit") + "\n")
}

func (m *model) viewConfirm(b *strings.Builder) {
	c := m.pending
	b.WriteString(failStyle.Render("Erase "+c.Disk+" and install Fristad?") + "\n\n")
	fmt.Fprintf(b, "Image:    %s (embedded, offline)\n", steps.ImageRef(c))
	fmt.Fprintf(b, "Disk:     %s (whole disk, all data lost)\n", c.Disk)
	fmt.Fprintf(b, "LUKS:     %v  TPM2: %v  recovery key: %v\n", c.LUKS, c.TPM2, c.RecoveryKey)
	fmt.Fprintf(b, "User:     %s@%s  %s  %s  keyboard %s\n\n", c.Username, c.Hostname, c.Locale, c.Timezone, c.Keymap)
	fmt.Fprintf(b, "Type ERASE to install: %s\n\n[enter] install  [esc] back\n", m.confirm)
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
		b.WriteString(failStyle.Render("Install stopped.") + "\n\n" + m.err.Error() + "\n\nNothing was rolled back. Reboot the ISO to try again; the disk may be partially written.\n\n[q] quit\n")
		return
	}
	b.WriteString(okStyle.Render("Fristad is installed.") + "\n\n")
	if m.recovery != "" {
		b.WriteString(warnStyle.Render("LUKS recovery key — write it down now, it is not stored anywhere:") + "\n\n  " + m.recovery + "\n\n")
	}
	b.WriteString("Remove the ISO/USB and reboot. greetd shows the login screen; log in as " + m.pending.Username + ".\n")
	b.WriteString("The first-login wizard applies your theme/editor/app choices. Updates follow " + steps.ImageRef(m.pending) + ".\n\n[r] reboot now  [q] quit\n")
}

func truncate(s string, n int) string {
	if r := []rune(s); len(r) > n {
		return string(r[:n]) + "…"
	}
	return s
}
