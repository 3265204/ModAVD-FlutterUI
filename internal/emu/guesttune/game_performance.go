package guesttune

import (
	"context"
	_ "embed"
	"maps"
	"regexp"
	"slices"
	"strings"
	"time"

	"modavd/internal/avd"
	"modavd/internal/instsettings"
)

const GamePerformanceKey = "gamePerformance"

const (
	gameJournal     = "secure modavd_game_performance"
	readGameJournal = "settings --user 0 get " + gameJournal
)

// SyncGamePerformance runs once per managed boot. No polling, game process
// access or package-specific rules. A missing preference does no guest I/O.
func (s Service) SyncGamePerformance(ctx context.Context, inst *avd.Instance, refreshed bool) (changed, restored int, ok bool) {
	if !inst.NextPlay() {
		return 0, 0, true
	}
	meta, err := s.Root.ReadInstanceMeta(inst.Index)
	if err != nil {
		return 0, 0, false
	}
	v := meta.Get(GamePerformanceKey)
	if v == nil {
		return 0, 0, true
	}
	enable, valid := v.BoolVal()
	if !valid {
		return 0, 0, false
	}
	if enable {
		// config.ini may already describe the next cold boot.
		hz, known := runningHz(inst)
		if !known || (hz > 60 && !refreshed) {
			return 0, 0, false
		}
		enable = hz > 60
	}
	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	return syncGameModes(func(command string) (string, bool) {
		r := s.Shell(ctx, inst.Index, command, 8*time.Second)
		return strings.TrimSpace(r.Out), r.Code == 0
	}, enable)
}

type gameShell func(string) (string, bool)

var gameToken = regexp.MustCompile(`^[0-9]{5}:[0-9]{14}$`)

// Only names validated by ValidPackage and numeric installation identities
// can reach the shell. The backup lives with the user data it describes.
type gameBackup map[string]string

func parseGameBackup(raw string) (gameBackup, bool) {
	b := gameBackup{}
	if raw == "null" {
		return b, true
	}
	if len(raw) > 8192 {
		return nil, false
	}
	for item := range strings.SplitSeq(raw, ",") {
		name, id, ok := strings.Cut(item, ":")
		if !ok || !instsettings.ValidPackage(name) || !gameToken.MatchString(strings.TrimPrefix(id, "+")) || b[name] != "" {
			return nil, false
		}
		b[name] = id
	}
	return b, true
}

func (b gameBackup) save(run gameShell) bool {
	var entries []string
	for _, name := range slices.Sorted(maps.Keys(b)) {
		entries = append(entries, name+":"+b[name])
	}
	want := strings.Join(entries, ",")
	if _, valid := parseGameBackup(want); len(b) != 0 && !valid {
		return false
	}
	write := "settings --user 0 put " + gameJournal + " " + want
	if len(b) == 0 {
		write, want = "settings --user 0 delete "+gameJournal, "null"
	}
	if _, ok := run(write); !ok {
		return false
	}
	got, ok := run(readGameJournal)
	return ok && got == want
}

// The stock Next image lists games that implement their own performance
// policy with an empty intervention map. Skip OEM FPS/downscale overrides,
// unsupported categories, system packages, profiles and unknown formats.
func performanceCandidates(dump string) (map[string]bool, bool) {
	if !strings.HasPrefix(dump, "*Dump GameManagerService*") {
		return nil, false
	}
	out := map[string]bool{}
	for line := range strings.SplitSeq(dump, "\n") {
		line, ok := strings.CutPrefix(strings.TrimSpace(line), "[Name:")
		if name, empty := strings.CutSuffix(line, " Modes: {}]"); ok && empty && instsettings.ValidPackage(name) {
			out[name] = true
		}
	}
	return out, true
}

func modeFor(name, out string) (string, bool) {
	body, prefix := strings.CutPrefix(out, name+" current mode: ")
	current, list, sep := strings.Cut(body, ", available game modes: [")
	list, end := strings.CutSuffix(list, "]")
	if !prefix || !sep || !end {
		return "", false
	}
	modes := map[string]bool{}
	for mode := range strings.SplitSeq(list, ",") {
		mode = strings.TrimSpace(mode)
		switch mode {
		case "standard", "performance", "battery", "custom":
			modes[mode] = true
		default:
			return "", false
		}
	}
	return current, modes[current] && modes["standard"] && modes["performance"]
}

