// SPDX-License-Identifier: AGPL-3.0-or-later
#pragma once

#include <QApplication>
#include <algorithm>
#include <QCheckBox>
#include <QComboBox>
#include <QSpinBox>
#include <QFontDatabase>
#include <QFileInfo>
#include <QPainter>
#include <QPushButton>
#include <QStyledItemDelegate>

// Keep the Qt player in sync with ModAvdBrand and manager_typography.dart.
namespace keymapStyle {
inline constexpr auto coral = "#f07060";

inline QFont font(int size) {
    static const QStringList families = [] {
        const auto id = QFontDatabase::addApplicationFont(
            QCoreApplication::applicationDirPath() + "/fonts/GoogleSans.ttf");
        auto list = QFontDatabase::applicationFontFamilies(id);
        // Load CJK explicitly. The SDK Qt build may not be able to read the
        // desktop's fontconfig cache, even when Noto is installed.
        const auto file = QCoreApplication::applicationDirPath() + "/fonts/NotoSansCJK-Regular.ttc";
        QFontDatabase::addApplicationFont(QFileInfo::exists(file) ? file :
            QStringLiteral("/usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc"));
        list << "Noto Sans CJK SC" << "Source Han Sans SC" << QApplication::font().family();
        return list;
    }();
    QFont result(families);
    result.setPixelSize(size);
    return result;
}

inline QString sheet(bool dark) {
    return QStringLiteral(R"(
        QWidget {color:%1;}
        QWidget:disabled {color:%2;}
        QDialog, QMessageBox, QInputDialog {background:%3;}
        QWidget#editor {background:%3; border:1px solid %4;}
        QScrollArea#panelScroll, QWidget#panelBody {background:%3; border:none;}
        QWidget#header, QWidget#footer {background:%5;}
        QLabel#heading {font-size:18px; font-weight:600;}
        QLabel#muted, QLabel#notice {font-size:13px; color:%6;}
        QLabel#notice {color:%7;}
        QLineEdit, QComboBox, QSpinBox, QPushButton {
            background:%8; border:1px solid %4; border-radius:5px;
            min-height:30px; padding:0 10px;
        }
        QComboBox {padding-right:24px;}
        QComboBox::drop-down {width:26px; border:none;}
        QComboBox::down-arrow, QSpinBox::up-arrow, QSpinBox::down-arrow {image:none; width:0; height:0;}
        QSpinBox {padding:0 18px 0 8px;}
        QSpinBox::up-button, QSpinBox::down-button {width:16px; border:none;}
        QComboBox:hover, QPushButton:hover, QPushButton#icon:hover {background:%9;}
        QPushButton:pressed, QPushButton#icon:pressed {background:%5;}
        QPushButton#icon {border:1px solid transparent; background:transparent; padding:0;}
        QPushButton:focus, QPushButton#icon:focus, QComboBox:focus, QSpinBox:focus,
        QLineEdit:focus {border-bottom:2px solid %7;}
        QPushButton#primary {background:#f07060; border-color:#f07060; color:#22130f; font-weight:500;}
        QPushButton#primary:hover {background:#f48272;}
        QPushButton#primary:pressed {background:#ea6452;}
        QPushButton:disabled, QPushButton#primary:disabled {background:%3; color:%2; border-color:%4;}
        QPushButton#icon:disabled {background:transparent; border-color:transparent;}
        QPushButton::menu-indicator {width:0;}
        QListWidget, QComboBox QAbstractItemView, QMenu {
            background:%10; border:1px solid %4; border-radius:6px;
            padding:4px; outline:0; selection-background-color:%9; selection-color:%1;
        }
        QMenu::item {padding:7px 22px 7px 14px; border-radius:4px;}
        QMenu::item:selected {background:%9;}
        QMenu::separator {height:1px; margin:4px 8px; background:%4;}
        QMenu::item:disabled {color:%2;}
        QScrollBar:vertical {background:transparent; width:6px;}
        QScrollBar::handle:vertical {background:%2; min-height:20px; border-radius:3px;}
        QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical {height:0;}
        QSlider::groove:horizontal {background:%2; height:4px; border-radius:2px;}
        QSlider::sub-page:horizontal {background:#f07060; border-radius:2px;}
        QSlider::handle:horizontal {background:#f07060; border:4px solid %8;
                                   width:10px; margin:-7px 0; border-radius:9px;}
        QSlider::sub-page:disabled, QSlider::handle:disabled {background:%2;}
    )").arg(dark ? "#fafafa" : "#1b1b1b", dark ? "#818181" : "#999999",
           dark ? "#2c2c2c" : "#f3f3f3", dark ? "#484848" : "#dedede",
           dark ? "#202020" : "#fafafa", dark ? "#c4c4c4" : "#626262",
           dark ? "#f58a7b" : "#b2402e", dark ? "#3d3d3d" : "#ffffff",
           dark ? "#494949" : "#e8e8e8", dark ? "#323232" : "#ffffff");
}

enum class Glyph { More, Undo, Redo, Remove, Add, Close, Collapse, Expand, Keyboard };

inline QIcon icon(Glyph glyph, QColor ink) {
    QPixmap pix(40,40);
    pix.setDevicePixelRatio(2);
    pix.fill(Qt::transparent);
    QPainter p(&pix);
    p.setRenderHint(QPainter::Antialiasing);
    p.setPen(QPen(ink, 1.35, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    switch (glyph) {
    case Glyph::More:
        p.setPen(QPen(ink, 2.4, Qt::SolidLine, Qt::RoundCap));
        for (int x : {4,10,16}) p.drawPoint(x,10);
        break;
    case Glyph::Undo:
    case Glyph::Redo:
        if (glyph == Glyph::Redo) { p.translate(20,0); p.scale(-1,1); }
        p.drawPolyline(QPolygon({{7,3},{3,7},{7,11}}));
        p.drawLine(3,7,12,7);
        p.drawArc(8,7,9,9,90*16,-180*16);
        p.drawLine(12,16,7,16);
        break;
    case Glyph::Remove:
        p.drawLine(3,5,17,5);
        p.drawLine(8,3,12,3);
        p.drawPolyline(QPolygon({{5,5},{6,17},{14,17},{15,5}}));
        p.drawLine(9,8,9,14);
        p.drawLine(11,8,11,14);
        break;
    case Glyph::Add:
        p.drawLine(10,3,10,17);
        p.drawLine(3,10,17,10);
        break;
    case Glyph::Close:
        p.drawLine(5,5,15,15);
        p.drawLine(15,5,5,15);
        break;
    case Glyph::Collapse:
    case Glyph::Expand:
        if (glyph == Glyph::Expand) { p.translate(0,20); p.scale(1,-1); }
        p.drawPolyline(QPolygon({{4,13},{10,7},{16,13}}));
        break;
    case Glyph::Keyboard:
        p.drawRoundedRect(QRectF(1,4,18,12),2,2);
        for (int x : {4,7,10,13,16}) {
            p.drawPoint(x,7);
            p.drawPoint(x,10);
        }
        p.drawLine(6,13,14,13);
        break;
    }
    p.end();
    QIcon result(pix);
    QPixmap dim = pix;
    QPainter fade(&dim);
    fade.setCompositionMode(QPainter::CompositionMode_DestinationIn);
    fade.fillRect(dim.rect(), QColor(0,0,0,86));
    fade.end();
    result.addPixmap(dim,QIcon::Disabled);
    return result;
}

// The bundled Qt platform theme has no matching dark arrow assets.
inline void chevron(QPainter& p, int x, int y, int radius) {
    p.setRenderHint(QPainter::Antialiasing);
    p.setPen(QPen(p.pen().color(), 1.3, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p.drawPolyline(QPolygon({{x-radius,y-radius/2},{x,y+radius/2},{x+radius,y-radius/2}}));
}

class Combo final : public QComboBox {
   public:
    using QComboBox::QComboBox;
    void paintEvent(QPaintEvent* event) override {
        QComboBox::paintEvent(event);
        QPainter p(this);
        p.setPen(palette().windowText().color());
        chevron(p, width()-16, height()/2, 5);
    }
};

class Spin final : public QSpinBox {
   public:
    using QSpinBox::QSpinBox;
    void paintEvent(QPaintEvent* event) override {
        QSpinBox::paintEvent(event);
        QPainter p(this);
        p.setPen(palette().windowText().color());
        chevron(p, width()-10, height()/4+1, -3);
        chevron(p, width()-10, 3*height()/4-1, 3);
    }
};

class HintSwitch final : public QCheckBox {
   public:
    using QCheckBox::QCheckBox;
    QSize sizeHint() const override { return {fontMetrics().horizontalAdvance(text())+56, 28}; }
    bool hitButton(const QPoint& pos) const override { return rect().contains(pos); }
    void paintEvent(QPaintEvent*) override {
        QPainter p(this);
        p.setRenderHint(QPainter::Antialiasing);
        if (!isEnabled()) p.setOpacity(0.45);
        const auto ink = palette().windowText().color();
        p.setPen(ink);
        p.drawText(rect(), Qt::AlignVCenter | Qt::AlignLeft, text());
        p.translate(width()-42,height()/2-10);
        p.setBrush(isChecked() ? QColor(coral) : QColor(Qt::transparent));
        p.setPen(isChecked() ? QColor(coral) : ink);
        p.drawRoundedRect(QRectF(1,1,39,19),9.5,9.5);
        p.setPen(Qt::NoPen);
        p.setBrush(isChecked() ? QColor("#22130f") : ink);
        p.drawEllipse(QPointF(isChecked() ? 30 : 11,10.5),6,6);
        if (hasFocus()) {
            p.setPen(ink);
            p.setBrush(Qt::NoBrush);
            p.drawRoundedRect(QRectF(0,-1,41,23),11,11);
        }
    }
};

enum Role { Action = Qt::UserRole+1, Trigger, Listening, Directions };

inline QRect directionBadge(const QRect& row, int direction) {
    return {row.right()-9-4*44+direction*44,row.center().y()-12,40,26};
}
class BindingRow final : public QStyledItemDelegate {
   public:
    using QStyledItemDelegate::QStyledItemDelegate;
    QSize sizeHint(const QStyleOptionViewItem&, const QModelIndex&) const override { return {160,42}; }
    void paint(QPainter* p, const QStyleOptionViewItem& opt, const QModelIndex& item) const override {
        p->save();
        p->setRenderHint(QPainter::Antialiasing);
        const bool active = opt.state & QStyle::State_Selected;
        const bool hover = opt.state & QStyle::State_MouseOver;
        const auto ink = opt.palette.text().color();
        const auto row = opt.rect.adjusted(0,1,0,-1);
        p->setPen(Qt::NoPen);
        if (active || hover) {
            p->setBrush(QColor(ink.red(),ink.green(),ink.blue(),active ? 22 : 12));
            p->drawRoundedRect(row,4,4);
        }
        if (active) {
            p->setBrush(QColor(coral));
            p->drawRoundedRect(row.left(),row.top()+10,3,20,1.5,1.5);
        }
        const bool listening = item.data(Listening).toBool();
        const auto key = item.data(Trigger).toString();
        const auto keys = item.data(Directions).toStringList();
        const int width = keys.isEmpty()
            ? qBound(34, opt.fontMetrics.horizontalAdvance(key)+20, qMax(34,row.width()-90))
            : 4*44;
        const QRect badge(row.right()-width-9,row.top()+7,width,26);
        p->setPen(ink);
        p->drawText(row.adjusted(14,0,-width-20,0), Qt::AlignVCenter | Qt::AlignLeft,
                    opt.fontMetrics.elidedText(item.data(Action).toString(),Qt::ElideRight,row.width()-width-35));
        auto drawKey = [&](const QRect& rect, const QString& text, bool armed) {
            p->setPen(armed ? QColor(coral) : QColor(ink.red(),ink.green(),ink.blue(),45));
            p->setBrush(QColor(ink.red(),ink.green(),ink.blue(),14));
            p->drawRoundedRect(rect,5,5);
            p->setPen(ink);
            p->drawText(rect, Qt::AlignCenter,
                        opt.fontMetrics.elidedText(text, Qt::ElideRight,rect.width()-6));
        };
        if (keys.size() == 4) {
            for (int i=0; i<4; ++i) {
                const bool armed = listening && item.data(Listening).toInt() == i+1;
                drawKey(directionBadge(row,i), keys[i], armed);
            }
        } else {
            drawKey(badge, key, listening);
        }
        p->restore();
    }
};
} // namespace keymapStyle
