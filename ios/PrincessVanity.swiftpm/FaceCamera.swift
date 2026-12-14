import AVFoundation
import CoreImage
import SwiftUI
import UIKit
import Vision

/// Runs the front camera and finds Lexi's face in every frame with Apple's
/// Vision face landmarks. This works on every iPhone and iPad with a front
/// camera (it does not need a Face ID camera).
final class FaceCamera: NSObject, ObservableObject {
    enum Status {
        case starting, running, denied, unavailable
    }

    @Published private(set) var status: Status = .starting
    /// The face, in camera image pixels (upright, mirrored, y pointing down).
    @Published private(set) var face: FaceGeometry?
    @Published private(set) var imageSize = CGSize(width: 720, height: 1280)

    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "vanity.camera.session")
    private let videoQueue = DispatchQueue(label: "vanity.camera.video", qos: .userInteractive)
    private let output = AVCaptureVideoDataOutput()
    private var configured = false
    private var orientation: AVCaptureVideoOrientation = .portrait

    private let bufferLock = NSLock()
    private var latestBuffer: CVPixelBuffer?
    private let ciContext = CIContext()

    // Only touched on videoQueue.
    private var smoothed: FaceGeometry?
    private var missedFrames = 0

    // MARK: Start and stop

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            sessionQueue.async { self.configureAndRun() }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.sessionQueue.async { self.configureAndRun() }
                } else {
                    self.setStatus(.denied)
                }
            }
        default:
            setStatus(.denied)
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    /// Called when the iPad turns, so camera frames stay upright.
    func setOrientation(_ newOrientation: AVCaptureVideoOrientation) {
        sessionQueue.async {
            self.orientation = newOrientation
            self.applyOrientation()
        }
    }

    private func applyOrientation() {
        guard let connection = output.connection(with: .video) else { return }
        if connection.isVideoOrientationSupported {
            connection.videoOrientation = orientation
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = true
        }
    }

    private func configureAndRun() {
        if !configured {
            guard
                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                let input = try? AVCaptureDeviceInput(device: device)
            else {
                setStatus(.unavailable)
                return
            }

            session.beginConfiguration()
            if session.canSetSessionPreset(.hd1280x720) {
                session.sessionPreset = .hd1280x720
            }
            guard session.canAddInput(input) else {
                session.commitConfiguration()
                setStatus(.unavailable)
                return
            }
            session.addInput(input)

            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: videoQueue)
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                setStatus(.unavailable)
                return
            }
            session.addOutput(output)
            applyOrientation()
            session.commitConfiguration()
            configured = true
        }

        if !session.isRunning {
            session.startRunning()
        }
        setStatus(.running)
    }

    private func setStatus(_ newStatus: Status) {
        DispatchQueue.main.async { self.status = newStatus }
    }

    // MARK: Photos

    /// The latest camera frame, upright and mirrored like the mirror shows it.
    func snapshot() -> CGImage? {
        bufferLock.lock()
        let buffer = latestBuffer
        bufferLock.unlock()
        guard let buffer = buffer else { return nil }
        let image = CIImage(cvPixelBuffer: buffer)
        return ciContext.createCGImage(image, from: image.extent)
    }

    // MARK: Face landmarks

    fileprivate static func geometry(from observation: VNFaceObservation, size: CGSize) -> FaceGeometry? {
        guard
            let landmarks = observation.landmarks,
            let outerLips = landmarks.outerLips,
            let innerLips = landmarks.innerLips,
            let leftEye = landmarks.leftEye,
            let rightEye = landmarks.rightEye,
            let leftBrow = landmarks.leftEyebrow,
            let rightBrow = landmarks.rightEyebrow
        else { return nil }

        // Vision puts (0, 0) at the bottom left. Flip so y points down.
        func points(_ region: VNFaceLandmarkRegion2D) -> [CGPoint] {
            region.pointsInImage(imageSize: size).map { CGPoint(x: $0.x, y: size.height - $0.y) }
        }

        let rect = VNImageRectForNormalizedRect(observation.boundingBox, Int(size.width), Int(size.height))
        let box = CGRect(x: rect.minX, y: size.height - rect.maxY, width: rect.width, height: rect.height)

        return FaceGeometry(
            outerLips: points(outerLips),
            innerLips: points(innerLips),
            leftEye: points(leftEye),
            rightEye: points(rightEye),
            leftBrow: points(leftBrow),
            rightBrow: points(rightBrow),
            box: box
        )
    }
}

extension FaceCamera: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        bufferLock.lock()
        latestBuffer = pixelBuffer
        bufferLock.unlock()

        let size = CGSize(width: CVPixelBufferGetWidth(pixelBuffer), height: CVPixelBufferGetHeight(pixelBuffer))
        let request = VNDetectFaceLandmarksRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        try? handler.perform([request])

        var found: FaceGeometry?
        if let biggest = request.results?.max(by: { $0.boundingBox.width < $1.boundingBox.width }) {
            found = FaceCamera.geometry(from: biggest, size: size)
        }

        if let found = found {
            missedFrames = 0
            if let previous = smoothed {
                smoothed = previous.blended(toward: found, amount: 0.6)
            } else {
                smoothed = found
            }
        } else {
            // Keep the makeup in place for a few frames if the face is lost
            // for a blink.
            missedFrames += 1
            if missedFrames > 8 { smoothed = nil }
        }

        let result = smoothed
        DispatchQueue.main.async {
            if self.imageSize != size { self.imageSize = size }
            self.face = result
        }
    }
}

// MARK: - Live camera view

struct CameraPreview: UIViewRepresentable {
    let camera: FaceCamera
    let isRunning: Bool

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = camera.session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.onOrientation = { [weak camera] orientation in
            camera?.setOrientation(orientation)
        }
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        if uiView.wasRunning != isRunning {
            uiView.wasRunning = isRunning
            uiView.setNeedsLayout()
        }
    }
}

final class PreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        // swiftlint:disable:next force_cast
        layer as! AVCaptureVideoPreviewLayer
    }

    var onOrientation: ((AVCaptureVideoOrientation) -> Void)?
    var wasRunning = false
    private var lastOrientation: AVCaptureVideoOrientation?

    override init(frame: CGRect) {
        super.init(frame: frame)
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        // Turning the iPad all the way around keeps the same size, so also
        // listen for rotations directly.
        NotificationCenter.default.addObserver(
            self, selector: #selector(deviceTurned),
            name: UIDevice.orientationDidChangeNotification, object: nil)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    @objc private func deviceTurned() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard
            let interface = window?.windowScene?.interfaceOrientation,
            let orientation = AVCaptureVideoOrientation(rawValue: interface.rawValue)
        else { return }

        if let connection = previewLayer.connection, connection.isVideoOrientationSupported {
            connection.videoOrientation = orientation
        }
        if orientation != lastOrientation {
            lastOrientation = orientation
            onOrientation?(orientation)
        }
    }
}