//go:embed game_batch.sh
var gameBatchScript string

type gameSnapshot struct {
	id, mode  string
	supported bool
}

// A shell round trip for each operation on each installed game can add many
// seconds to startup. Use one request per phase. Names come only from verified
// GameManager records and IDs are numeric, including for the write phase.
func gameBatch(run gameShell, action string, items gameBackup) (map[string]gameSnapshot, bool) {
	if action != "read" && action != "performance" && action != "standard" {
		return nil, false
	}
	result := make(map[string]gameSnapshot)
	if len(items) == 0 {
		return result, true
	}
	names := slices.Sorted(maps.Keys(items))
	args := []string{"set", "--", action}
	for _, name := range names {
		if !instsettings.ValidPackage(name) {
			return nil, false
		}
		arg := name
		if action != "read" {
			if !gameToken.MatchString(items[name]) {
				return nil, false
			}
			arg += ":" + items[name]
		}
		args = append(args, arg)
	}
	out, ok := run(strings.Join(args, " ") + "\n" + gameBatchScript)
	lines := strings.Split(out, "\n")
	if !ok || len(lines) != len(names) {
		return nil, false
	}
	for i, line := range lines {
		name, rest, _ := strings.Cut(line, "|")
		id, modes, sep := strings.Cut(rest, "|")
		if !sep || name != names[i] {
			return nil, false
		}
		if id == "-" && modes == "-" {
			result[name] = gameSnapshot{}
			continue
		}
		if !gameToken.MatchString(id) {
			return nil, false
		}
		mode, supported := modeFor(name, modes)
		result[name] = gameSnapshot{id, mode, supported}
	}
	return result, true
}

func syncGameModes(run gameShell, enable bool) (changed, restored int, ok bool) {
	raw, read := run(readGameJournal)
	owned, valid := parseGameBackup(raw)
	if !read || !valid {
		return 0, 0, false
	}
	names := maps.Clone(owned)
	want := "standard"
	if enable {
		dump, read := run("dumpsys game")
		candidates, valid := performanceCandidates(dump)
		if !read || !valid {
			return 0, 0, false
		}
		for name := range candidates {
			names[name] = ""
		}
		want = "performance"
	}
	current, read := gameBatch(run, "read", names)
	if !read {
		return 0, 0, false
	}
	todo := gameBackup{}
	before := maps.Clone(owned)
	ok = true
	for name, state := range current {
		record := owned[name]
		if record != "" && strings.TrimPrefix(record, "+") != state.id {
			delete(owned, name)
			continue // uninstall or different installation, even with a reused UID
		}
		if state.id == "" || !state.supported {
			if record != "" {
				ok = false // keep the backup until the mode can be verified
			}
			continue
		}
		if !enable {
			if state.mode == "performance" {
				todo[name] = state.id
			} else {
				delete(owned, name) // respect a manual change
			}
			continue
		}
		if record == state.id || names[name] != "" {
			continue // never keep reasserting performance over a user's choice
		}
		// A '+' entry was saved before the write and may have been interrupted.
		if state.mode == "standard" {
			todo[name], owned[name] = state.id, "+"+state.id
		} else if record != "" {
			owned[name] = state.id
		}
	}
	if !maps.Equal(before, owned) && !owned.save(run) {
		return 0, 0, false
	}
	if len(todo) == 0 {
		return 0, 0, ok
	}
	verified, read := gameBatch(run, want, todo)
	if !read {
		return 0, 0, false // durable pending entries let the next boot recover
	}
	for name, state := range verified {
		if state.id != todo[name] || !state.supported || state.mode != want {
			ok = false
			continue
		}
		if enable {
			owned[name] = state.id
			changed++
		} else {
			delete(owned, name)
			restored++
		}
	}
	if !owned.save(run) {
		ok = false
	}
	return
}
