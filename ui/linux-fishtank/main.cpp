// SPDX-License-Identifier: AGPL-3.0-or-later
#include "editor.h"
#include "focus.h"
#include "input.h"
#include "modavd-keymap.h"
#include "stream.h"

#include <QApplication>
#include <QCommandLineParser>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QKeyEvent>
#include <QLocale>
#include <QScreen>
#include <QLockFile>
#include <QPainter>
#include <QStandardPaths>
#include <QWidget>
#include <unistd.h>

struct Session {
    quint16 console = 0, port = 0;
    QByteArray token;
};

// Match the exact AVD, SDK, live process and console. Never pick the first emulator.
static Session discover(const QDir& runtime, const QString& sdk, const QString& avd) {
    Session found;
    const QString engine = sdk + "/emulator/qemu/linux-x86_64/qemu-system-x86_64-headless";
    for (const auto& file : runtime.entryInfoList({"pid_*.ini"}, QDir::Files | QDir::NoSymLinks)) {
        auto pid = file.baseName().mid(4).toUInt();
        if (!pid || file.ownerId() != getuid() || file.size() > 65536) continue;
        const auto proc = QString("/proc/%1/").arg(pid);
        if (QFileInfo(proc + "exe").canonicalFilePath() != engine) continue;
        QFile ini(file.filePath()), cmd(proc + "cmdline");
        if (!ini.open(QIODevice::ReadOnly) || !cmd.open(QIODevice::ReadOnly)) continue;
        QHash<QByteArray,QByteArray> props;
        for (auto line : ini.readAll().split('\n')) {
            auto eq = line.indexOf('=');
            if (eq > 0) props.insert(line.left(eq), line.mid(eq + 1).trimmed());
        }
        if (QFileInfo(QString::fromUtf8(props["avd.dir"])).canonicalFilePath() != avd ||
            QFileInfo(QString::fromUtf8(props["launcher.dir"])).canonicalFilePath() != sdk + "/emulator") continue;
        auto args = cmd.readAll().split('\0');
        auto arg = [&](QByteArray opt) {
            int i = args.indexOf(opt);
            return i < 0 ? QByteArray() : args.value(i + 1);
        };
        auto serial = props["port.serial"];
        auto id = props["avd.id"];
        if (id.isEmpty() || id + ".avd" != QFileInfo(avd).fileName().toUtf8() ||
            !(args.contains("@" + id) || arg("-avd") == id) || !args.contains("-no-window") ||
            !args.contains("-grpc-use-token") || arg("-grpc") != props["grpc.port"] ||
            arg("-ports") != serial + "," + props["port.adb"] || props["grpc.token"].isEmpty())
            continue;
        if (found.port) return {};
        found = {serial.toUShort(), props["grpc.port"].toUShort(), props["grpc.token"]};
    }
    return found;
}

class Player final : public QWidget {
public:
    Player(Stream& stream, const QString& document, const QString& adb, quint16 server, quint16 console)
        : mStream(stream),
          mMapping(document, callbacks()),
          mFocus(adb, server, console, [this](const QString& package) {
              mMapping.setPackage(package);
              if (mBar) mBar->focusChanged(package);
          }) {
        setFocusPolicy(Qt::StrongFocus);
        setMinimumSize(200, 180);
        setAttribute(Qt::WA_OpaquePaintEvent);
        mTitle = "ModAVD · " + QString::number(console) + " · ";
        mMapping.reload();
    }
    ~Player() override { releaseAll(); }

    void enableEditor(const QString& cli, const QString& root, int index) {
        mBar = new KeymapBar(this, mMapping, cli, root, index, [this] { releaseAll(); },
            [this](int code) {
                releaseAll();
                mStream.key(code, true);
                mStream.key(code, false);
            });
        setMinimumSize(560, 250);
    }

    void display(QImage frame, int rotation) {
        const bool first = mFrame.isNull();
        if (mFrame.size() != frame.size() || mRotation != rotation) {
            releaseAll();
            mRotation = rotation;
            mMapping.viewportChanged(frame.size(), (360 - rotation * 90) % 360);
            if (mBar) mBar->viewport(frame.size(), (360 - rotation * 90) % 360);
            if (first) {
                resize(frame.size().scaled(screen()->availableGeometry().size() * 0.75,
                                           Qt::KeepAspectRatio) + QSize(0, barHeight()));
            }
        }
        mFrame = std::move(frame);
        if (first) show();
        update();
    }
private:
    ModavdKeymap::Output callbacks() {
        ModavdKeymap::Output out;
        out.touch = [this](ModavdKeymap::Touch phase, int id, QPointF pos) {
            mStream.touch(100 - id, panelPoint(pos, mFrame.size(), mRotation),
                          phase != ModavdKeymap::Touch::Up);
        };
        out.key = [this](int code, bool down) { mStream.key(code, down); };
        out.changed = [this] {
            setWindowTitle(mTitle + mMapping.status(QLocale::system().language() == QLocale::Chinese));
        };
        return out;
    }

