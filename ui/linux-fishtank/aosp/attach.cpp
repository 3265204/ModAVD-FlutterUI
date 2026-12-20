// SPDX-License-Identifier: AGPL-3.0-or-later
#include "mapped-display.h"
#include "keymap-style.h"
#include "input.h"
#include "android/skin/qt/emulator-qt-window.h"
#include "android/skin/qt/lean-title-bar.h"
#include "android/skin/qt/tool-window.h"
#include "android/skin/qt/modavd-keymap-editor.h"
#include "app-tabs/fishtank-app-tabs.h"

#include <QApplication>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QKeyEvent>
#include <QLocale>
#include <QMouseEvent>
#include <QPushButton>
#include <QScreen>
#include <QWindow>
#include <QToolTip>
#include <QSocketNotifier>
#include <sys/syscall.h>
#include <unistd.h>

void mappedTouch(int id, int x, int y, bool down);
void mappedKey(int code, bool down);

namespace {
int mods(Qt::KeyboardModifiers flags) {
    return (flags.testFlag(Qt::ShiftModifier) ? ModavdKeymap::Shift : 0) |
           (flags.testFlag(Qt::ControlModifier) ? ModavdKeymap::Control : 0) |
           (flags.testFlag(Qt::AltModifier) ? ModavdKeymap::Alt : 0);
}
void toggleMaximize(QWidget* host) {
    if (host->isMaximized()) host->showNormal();
    else host->showMaximized();
}
}

