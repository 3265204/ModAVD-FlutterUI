#ifndef MODAVD_BRIDGE_H_
#define MODAVD_BRIDGE_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Reads a single-use managed session packet from stdin if stdin is a pipe.
void modavd_receive_bootstrap();

// Registers modavd/owner and modavd/frame method channels on the Flutter view.
void modavd_install_channels(GtkWindow* window, FlBinaryMessenger* messenger);

#endif  // MODAVD_BRIDGE_H_
