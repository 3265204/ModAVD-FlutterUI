package emu

import (
	"strconv"

	"modavd/internal/avd"
	"modavd/internal/engine"
	"modavd/internal/errs"
	"modavd/internal/jsonord"
)

const ccdKey = "labSingleCCD"

// IDs are the kernel's cache IDs. Never accept a client-supplied CPU mask.
type CCDGroup struct {
	ID      int    `json:"id"`
	CPUs    string `json:"cpus"`
	Cores   int    `json:"cores"`
	Logical int    `json:"logical"`
}

// The readback describes thread masks, not their last scheduled processors.
type CCDReadback struct {
	Mode            string `json:"mode"`
	Active          *int   `json:"active,omitempty"`
	Workers         int    `json:"workers,omitempty"`
	ExceedsCapacity bool   `json:"exceeds_capacity,omitempty"`
}

func savedCCD(meta *jsonord.Obj) string {
	if meta != nil {
		if mode, ok := meta.Get(ccdKey).Str(); ok && mode != "" {
			return mode
		}
	}
	return "off"
}

func ccdModeValid(mode string, groups []CCDGroup) bool {
	if mode == "off" {
		return true
	}
	if len(groups) < 2 {
		return false
	}
	if mode == "auto" {
		return true
	}
	for _, g := range groups {
		if mode == strconv.Itoa(g.ID) {
			return true
		}
	}
	return false
}

// A large instance keeps its preference for a later, smaller boot.
func exceedsCCDCapacity(mode string, workers int, groups []CCDGroup) bool {
	limit := 0
	for _, g := range groups {
		if mode == "auto" || mode == strconv.Itoa(g.ID) {
			limit = max(limit, g.Logical)
		}
	}
	return limit > 0 && workers > limit
}

func ccdConfig(cfg *InstanceConfig, in *avd.Instance, meta *jsonord.Obj) {
	if in == nil || in.Engine != engine.Next || in.UnityRefreshMode() == nil {
		return
	}
	groups := ccdOptions()
	mode := savedCCD(meta)
	if len(groups) < 2 && mode == "off" {
		return
	}
	if len(groups) > 0 {
		cfg.CCDGroups = &groups
	}
	cfg.CCDAffinity = mode
}

func (m *Manager) saveCCD(i int, mode string) error {
	return m.Root.EditInstanceMeta(i, func(meta *jsonord.Obj) error {
		spec, err := strictEngineMeta(i, meta)
		if err != nil {
			return err
		}
		if spec.Kind != engine.Next {
			return errs.New(errs.NotReady, "实例引擎已变更，请重试")
		}
		if mode == "off" {
			meta.Delete(ccdKey)
		} else {
			meta.Set(ccdKey, jsonord.NewString(mode))
		}
		return nil
	})
}