MappedDisplay::MappedDisplay(EmulatorQtWindow* parent, QString root, QString instance, int server, int console)
    : QWidget(parent), display(parent), bar(nullptr),
      adbPath(qEnvironmentVariable("ANDROID_SDK_ROOT") + "/platform-tools/adb"),
      title("ModAVD · mas_" + instance),
      target({"-P", QString::number(server), "-s", "emulator-"+QString::number(console),"shell"}),
      map(root + "/avd/mas_" + instance + ".avd/modavd-keymap.json", outputs()),
      monitor(adbPath, server, console, [this](const QString& next) {
          updateFrame();
          package = next;
          map.setPackage(package);
          bar->keymapButton()->setEnabled(map.editing() || (!package.isEmpty() && !frame.isEmpty()));
          emit keymapStatusChanged();
      }) {
    auto* host = parent->containerWindow();
    host->setProperty("modavdLean",true);
    parent->setProperty("modavdLean",true);
    parent->toolWindow()->setProperty("modavdLean",true);
    host->setWindowFlags(Qt::Window | Qt::FramelessWindowHint | Qt::WindowSystemMenuHint |
                         Qt::WindowMinMaxButtonsHint | Qt::WindowCloseButtonHint);
    host->setMinimumSize(420,260);
    host->setFrameShape(QFrame::NoFrame);
    host->setWidgetResizable(true);
    host->setHorizontalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    host->setVerticalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    host->reserveTitleBar(LeanTitleBar::kHeight);
    host->resize(960,540+LeanTitleBar::kHeight);
    host->setWindowTitle(title);
    const auto uiFont = keymapStyle::font(14);
    QApplication::setFont(uiFont);
    QToolTip::setFont(keymapStyle::font(13));
    host->setFont(uiFont);
    setFont(uiFont);
    bar = new LeanTitleBar(host, false, true);
    bar->setGeometry(0,0,host->width(),LeanTitleBar::kHeight);
    bar->setButtonsEnabled(true);
    bar->setRotateAvailable(true,{});
    bar->keymapButton()->setEnabled(false);
    bar->show();
    connect(bar->closeButton(),&QPushButton::clicked,host,&QWidget::close);
    connect(bar->maximizeButton(),&QPushButton::clicked,host,[host]{toggleMaximize(host);});
    connect(bar->minimizeButton(),&QPushButton::clicked,host,&QWidget::showMinimized);
    connect(bar->backButton(),&QPushButton::clicked,this,[this]{systemKey(KEY_BACK);});
    connect(bar->homeButton(),&QPushButton::clicked,this,[this]{adb({"input","keyevent","KEYCODE_HOME"});});
    connect(bar->rotateButton(),&QPushButton::clicked,this,[this]{
        adb({"wm","user-rotation","lock", rotation ? "0" : "1"});
        QTimer::singleShot(250,this,[this]{monitor.invalidate();});
        QTimer::singleShot(800,this,[this]{monitor.invalidate();});
    });
    auto serial = std::to_string(console);
    android::fishtank::installAppTabs(*this,adbPath.toStdString(),serial,serial,
                                      QByteArray::number(server).constData());
    setMouseTracking(true);
    setFocusPolicy(Qt::StrongFocus);
    setGeometry(parent->rect());
    show();
    map.reload();
    attachModavdKeymapEditor(bar->keymapButton(),this);
    qApp->installEventFilter(this);
}
MappedDisplay::~MappedDisplay() {
    if (qApp) qApp->removeEventFilter(this);
    release();
}
QString MappedDisplay::keymapStatus() const {
    return map.status(QLocale::system().language()==QLocale::Chinese);
}
QRect MappedDisplay::keymapContentRect() const {
    if (frame.isEmpty()) return {};
    QRect area(QPoint(),frame.scaled(size(),Qt::KeepAspectRatio));
    area.moveCenter(rect().center());
    return area;
}
void MappedDisplay::setKeymapEditing(bool editing) {
    release();
    map.setEditing(editing);
    bar->keymapButton()->setEnabled(editing || (!package.isEmpty() && !frame.isEmpty()));
}
ModavdKeymap::Output MappedDisplay::outputs() {
    ModavdKeymap::Output out;
    out.touch = [this](ModavdKeymap::Touch phase, int id, QPointF pos) {
        auto xy = panelPoint(pos, frame, rotation);
        mappedTouch(100-id, xy.x(), xy.y(), phase != ModavdKeymap::Touch::Up);
    };
    out.key = mappedKey;
    out.changed = [this] { emit keymapStatusChanged(); };
    return out;
}
void MappedDisplay::resizeToFrame() {
    auto* host = window();
    if (host->isMaximized() || host->isFullScreen() || frame.isEmpty()) return;
    auto bounds = host->screen()->availableGeometry();
    auto area = frame.scaled(bounds.size()*0.76,Qt::KeepAspectRatio);
    if (area.width() > 1080) area.scale(1080,area.height(),Qt::KeepAspectRatio);
    auto center = host->isVisible() ? host->frameGeometry().center() : bounds.center();
    QSize targetSize(qMax(area.width(),host->minimumWidth()),area.height()+LeanTitleBar::kHeight);
    QRect placed(QPoint(),targetSize);
    placed.moveCenter(center);
    placed.moveLeft(qBound(bounds.left(),placed.left(),qMax(bounds.left(),bounds.right()-placed.width()+1)));
    placed.moveTop(qBound(bounds.top(),placed.top(),qMax(bounds.top(),bounds.bottom()-placed.height()+1)));
    host->setGeometry(placed);
}
void MappedDisplay::updateFrame() {
    auto spec = display->property("mappingFrame").toRect();
    if (spec.size().isEmpty()) return;
    const int guest = monitor.rotation() < 0 ? spec.x() : monitor.rotation();
    const int turn = (guest - spec.x() + 4) % 4;
    const QSize visible = turn % 2 ? spec.size().transposed() : spec.size();
    if (display->property("modavdQuarterTurns").toInt() != turn) {
        display->setProperty("modavdQuarterTurns", turn);
        display->update();
    }
    if (frame == visible && rotation == guest) return;
    release();
    frame = visible;
    rotation = guest;
    map.viewportChanged(frame, keymapGuestRotation());
    resizeToFrame();
    bar->keymapButton()->setEnabled(map.editing() || !package.isEmpty());
    emit keymapStatusChanged();
}
void MappedDisplay::release() {
    map.inputLost();
    if (dragging) mappedTouch(1,last.x(),last.y(),false);
    dragging = false;
}
void MappedDisplay::systemKey(int code) {
    release();
    mappedKey(code,true);
    mappedKey(code,false);
}
void MappedDisplay::adb(QStringList command) {
    release();
    auto* proc = new QProcess(this);
    connect(proc,&QProcess::finished,proc,&QObject::deleteLater);
    connect(proc,&QProcess::errorOccurred,proc,&QObject::deleteLater);
    QTimer::singleShot(5000,proc,[proc]{proc->kill();});
    proc->start(adbPath,target+command);
}

