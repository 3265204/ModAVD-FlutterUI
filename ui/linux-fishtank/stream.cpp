// Copyright 2025 The Android Open Source Project
// SPDX-License-Identifier: Apache-2.0
// Adapted from SharedStreamEmulator, SharedMemoryRenderer and Fishtank's
// user_event_agent. Linux uses Qt file mapping and the public SDK gRPC stubs.
#include "stream.h"
#include <QCoreApplication>
#include <QDebug>
#include <QStorageInfo>
#include <utility>

using namespace control;

bool Stream::start(quint16 port, const QByteArray& token, Frame frame) {
    grpc::ChannelArguments args;
    args.SetInt(GRPC_ARG_ENABLE_HTTP_PROXY, 0);
    auto channel = grpc::CreateCustomChannel("127.0.0.1:" + std::to_string(port),
                                              grpc::InsecureChannelCredentials(), args);
    stub = EmulatorController::NewStub(channel);
    grpc::ClientContext probe;
    for (auto* ctx : {&probe, &video, &input})
        ctx->AddMetadata("authorization", "Bearer " + token.toStdString());
    probe.set_deadline(std::chrono::system_clock::now() + std::chrono::seconds(5));
    ImageFormat request;
    request.set_format(ImageFormat::RGB888);
    request.set_width(1);
    request.set_height(1);
    Image result;
    if (!stub->getScreenshot(&probe, request, &result).ok()) return false;

    // Keep a private, sparse mapping. Support displays up to 4K in either orientation.
    constexpr qint64 capacity = 4096LL * 2160 * 3;
    if (QStorageInfo("/dev/shm").bytesAvailable() < capacity ||
        !pixels.open() || !pixels.resize(capacity)) return false;
    data = pixels.map(0, capacity);
    if (!data) return false;
    writer = stub->streamInputEvent(&input, &response);
    sender = std::thread([this] { sendInputs(); });
    reader = std::thread([this, frame] { readFrames(frame); });
    return true;
}

void Stream::readFrames(Frame frame) {
    ImageFormat request;
    request.set_format(ImageFormat::RGB888);
    auto* transport = request.mutable_transport();
    transport->set_channel(ImageTransport::MMAP);
    transport->set_handle("file://" + pixels.fileName().toStdString());
    auto frames = stub->streamScreenshot(&video, request);
    Image image;
    while (!stopping && frames->Read(&image)) {
        auto& f = image.format();
        int w = f.width(), h = f.height();
        if (w <= 0 || h <= 0) continue;
        if (f.format() != ImageFormat::RGB888 || !image.image().empty() ||
            w > pixels.size() / 3 / h) {
            qWarning() << "Unexpected display format or size";
            video.TryCancel();
            break;
        }
        auto current = QImage(data, w, h, w * 3, QImage::Format_RGB888).copy();
        std::lock_guard lock(mutex);
        bool queued = !latest.isNull();
        latest = std::move(current);
        rotation = f.rotation().rotation();
        if (!queued) QMetaObject::invokeMethod(this, [this, frame] {
            std::unique_lock lock(mutex);
            auto copy = std::move(latest);
            int angle = rotation;
            lock.unlock();
            frame(std::move(copy), angle);
        }, Qt::QueuedConnection);
    }
    auto status = frames->Finish();
    if (!stopping) {
        qWarning() << "Display stream stopped, gRPC code" << status.error_code();
        QMetaObject::invokeMethod(this, [] { QCoreApplication::exit(2); }, Qt::QueuedConnection);
    }
}

Stream::~Stream() {
    {
        std::lock_guard lock(inputMutex);
        stopping = true;
    }
    wake.notify_one();
    video.TryCancel();
    if (reader.joinable()) reader.join();
    if (sender.joinable()) {
        std::unique_lock lock(inputMutex);
        if (!wake.wait_for(lock, std::chrono::milliseconds(500), [this] { return finished; }))
            input.TryCancel();
        lock.unlock();
        sender.join();
    }
}

// The GUI never waits for flow control on an emulator that has paused or quit.
void Stream::write(InputEvent ev) {
    std::lock_guard lock(inputMutex);
    if (pending.size() >= 1024) {
        qWarning() << "Input queue stalled";
        QCoreApplication::exit(2);
        return;
    }
    pending.push_back(std::move(ev));
    wake.notify_one();
}

void Stream::sendInputs() {
    for (;;) {
        std::unique_lock lock(inputMutex);
        wake.wait(lock, [this] { return stopping || !pending.empty(); });
        if (pending.empty()) break;
        auto event = std::move(pending.front());
        pending.pop_front();
        lock.unlock();
        if (!writer->Write(event)) {
            QMetaObject::invokeMethod(this, [] { QCoreApplication::exit(2); }, Qt::QueuedConnection);
            break;
        }
    }
    writer->WritesDone();
    writer->Finish();
    std::lock_guard lock(inputMutex);
    finished = true;
    wake.notify_one();
}

void Stream::touch(int id, QPoint point, bool down) {
    InputEvent ev;
    auto touch = ev.mutable_touch_event()->add_touches();
    touch->set_identifier(id);
    touch->set_x(point.x());
    touch->set_y(point.y());
    touch->set_pressure(down ? 1024 : 0);
    write(std::move(ev));
}

void Stream::key(int code, bool down) {
    InputEvent ev;
    auto key = ev.mutable_key_event();
    key->set_codetype(KeyboardEvent::Evdev);
    key->set_keycode(code);
    key->set_eventtype(down ? KeyboardEvent::keydown : KeyboardEvent::keyup);
    write(std::move(ev));
}
