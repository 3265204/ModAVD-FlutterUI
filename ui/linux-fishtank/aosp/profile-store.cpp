// SPDX-License-Identifier: AGPL-3.0-or-later
#include "android/skin/qt/modavd-keymap-save.h"
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcess>
#include <QSaveFile>
#include <QTimer>

namespace modavd::keymap {
static QString root() { return qEnvironmentVariable("MODAVD_FISHTANK_ROOT"); }
static QString instance() { return qEnvironmentVariable("MODAVD_INSTANCE_INDEX", "0"); }
static QString cli() { return root() + "/modavd"; }
bool hasEditorContext() { return !root().isEmpty() && QFileInfo(cli()).isExecutable(); }
bool canEditGuestKey(const QString&) { return false; }
bool isStandaloneSnapshot() { return false; }

QJsonObject loadDocument(QString* error) {
    QProcess proc;
    proc.start(cli(), {"--root",root(),"keymap","get",instance()});
    if (proc.waitForFinished(3500) && proc.exitStatus() == QProcess::NormalExit && !proc.exitCode()) {
        auto data = proc.read(kMaxDocumentBytes+1);
        if (data.size() <= kMaxDocumentBytes) {
            auto doc = QJsonDocument::fromJson(data).object();
            if (doc["schemaVersion"].toInt() == 1 && doc["profiles"].isArray()) return doc;
        }
    }
    *error = QStringLiteral("无法加载当前实例的方案 / Cannot load this instance's profiles");
    return {};
}

void saveDocument(QObject* owner, const QJsonObject& doc,
                  std::function<void(QJsonObject, QString)> done) {
    auto* proc = new QProcess(owner);
    auto complete = [proc,done](bool success) {
        if (proc->property("handled").toBool()) return;
        proc->setProperty("handled",true);
        const auto result = QJsonDocument::fromJson(proc->readAllStandardOutput()).object();
        auto message = QString::fromUtf8(proc->readAllStandardError()).trimmed().left(500);
        proc->deleteLater();
        if (success && !result.isEmpty()) done(result,{});
        else done({},message.isEmpty() ? QStringLiteral("未能保存，请重新加载 / Save failed, reload profiles") : message);
    };
    QObject::connect(proc,&QProcess::finished,owner,[complete](int code,QProcess::ExitStatus status) {
        complete(!code && status == QProcess::NormalExit);
    });
    QObject::connect(proc,&QProcess::errorOccurred,owner,[complete](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) complete(false);
    });
    QTimer::singleShot(8000,proc,[proc] { if (proc->state() != QProcess::NotRunning) proc->kill(); });
    proc->start(cli(), {"--root",root(),"keymap","save",instance(),"--expect-revision",
                        QString::number(doc.value("revision").toInteger(-1))});
    proc->write(QJsonDocument(doc).toJson(QJsonDocument::Compact));
    proc->closeWriteChannel();
}

void saveDraftCopy(QObject*,const QString& path,const QJsonObject& doc,
                   std::function<void(QString)> done) {
    QSaveFile file(path);
    auto data = QJsonDocument(doc).toJson();
    if (QFileInfo::exists(path) || !file.open(QIODevice::WriteOnly) ||
        file.write(data) != data.size() || !file.commit())
        done(QStringLiteral("请另选一个新文件 / Choose a new filename"));
    else done({});
}
} // namespace modavd::keymap