bool MappedDisplay::eventFilter(QObject* obj,QEvent* event) {
    auto* host = window();
    const auto type = event->type();
    if (obj==display && (type==QEvent::Resize || type==QEvent::Show)) {
        setGeometry(display->rect());
        raise();
        emit keymapStatusChanged();
    }
    if (obj==display && type==QEvent::DynamicPropertyChange &&
        static_cast<QDynamicPropertyChangeEvent*>(event)->propertyName()=="mappingFrame") updateFrame();
    if (obj==host && type==QEvent::Resize) {
        bar->setGeometry(0,0,host->width(),LeanTitleBar::kHeight);
        bar->raise();
    }
    if (obj==host && type==QEvent::WindowTitleChange && host->windowTitle()!=title)
        host->setWindowTitle(title);
    if (obj==host && type==QEvent::Close) {
        if (map.editing()) {
            bar->keymapButton()->click();
            event->ignore();
            return true;
        }
        closing=true;
        release();
    }
    if (obj==host && type==QEvent::WindowDeactivate) release();
    // The focus watcher remains live while the host window is inactive.
    // Do not disable the pressed toolbar button mid-click on activation.

    if (type==QEvent::MouseButtonPress || type==QEvent::MouseButtonDblClick) {
        auto* widget=qobject_cast<QWidget*>(obj);
        auto* e=static_cast<QMouseEvent*>(event);
        if (widget && widget->window()==host && e->button()==Qt::LeftButton && host->windowHandle()) {
            auto pt=host->mapFromGlobal(e->globalPosition().toPoint());
            Qt::Edges edges;
            if (!host->isMaximized()) {
                if (pt.x()<4) edges |= Qt::LeftEdge;
                if (pt.x()>=host->width()-4) edges |= Qt::RightEdge;
                if (pt.y()<4) edges |= Qt::TopEdge;
                if (pt.y()>=host->height()-4) edges |= Qt::BottomEdge;
            }
            if (edges && type==QEvent::MouseButtonPress && host->windowHandle()->startSystemResize(edges)) return true;
            if (bar->geometry().contains(pt) && pt.x()<bar->buttonsLeft() &&
                !bar->appTabClientRect().contains(pt)) {
                if (type==QEvent::MouseButtonDblClick) toggleMaximize(host);
                else host->windowHandle()->startSystemMove();
                return true;
            }
        }
    }
    if (obj!=display && obj!=host && obj!=this) return false;
    if (type!=QEvent::KeyPress && type!=QEvent::KeyRelease) return false;
    auto* key=static_cast<QKeyEvent*>(event);
    bool down=type==QEvent::KeyPress;
    if (key->key()==Qt::Key_F10 || key->key()==Qt::Key_F9) {
        if (down && !key->isAutoRepeat()) {
            if (key->key()==Qt::Key_F10) bar->keymapButton()->click();
            else { hints=!hints; emit keymapStatusChanged(); }
        }
        return true;
    }
    if (map.editing()) return true;
    if (key->nativeScanCode()<9 || key->nativeScanCode()>KEY_MAX+8) return false;
    int scan=profileScan(int(key->nativeScanCode())-8);
    return map.input(scan,modavdKeymapCodeForScan(scan),mods(key->modifiers()),down,
                     key->isAutoRepeat(),true,key->modifiers().testFlag(Qt::MetaModifier),dragging);
}
void MappedDisplay::pointerButton(QMouseEvent* e,bool down) {
    e->accept();
    if (map.editing()) return;
    auto area=keymapContentRect();
    if (e->button()!=Qt::LeftButton) {
        auto code=e->button()==Qt::RightButton ? "MouseRight" :
                  e->button()==Qt::BackButton ? "MouseBack" :
                  e->button()==Qt::ForwardButton ? "MouseForward" : "";
        if (*code) map.input(-int(e->button()),code,mods(e->modifiers()),down,false,area.contains(e->pos()),false,dragging);
        return;
    }
    if (down && area.contains(e->pos())) {
        setFocus();
        map.prepareNativeInput();
        dragging=true;
        mouseMoveEvent(e);
    } else if (!down && dragging) {
        dragging=false;
        mappedTouch(1,last.x(),last.y(),false);
    }
}
void MappedDisplay::mousePressEvent(QMouseEvent* e) { pointerButton(e,true); }
void MappedDisplay::mouseReleaseEvent(QMouseEvent* e) { pointerButton(e,false); }
void MappedDisplay::mouseMoveEvent(QMouseEvent* e) {
    e->accept();
    if (!dragging) return;
    auto r=keymapContentRect();
    if (r.isEmpty()) return;
    auto p=e->position()-r.topLeft();
    last=panelPoint({p.x()/r.width(),p.y()/r.height()},frame,rotation);
    mappedTouch(1,last.x(),last.y(),true);
}
void MappedDisplay::wheelEvent(QWheelEvent* e) {
    if (map.editing() || dragging) { e->accept(); return; }
    e->ignore();
}