    int barHeight() const { return mBar ? 46 : 0; }
    void resizeEvent(QResizeEvent*) override {
        if (mBar) mBar->setGeometry(0, height()-barHeight(), width(), barHeight());
    }
    QRect content() const {
        auto s = mFrame.size().scaled(width(), height()-barHeight(), Qt::KeepAspectRatio);
        return QRect((width()-s.width())/2, (height()-barHeight()-s.height())/2, s.width(), s.height());
    }
    void paintEvent(QPaintEvent*) override {
        QPainter p(this);
        p.fillRect(rect(), Qt::black);
        if (!mFrame.isNull()) {
            p.setRenderHint(QPainter::SmoothPixmapTransform);
            p.drawImage(content(), mFrame);
            if (mBar) mBar->paint(p, content());
        }
    }
    void releaseAll() {
        mMapping.inputLost();
        for (int key : mNative) mStream.key(key, false);
        mNative.clear();
        if (mDragging) mStream.touch(1, mLast, false);
        mDragging = false;
    }
    void focusOutEvent(QFocusEvent*) override { releaseAll(); }
    void focusInEvent(QFocusEvent*) override { mFocus.invalidate(); }

    static int mods(Qt::KeyboardModifiers flags) {
        return (flags.testFlag(Qt::ShiftModifier) ? ModavdKeymap::Shift : 0) |
               (flags.testFlag(Qt::ControlModifier) ? ModavdKeymap::Control : 0) |
               (flags.testFlag(Qt::AltModifier) ? ModavdKeymap::Alt : 0);
    }
    void keyboard(QKeyEvent* ev, bool down) {
        if (ev->isAutoRepeat() || ev->nativeScanCode() < 9) return;
        int code = int(ev->nativeScanCode()) - 8;
        if (code > KEY_MAX) return;
        int scan = profileScan(code);
        if (mBar && mBar->keyboard(ev->key(), modavdKeymapCodeForScan(scan), down)) return;
        if (!down && mNative.remove(code)) {
            mMapping.input(scan, {}, mods(ev->modifiers()), false, false, true, false);
            mStream.key(code, false);
            return;
        }
        bool reserved = ev->modifiers().testFlag(Qt::MetaModifier);
        if (mMapping.input(scan, modavdKeymapCodeForScan(scan), mods(ev->modifiers()),
                           down, false, true, reserved, mDragging)) return;
        if (down && !reserved && !mNative.contains(code)) {
            mNative.insert(code);
            mStream.key(code, true);
        }
    }
    bool event(QEvent* event) override {
        // Tab must reach the profile before QWidget attempts focus traversal.
        if (event->type() == QEvent::KeyPress || event->type() == QEvent::KeyRelease) {
            keyboard(static_cast<QKeyEvent*>(event), event->type() == QEvent::KeyPress);
            return true;
        }
        return QWidget::event(event);
    }

    void mouse(QMouseEvent* ev, bool down) {
        auto rect = content();
        if (mBar && mMapping.editing()) {
            if (down) mBar->mouse(ev->pos(), ev->button(), rect);
            return;
        }
        if (ev->button() != Qt::LeftButton) {
            QString button;
            switch (ev->button()) {
            case Qt::RightButton: button = "MouseRight"; break;
            case Qt::BackButton: button = "MouseBack"; break;
            case Qt::ForwardButton: button = "MouseForward"; break;
            default: return;
            }
            mMapping.input(-int(ev->button()), button, mods(ev->modifiers()), down,
                           false, rect.contains(ev->pos()), false, mDragging);
            return;
        }
        if (down && rect.contains(ev->pos())) {
            mMapping.prepareNativeInput();
            mDragging = true;
            mouseMoveEvent(ev);
        } else if (!down && mDragging) {
            mStream.touch(1, mLast, false);
            mDragging = false;
        }
    }
    void mousePressEvent(QMouseEvent* ev) override { mouse(ev, true); }
    void mouseReleaseEvent(QMouseEvent* ev) override { mouse(ev, false); }
    void mouseMoveEvent(QMouseEvent* ev) override {
        if (!mDragging) return;
        auto r = content();
        QPointF point = ev->position() - r.topLeft();
        mLast = panelPoint({point.x()/r.width(), point.y()/r.height()}, mFrame.size(), mRotation);
        mStream.touch(1, mLast, true);
    }
    KeymapBar* mBar = nullptr;
    QString mTitle;
    Stream& mStream;
    ModavdKeymap mMapping;
    FocusMonitor mFocus;
    QImage mFrame;
    int mRotation = 0;
    QSet<int> mNative;
    QPoint mLast;
    bool mDragging = false;
};

