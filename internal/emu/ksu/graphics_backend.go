package ksu

import (
	"modavd/internal/avd"
	"modavd/internal/kernelsu"
)

// Keep the optional GLES selector independent of the profile and display
// name modules. No persistent property changes: a stock boot remains stock.
const openGLSuffix = "_gles"
const openGLVersion = "1"
const openGLScript = `#!/system/bin/sh
case " $(cat /proc/cmdline) " in
  *" ` + avd.OpenGLBootArg + ` "*) /data/adb/ksu/bin/resetprop -n ro.hardware.egl emulation ;;
esac
`

func openGLZip() ([]byte, error) {
	const props = "id=" + NextModuleID + openGLSuffix + "\nname=ModAVD GLES driver\nversion=" + openGLVersion + "\nversionCode=" + openGLVersion + "\nauthor=ModAVD\ndescription=Optional Android emulator OpenGL ES translator\n"
	return zipNextFiles([]ModuleFile{{"module.prop", []byte(props)}, {"post-fs-data.sh", []byte(openGLScript)}})
}

func EnsureOpenGL(g GuestIO, p kernelsu.Profile, dir string, trace Trace) (bool, error) {
	return ensureStockModule(g, p, dir, trace, stockModuleSpec{
		suffix: openGLSuffix, version: openGLVersion, archive: openGLZip,
	})
}
