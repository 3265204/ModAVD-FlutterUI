// SPDX-License-Identifier: AGPL-3.0-or-later
#include "editor.h"
#include <linux/input-event-codes.h>
#include <QComboBox>
#include <QHBoxLayout>
#include <QJsonDocument>
#include <QLabel>
#include <QLocale>
#include <QMessageBox>
#include <QPainter>
#include <QProcess>
#include <QPushButton>
#include <QUuid>

namespace {
QString newId() { return QUuid::createUuid().toString(QUuid::WithoutBraces); }
QPointF position(QRect r, QPointF p) {
    return r.topLeft() + QPointF(p.x()*r.width(), p.y()*r.height());
}
QRectF marker(QRect r, QJsonObject binding, QString* text) {
    const auto action = binding["action"].toObject(), trigger = binding["trigger"].toObject();
    const auto type = action["type"].toString();
    const bool stick = type == "joystick";
    if (!stick && type != "hold" && type != "tap") return {};
    if (stick) {
        for (auto direction : {"up", "left", "down", "right"})
            *text += trigger[direction].toString().remove("Key").remove("Digit");
    } else {
        if (trigger["type"] != "button" || !trigger["modifiers"].toArray().isEmpty()) return {};
        *text = trigger["code"].toString().remove("Key").remove("Digit");
    }
    auto xy = action[stick ? "center" : "point"].toArray();
    auto center = position(r, {xy.at(0).toDouble(), xy.at(1).toDouble()});
    double radius = stick ? action["radius"].toDouble()*qMin(r.width(), r.height()) : 18;
    QRectF box(0, 0, qMax(radius*2, 14.0 + text->size()*9), radius*2);
    box.moveCenter(center);
    return box;
}
}

QString KeymapBar::label(const char* cn, const char* en) const {
    return QString::fromUtf8(QLocale::system().language() == QLocale::Chinese ? cn : en);
}

KeymapBar::KeymapBar(QWidget* parent, ModavdKeymap& m, QString program, QString dir, int number,
                     std::function<void()> releaseAll, std::function<void(int)> systemKey)
    : QWidget(parent), map(m), cli(program), root(dir), instance(number), release(releaseAll) {
    setAttribute(Qt::WA_StyledBackground);
    setObjectName("KeymapBar");
    setStyleSheet("#KeymapBar{background:#171d29;} QLabel{color:#d5dfed;}"
        "QPushButton,QComboBox{color:#eff5ff;background:#2c374b;border:0;border-radius:5px;padding:6px 11px;}"
        "QPushButton:hover,QPushButton:checked{background:#405674;}"
        "QPushButton:disabled{color:#96a3b8;} QPushButton#primary{background:#2267cb;}");
    auto layout = new QHBoxLayout(this);
    layout->setContentsMargins(10, 6, 10, 6);
    auto button = [&](QString name) {
        auto b = new QPushButton(name, this);
        b->setFocusPolicy(Qt::NoFocus);
        layout->addWidget(b);
        return b;
    };
    back = button(label("返回", "Back"));
    home = button(label("主页", "Home"));
    status = new QLabel(this);
    status->setTextFormat(Qt::PlainText);
    status->setSizePolicy(QSizePolicy::Ignored, QSizePolicy::Preferred);
    layout->addWidget(status, 1);
    hints = button(label("键位提示  F9", "Hints  F9"));
    hints->setCheckable(true);
    hints->setChecked(true);
    edit = button(label("按键映射  F10", "Map keys  F10"));
    edit->setObjectName("primary");
    kind = new QComboBox(this);
    kind->addItems({label("按住", "Hold"), label("点击", "Tap"), label("WASD 摇杆", "WASD stick")});
    kind->setFocusPolicy(Qt::NoFocus);
    layout->addWidget(kind);
    cancel = button(label("取消", "Cancel"));
    apply = button(label("保存", "Save"));
    apply->setObjectName("primary");
    connect(back, &QPushButton::clicked, this, [systemKey] { systemKey(KEY_BACK); });
    connect(home, &QPushButton::clicked, this, [systemKey] { systemKey(KEY_HOMEPAGE); });
    connect(hints, &QPushButton::toggled, parent, [parent] { parent->update(); });
    connect(edit, &QPushButton::clicked, this, &KeymapBar::begin);
    connect(cancel, &QPushButton::clicked, this, &KeymapBar::finish);
    connect(apply, &QPushButton::clicked, this, &KeymapBar::save);
    connect(kind, &QComboBox::currentIndexChanged, this, [this] { pending.reset(); refresh(); });
    refresh();
}