int main(int argc, char** argv) {
    QApplication app(argc, argv);
    QCommandLineParser parser;
    parser.setApplicationDescription("Attach to a running headless ModAVD Next instance. "
                                     "Use --root DIR --instance N or --sdk SDK --avd DIR --adb-port PORT.");
    parser.addHelpOption();
    parser.addOptions({
        {"root", "ModAVD installation root", "dir"},
        {"instance", "Instance index under --root", "n"},
        {"sdk", "Android SDK directory", "path", qEnvironmentVariable("ANDROID_SDK_ROOT")},
        {"avd", "Running headless .avd directory", "path"},
        {"adb-port", "Private local ADB server port", "port"},
        {"editor-cli", "Enable editing using this ModAVD CLI with --root and --instance", "file"},
        {"keymap", "Read-only mapping document (default: AVD/modavd-keymap.json)", "file"}
    });
    parser.process(app);
    auto cli = QFileInfo(parser.value("editor-cli"));
    if (parser.isSet("editor-cli") && (!parser.isSet("root") || parser.isSet("keymap") ||
        !cli.isFile() || !cli.isExecutable())) parser.showHelp(1);
    auto sdk = QFileInfo(parser.value("sdk")).canonicalFilePath();
    auto avd = QFileInfo(parser.value("avd")).canonicalFilePath();
    auto adbPort = parser.value("adb-port").toUShort();
    if (parser.isSet("root") || parser.isSet("instance")) {
        bool valid = false;
        int index = parser.value("instance").toInt(&valid);
        QDir root(parser.value("root"));
        if (!valid || index < 0 || !parser.isSet("root") || parser.isSet("sdk") ||
            parser.isSet("avd") || parser.isSet("adb-port")) parser.showHelp(1);
        QFile metadata(root.filePath("mas-avd.json"));
        if (!metadata.open(QIODevice::ReadOnly)) return 1;
        auto config = QJsonDocument::fromJson(metadata.readAll());
        if (!config.isObject()) return 1;
        auto path = config["sdkRoot"].toString().trimmed();
        sdk = QFileInfo(root.filePath(path.isEmpty() ? "sdk" : path)).canonicalFilePath();
        avd = QFileInfo(root.filePath(QString("avd/mas_%1.avd").arg(index))).canonicalFilePath();
        const auto port = config["adbServerPort"];
        adbPort = port.isUndefined() ? 20050 : port.toVariant().toString().toUShort();
    }
    auto adb = sdk + "/platform-tools/adb";
    if (sdk.isEmpty() || !QFileInfo(adb).isExecutable() || !avd.endsWith(".avd") ||
        !QFileInfo(avd).isDir() || adbPort < 1024 || adbPort == 5037) parser.showHelp(1);
    auto document = parser.isSet("keymap") ? QFileInfo(parser.value("keymap")).absoluteFilePath()
                                           : avd + "/modavd-keymap.json";
    if (parser.isSet("keymap") && !QFileInfo(document).isFile()) {
        qCritical() << "Mapping file not found";
        return 1;
    }
    const auto base = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    if (base.isEmpty()) return 1;
    auto session = discover(QDir(base + "/avd/running"), sdk, avd);
    if (!session.port || !session.console) {
        qCritical() << "No unique headless session for this AVD and SDK";
        return 1;
    }
    QLockFile lock(base + "/modavd-fishtank-" + QString::number(session.console) + ".lock");
    lock.setStaleLockTime(0);
    if (!lock.tryLock()) {
        qCritical() << "This emulator already has a player";
        return 1;
    }
    Stream stream;
    Player player(stream, document, adb, adbPort, session.console);
    if (parser.isSet("editor-cli"))
        player.enableEditor(cli.canonicalFilePath(), QDir(parser.value("root")).absolutePath(),
                            parser.value("instance").toInt());
    if (!stream.start(session.port, session.token, [&](QImage frame, int angle) {
            player.display(std::move(frame), angle);
        })) {
        qCritical() << "Failed to open authenticated emulator display";
        return 1;
    }
    QTimer::singleShot(10000, &player, [&] {
        if (!player.isVisible()) {
            qCritical() << "No display frame received";
            app.exit(2);
        }
    });
    return app.exec();
}
