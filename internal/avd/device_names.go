package avd

// A nil field leaves its setting untouched. An empty string clears one name.
type DeviceNames struct {
	SoCManufacturer *string `json:"soc_manufacturer,omitempty"`
	SoCModel        *string `json:"soc_model,omitempty"`
	GLVendor        *string `json:"gl_vendor,omitempty"`
	GLRenderer      *string `json:"gl_renderer,omitempty"`
}

func (n DeviceNames) Changed() bool { return n != (DeviceNames{}) }

// The poller reads config.ini directly even when updates go through the CLI.
func (in *Instance) DeviceNames() DeviceNames {
	read := func(key string) *string {
		s := in.Config.Value("modavd." + key)
		if s == "" {
			return nil
		}
		return &s
	}
	return DeviceNames{read("soc_manufacturer"), read("soc_model"), read("gl_vendor"), read("gl_renderer")}
}
