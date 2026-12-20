// SPDX-License-Identifier: AGPL-3.0-or-later
#pragma once
#include "focus.h"
#include "modavd-keymap.h"
#include <QWidget>

class LeanTitleBar;
class EmulatorQtWindow;

// Linux host for the shared ModAVD title bar, task model and profile editor.
class MappedDisplay final : public QWidget {
    Q_OBJECT
public:
    MappedDisplay(EmulatorQtWindow* parent, QString root, QString instance, int server, int console);
    ~MappedDisplay() override;
    QWidget* containerWindow() const { return window(); }
    LeanTitleBar* titleBar() const { return bar; }
    bool safeShutdownInProgress() const { return closing; }
    QString activePackage() const { return package; }
    QSize keymapGuestSize() const { return frame; }
    int keymapGuestRotation() const { return (360 - rotation * 90) % 360; }
    QRect keymapContentRect() const;
    bool keymapHintsVisible() const { return hints && map.hintsVisible(); }
    const QJsonObject& keymapDocument() const { return map.document(); }
    bool reloadKeymap() { return map.reload(); }
    void setKeymapEditing(bool editing);
    void setKeymapPaused(bool paused) { map.setPaused(paused); }
    void returnToGameControls() { window()->activateWindow(); setFocus(); }
    QString keymapStatus() const;
signals:
    void keymapStatusChanged();
private:
    ModavdKeymap::Output outputs();
    bool eventFilter(QObject* obj, QEvent* event) override;
    void mousePressEvent(QMouseEvent*) override;
    void mouseReleaseEvent(QMouseEvent*) override;
    void mouseMoveEvent(QMouseEvent*) override;
    void wheelEvent(QWheelEvent*) override;
    void release();
    void systemKey(int key);
    void updateFrame();
    void pointerButton(QMouseEvent*, bool);
    void adb(QStringList command);
    void resizeToFrame();
    EmulatorQtWindow* display;
    LeanTitleBar* bar;
    QString package, adbPath, title;
    QStringList target;
    QSize frame;
    QPoint last;
    int rotation = 0;
    bool hints = true, closing = false, dragging = false;
    ModavdKeymap map;
    FocusMonitor monitor;
};
