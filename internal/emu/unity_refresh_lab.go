package emu

import (
	"context"
	"strconv"
	"strings"
	"time"

	"modavd/internal/avd"
	"modavd/internal/errs"
)

// Only apply the instance setting after positively identifying the lab component.
// The component itself reads the physical mode selected by the manager.
const unityLabCheck = `test "$(getprop ro.build.type)" = userdebug && test "$(getprop ro.build.version.sdk)" = 37 && ` +
	`test "$(getprop ro.dalvik.vm.native.bridge)" = libberberis_arm64.so && ` +
	`test "$(pm path org.modavd.unityrefresh)" = package:/system/app/ModAVDUnityRefresh/ModAVDUnityRefresh.apk && ` +
	`pidof org.modavd.unityrefresh >/dev/null && `

func (m *Manager) enableUnityRefreshLab(ctx context.Context, in *avd.Instance) error {
	return applyUnityRefreshLab(in, m.guestIO(ctx, in.Index))
}

func applyUnityRefreshLab(in *avd.Instance, guest guestIO) error {
	mode := in.UnityRefreshMode()
	if mode != nil && *mode >= 0 && *mode <= 2 {
		value := strconv.Itoa(*mode)
		cmd := unityLabCheck + "settings --user 0 put secure modavd_unity_refresh " + value +
			" && settings --user 0 get secure modavd_unity_refresh"
		r := guest.shell(cmd, 8*time.Second)
		if r.Code == 0 && strings.TrimSpace(r.Out) == value {
			return nil
		}
	}
	return errs.Newf(errs.NotReady, "实例 %d 的 AOSP 实验镜像未能确认 Unity 刷新组件", in.Index)
}