void attachMappings(EmulatorQtWindow* window, int console, const std::string& discoveredName) {
    const auto root = QFileInfo(qEnvironmentVariable("MODAVD_FISHTANK_ROOT")).canonicalFilePath();
    if (root.isEmpty()) return;
    const auto instance = qEnvironmentVariable("MODAVD_INSTANCE_INDEX", "0");
    bool valid = false;
    const int index = instance.toInt(&valid);
    const auto server = qEnvironmentVariableIntValue("ANDROID_ADB_SERVER_PORT");
    const auto expected = qEnvironmentVariableIntValue("MODAVD_WINDOW_CONSOLE");
    const auto name = QStringLiteral("mas_") + instance;
    // The SDK rewrites ANDROID_AVD_HOME from its discovery record. Verify that
    // the discovered guest is the one whose profile the manager asked to edit.
    if (!valid || index < 0 || QString::number(index) != instance ||
        server < 1024 || server > 65535 || server == 5037 || console != expected ||
        name != QString::fromStdString(discoveredName) ||
        QFileInfo(qEnvironmentVariable("ANDROID_AVD_HOME")).canonicalFilePath() != root + "/avd" ||
        !QFileInfo(qEnvironmentVariable("ANDROID_SDK_ROOT") + "/platform-tools/adb").isExecutable()) {
        qFatal("Fishtank discovery does not match the requested ModAVD instance");
    }
    [[maybe_unused]] auto* player = new MappedDisplay(window, root, instance, server, console);
    // The SDK launcher execs QEMU. Watch this exact process so stopping
    // Android from the manager also closes the stream and its editor.
#ifdef SYS_pidfd_open
    const int engine = qEnvironmentVariableIntValue("MODAVD_WINDOW_ENGINE_PID");
    if (engine > 1) {
        const int fd = static_cast<int>(syscall(SYS_pidfd_open, engine, 0));
        if (fd >= 0) {
            auto* exited = new QSocketNotifier(fd, QSocketNotifier::Read, player);
            QObject::connect(exited, &QSocketNotifier::activated, player, [exited] {
                exited->setEnabled(false);
                QCoreApplication::exit(0);
            });
            QObject::connect(exited, &QObject::destroyed, [fd] { ::close(fd); });
        }
    }
#endif
}
