// SPDX-License-Identifier: AGPL-3.0-or-later
#pragma once
#include "modavd-keymap.h"
#include <QJsonArray>
#include <QWidget>
class QComboBox;
class QPushButton;
class QLabel;
class QPainter;

// Optional, explicitly managed editing. The CLI owns validation, locking and writes.
class KeymapBar final : public QWidget {
public:
    KeymapBar(QWidget* player, ModavdKeymap& map, QString cli, QString root, int instance,
              std::function<void()> release, std::function<void(int)> systemKey);
    void focusChanged(const QString& package);
    void viewport(QSize size, int rotation);
    void paint(QPainter& painter, QRect area) const;
    void mouse(QPoint pos, Qt::MouseButton button, QRect area);
    bool keyboard(int key, const QString& code, bool pressed);
private:
    void begin();
    void finish();
    void save();
    void refresh();
    void assign(QJsonObject trigger, QJsonObject action);
    QString label(const char* cn, const char* en) const;
    ModavdKeymap& map;
    const QString cli, root;
    const int instance;
    std::function<void()> release;
    QString package, editingPackage;
    QSize frame;
    int rotation = 0;
    QLabel* status;
    QPushButton *edit, *hints, *back, *home, *cancel, *apply;
    QComboBox* kind;
    QJsonObject draft, profile;
    QJsonArray bindings;
    int index = -1;
    std::optional<QPointF> pending;
};
