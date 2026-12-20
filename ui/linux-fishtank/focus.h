// SPDX-License-Identifier: AGPL-3.0-or-later
#pragma once
#include <QProcess>
#include <QProcessEnvironment>
#include <QRegularExpression>
#include <QTimer>
#include <functional>

inline QString focusedPackage(const QString& displays) {
    static const QRegularExpression display(R"(^\s*Display: mDisplayId=(\d+)\b)");
    static const QRegularExpression focus(
        R"(^\s*mCurrentFocus=Window\{[0-9a-fA-F]+ u\d+ ([a-zA-Z0-9_.]+)/[^ }]+\})");
    bool primary = false;
    for (const auto& line : displays.split('\n')) {
        auto section = display.match(line);
        if (section.hasMatch()) primary = section.captured(1) == "0";
        if (!primary) continue;
        auto window = focus.match(line);
        if (window.hasMatch()) return window.captured(1);
    }
    return {};
}

// WindowManager may rotate the guest independently of the emulator sensors.
inline int primaryRotation(const QString& displays) {
    static const QRegularExpression display(R"(^\s*Display: mDisplayId=(\d+)\b)");
    static const QRegularExpression rotation(R"(^\s*mRotation=([0-3])\b)");
    bool primary = false;
    for (const auto& line : displays.split('\n')) {
        auto section = display.match(line);
        if (section.hasMatch()) primary = section.captured(1) == "0";
        if (!primary) continue;
        auto match = rotation.match(line);
        if (match.hasMatch()) return match.captured(1).toInt();
    }
    return -1;
}

// Events only invalidate focus. Always confirm with WindowManager, never select
// an app from an arbitrary log message. Discard snapshots overtaken by events.
class FocusMonitor final : public QObject {
public:
    int rotation() const { return mRotation; }
    using Changed = std::function<void(const QString&)>;
    FocusMonitor(QString adb, quint16 server, quint16 console, Changed changed)
        : mChanged(std::move(changed)) {
        const QStringList target = {"-P", QString::number(server), "-s",
                                    "emulator-" + QString::number(console), "shell"};
        auto env = QProcessEnvironment::systemEnvironment();
        env.remove("ADB_SERVER_SOCKET");
        env.remove("ANDROID_ADB_SERVER_ADDRESS");
        env.insert("ANDROID_ADB_SERVER_PORT", QString::number(server));
        for (auto* proc : {&mEvents, &mQuery}) {
            proc->setProcessEnvironment(env);
            proc->setProgram(adb);
            proc->setStandardErrorFile(QProcess::nullDevice());
        }
        mEvents.setArguments(target + QStringList{"logcat", "-b", "events", "-v", "brief",
            "-T", "1", "input_focus:I", "wm_set_resumed_activity:I", "*:S"});
        mQuery.setArguments(target + QStringList{"dumpsys", "-t", "2", "window", "displays"});
        mDebounce.setSingleShot(true);
        mDeadline.setSingleShot(true);
        connect(&mEvents, &QProcess::readyReadStandardOutput, this, [this] {
            mEvents.readAllStandardOutput();
            invalidate();
        });
        connect(&mEvents, &QProcess::started, this, [this] { invalidate(); });
        connect(&mEvents, &QProcess::finished, this, [this] { invalidate(); });
        connect(&mQuery, &QProcess::finished, this, [this](int code, QProcess::ExitStatus status) {
            mDeadline.stop();
            auto output = mQuery.readAllStandardOutput();
            if (mVersion != mRequested || !watching()) return;
            if (code || status != QProcess::NormalExit) {
                mChanged({});
                return;
            }
            const auto snapshot = QString::fromUtf8(output);
            mRotation = primaryRotation(snapshot);
            mChanged(focusedPackage(snapshot));
        });
        connect(&mQuery, &QProcess::errorOccurred, this, [this] { mChanged({}); });
        connect(&mDeadline, &QTimer::timeout, this, [this] {
            mChanged({});
            mQuery.kill();
        });
        connect(&mDebounce, &QTimer::timeout, this, [this] { query(); });
        connect(&mSweep, &QTimer::timeout, this, [this] {
            if (mEvents.state() == QProcess::NotRunning) mEvents.start();
            else if (watching() && mQuery.state() == QProcess::NotRunning) query();
        });
        mSweep.start(5000);
        mEvents.start();
    }
    ~FocusMonitor() override {
        for (auto* proc : {&mEvents, &mQuery}) {
            proc->disconnect(this);
            if (proc->state() != QProcess::NotRunning) {
                proc->kill();
                proc->waitForFinished(1000);
            }
        }
    }
    void invalidate() {
        ++mVersion;
        mChanged({});
        mDebounce.start(45);
    }

private:
    bool watching() const { return mEvents.state() == QProcess::Running; }
    void query() {
        if (!watching()) return;
        if (mQuery.state() != QProcess::NotRunning) {
            mDebounce.start(45);
            return;
        }
        mRequested = mVersion;
        mDeadline.start(2800);
        mQuery.start();
    }
    int mRotation = -1;
    Changed mChanged;
    QProcess mEvents, mQuery;
    QTimer mSweep, mDeadline, mDebounce;
    quint64 mVersion = 0, mRequested = 0;
};