void KeymapBar::refresh() {
    const bool editing = map.editing();
    for (auto b : {back, home, hints, edit}) b->setVisible(!editing);
    for (auto b : {apply, cancel}) b->setVisible(editing);
    kind->setVisible(editing);
    edit->setEnabled(!package.isEmpty());
    apply->setEnabled(!pending && package == editingPackage);
    status->setText(!editing ? package : pending ? label("请按要绑定的键", "Press a key")
        : label("左键放置 · 右键删除 · Esc 取消", "Click to place · Right-click to remove · Esc to cancel"));
    parentWidget()->update();
}
void KeymapBar::focusChanged(const QString& next) {
    package = next;
    if (map.editing() && !package.isEmpty() && package != editingPackage) finish();
    else refresh();
}
void KeymapBar::viewport(QSize size, int angle) {
    if (map.editing() && (frame != size || rotation != angle)) finish();
    frame = size;
    rotation = angle;
}

void KeymapBar::begin() {
    if (package.isEmpty() || frame.isEmpty() || map.editing()) return;
    release();
    QProcess proc;
    proc.start(cli, {"--root", root, "keymap", "get", QString::number(instance)});
    if (!proc.waitForFinished(3000) || proc.exitStatus() != QProcess::NormalExit || proc.exitCode() ||
        (draft = QJsonDocument::fromJson(proc.readAllStandardOutput()).object()).isEmpty()) {
        QMessageBox::warning(this, edit->text(), label("无法读取方案", "Unable to load mappings"));
        return;
    }
    auto profiles = draft["profiles"].toArray();
    index = -1;
    int matches = 0;
    for (int i=0; i<profiles.size(); ++i) {
        auto p = profiles.at(i).toObject();
        if (p["application"].toObject()["packageName"] != package) continue;
        ++matches;
        if (index < 0 || p["id"] == draft["activeProfileId"]) index = i;
    }
    if (index < 0) {
        profile = {{"id", newId()}, {"name", package.right(128)},
            {"application", QJsonObject{{"packageName", package}}},
            {"viewport", QJsonObject{{"displayId",0},{"width",frame.width()},
                          {"height",frame.height()},{"rotation",rotation}}}};
    } else {
        profile = profiles.at(index).toObject();
        if ((matches > 1 && profile["id"] != draft["activeProfileId"]) ||
            !modavdKeymapViewportMatches(profile["viewport"].toObject(), frame, rotation)) {
            QMessageBox::warning(this, edit->text(), label("请先选择与当前画面匹配的方案",
                                                            "Select a matching profile for this display first"));
            return;
        }
    }
    bindings = profile["bindings"].toArray();
    editingPackage = package;
    map.setEditing(true);
    refresh();
}
void KeymapBar::finish() {
    pending.reset();
    map.setEditing(false);
    refresh();
}
void KeymapBar::save() {
    if (!map.editing() || pending || package != editingPackage) return;
    auto profiles = draft["profiles"].toArray();
    profile["bindings"] = bindings;
    if (index < 0) profiles.append(profile);
    else profiles.replace(index, profile);
    auto doc = draft;
    doc["profiles"] = profiles;
    if (!doc["enabled"].toBool()) {
        doc["enabled"] = true;
        doc["activeProfileId"] = profile["id"];
    }
    QProcess proc;
    proc.start(cli, {"--root", root, "keymap", "save", QString::number(instance),
        "--expect-revision", QString::number(doc["revision"].toInteger())});
    proc.write(QJsonDocument(doc).toJson(QJsonDocument::Compact));
    proc.closeWriteChannel();
    if (!proc.waitForFinished(5000) || proc.exitStatus() != QProcess::NormalExit || proc.exitCode()) {
        QMessageBox::warning(this, apply->text(),
            label("未保存，请检查键位冲突或重新打开方案。", "Save failed. Check for conflicts or reopen the profile.")
            + "\n" + QString::fromUtf8(proc.readAllStandardError()).left(400));
        return;
    }
    map.reload();
    finish();
}
void KeymapBar::paint(QPainter& painter, QRect area) const {
    if (!map.editing() && (!hints->isChecked() || !map.active())) return;
    const auto items = map.editing() ? bindings : map.profile()["bindings"].toArray();
    painter.save();
    painter.setClipRect(area);
    painter.setRenderHint(QPainter::Antialiasing);
    if (map.editing()) painter.fillRect(area, QColor(9, 16, 30, 65));
    painter.setBrush(QColor(21, 53, 99, 195));
    painter.setPen(QPen(QColor(235, 248, 255), 2));
    QFont font = painter.font();
    font.setPixelSize(14);
    font.setBold(true);
    painter.setFont(font);
    for (auto item : items) {
        QString text;
        auto box = marker(area, item.toObject(), &text);
        if (box.isEmpty()) continue;
        painter.drawRoundedRect(box, box.height()/2, box.height()/2);
        painter.drawText(box, Qt::AlignCenter, text);
    }
    if (pending) {
        auto p = position(area, *pending);
        painter.drawEllipse(p, 18, 18);
        painter.drawText(QRectF(p.x()-18,p.y()-18,36,36), Qt::AlignCenter, "?");
    }
    painter.restore();
}
void KeymapBar::assign(QJsonObject trigger, QJsonObject action) {
    // Reassign only equivalent simple bindings. Preserve chords and complex actions.
    for (int i=0; i<bindings.size(); ++i) {
        auto b = bindings.at(i).toObject();
        if (b["trigger"] != trigger) continue;
        auto type = b["action"].toObject()["type"].toString();
        if (type != "hold" && type != "tap" && type != "joystick") break;
        b["action"] = action;
        bindings.replace(i,b);
        return;
    }
    bindings.append(QJsonObject{{"id",newId()}, {"trigger",trigger}, {"action",action}});
}
void KeymapBar::mouse(QPoint pos, Qt::MouseButton button, QRect area) {
    if (!map.editing() || !area.contains(pos)) return;
    if (button == Qt::RightButton) {
        if (!pending) {
            for (int i=bindings.size()-1; i>=0; --i) {
                QString text;
                if (marker(area, bindings.at(i).toObject(), &text).contains(pos)) {
                    bindings.removeAt(i);
                    break;
                }
            }
        }
        pending.reset();
    } else if (button == Qt::LeftButton) {
        const double x = double(pos.x()-area.x())/area.width();
        const double y = double(pos.y()-area.y())/area.height();
        if (kind->currentIndex() == 2) {
            double r = 0.10 * qMin(area.width(),area.height());
            double dx = r/area.width() + 0.001, dy = r/area.height() + 0.001;
            assign({{"type","directional"},{"up","KeyW"},{"left","KeyA"},{"down","KeyS"},{"right","KeyD"}},
                   {{"type","joystick"},{"center",QJsonArray{qBound(dx,x,1-dx),qBound(dy,y,1-dy)}},{"radius",0.10}});
        } else pending = QPointF(x,y);
    }
    refresh();
}
bool KeymapBar::keyboard(int key, const QString& code, bool pressed) {
    if (!map.editing()) {
        if (key == Qt::Key_F9 && pressed) hints->toggle();
        if (key == Qt::Key_F10 && pressed) begin();
        return key == Qt::Key_F9 || key == Qt::Key_F10;
    }
    if (!pressed) return true;
    if (key == Qt::Key_Escape) finish();
    else if (key == Qt::Key_F10) save();
    else if (pending && !code.isEmpty() && code != "Shift" && code != "Control" && code != "Alt") {
        QJsonObject action{{"type","hold"}, {"point",QJsonArray{pending->x(),pending->y()}}};
        if (kind->currentIndex() == 1) {
            action["type"] = "tap";
            action["durationMs"] = 60;
        }
        assign({{"type","button"},{"device","keyboard"},{"code",code}}, action);
        pending.reset();
        refresh();
    }
    return true;
}
