package avd

const (
	graphicsBackendKey = "modavd.experimental.graphicsBackend"
	GraphicsOpenGL     = "opengl"
	GraphicsVulkan     = "vulkan"
)

// This selects the system GLES path, not the application's API or hw.gpu.mode.
// No setting on a pre-existing instance must preserve its original image.
func (in *Instance) GraphicsBackend() *string {
	if in == nil || in.UnityRefreshMode() == nil {
		return nil
	}
	mode := in.Config.Value(graphicsBackendKey)
	if mode != GraphicsVulkan {
		mode = GraphicsOpenGL
	}
	return &mode
}

func ValidGraphicsBackend(mode string) bool {
	return mode == GraphicsOpenGL || mode == GraphicsVulkan
}

func (in *Instance) UsesANGLE() bool {
	setting := in.GraphicsBackend()
	return setting != nil && *setting == GraphicsVulkan
}
