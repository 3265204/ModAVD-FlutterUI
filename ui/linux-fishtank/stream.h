// SPDX-License-Identifier: AGPL-3.0-or-later
#pragma once

#include <QImage>
#include <QObject>
#include <QTemporaryFile>
#include <atomic>
#include <thread>
#include <condition_variable>
#include <deque>
#include <mutex>
#include <functional>
#include <grpcpp/grpcpp.h>
#include "emulator_controller.grpc.pb.h"

namespace control = android::emulation::control;

// Only the newest frame is useful when the GUI falls behind.
class Stream final : public QObject {
public:
    using Frame = std::function<void(QImage, int)>;
    bool start(quint16 port, const QByteArray& token, Frame frame);
    ~Stream() override;
    void touch(int id, QPoint point, bool down);
    void key(int code, bool down);
private:
    void readFrames(Frame frame);
    void write(control::InputEvent ev);
    void sendInputs();
    std::mutex inputMutex;
    std::condition_variable wake;
    std::deque<control::InputEvent> pending;
    std::thread sender;
    bool finished = false;
    grpc::ClientContext video, input;
    std::unique_ptr<control::EmulatorController::Stub> stub;
    google::protobuf::Empty response;
    std::unique_ptr<grpc::ClientWriter<control::InputEvent>> writer;
    QTemporaryFile pixels{"/dev/shm/modavd-XXXXXX"};
    uchar* data = nullptr;
    std::thread reader;
    std::atomic_bool stopping{false};
    std::mutex mutex;
    QImage latest;
    int rotation = 0;
};
