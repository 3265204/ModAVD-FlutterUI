// SPDX-License-Identifier: AGPL-3.0-or-later
#pragma once
#include <QPointF>
#include <QSize>
#include <linux/input-event-codes.h>

// Qt's Wayland and XCB backends expose XKB scan codes. The shared mapping
// engine uses the extended PC scan code for the right modifiers and arrows.
inline int profileScan(int evdev) {
    switch (evdev) {
    case KEY_RIGHTCTRL: return 0x11d;
    case KEY_RIGHTALT: return 0x138;
    case KEY_UP: return 0x148;
    case KEY_LEFT: return 0x14b;
    case KEY_RIGHT: return 0x14d;
    case KEY_DOWN: return 0x150;
    default: return evdev;
    }
}

// The stream delivers a rotated image but the touch device uses panel axes.
inline QPoint panelPoint(QPointF point, QSize frame, int rotation) {
    int x = qBound(0, qRound(point.x() * (frame.width()-1)), frame.width()-1);
    int y = qBound(0, qRound(point.y() * (frame.height()-1)), frame.height()-1);
    switch (rotation) {
    case 1: return {frame.height()-1-y, x};
    case 2: return {frame.width()-1-x, frame.height()-1-y};
    case 3: return {y, frame.width()-1-x};
    default: return {x,y};
    }
}
