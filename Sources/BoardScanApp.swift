import SwiftUI
import RealityKit
import QuickLook

@main
struct BoardScanApp: App {
    var body: some SwiftUI.Scene {
        WindowGroup { ContentView() }
    }
}

@MainActor
final class ScanModel: ObservableObject {
    enum Phase { case home, capturing, building, done }

    @Published var phase: Phase = .home
    @Published var session: ObjectCaptureSession?
    @Published var progress = 0.0
    @Published var modelURL: URL?
    @Published var message: String?

    private var scanFolder: URL?

    var supported: Bool {
        ObjectCaptureSession.isSupported && PhotogrammetrySession.isSupported
    }

    func start() {
        do {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let folder = docs.appendingPathComponent("Scan-\(Int(Date().timeIntervalSince1970))")
            let images = folder.appendingPathComponent("Images")
            let checkpoints = folder.appendingPathComponent("Checkpoints")
            try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: checkpoints, withIntermediateDirectories: true)

            var config = ObjectCaptureSession.Configuration()
            config.checkpointDirectory = checkpoints
            config.isOverCaptureEnabled = true   // keep extra photos for a Mac rebuild

            let newSession = ObjectCaptureSession()
            newSession.start(imagesDirectory: images, configuration: config)
            scanFolder = folder
            session = newSession
            message = nil
            modelURL = nil
            phase = .capturing
        } catch {
            message = error.localizedDescription
        }
    }

    func cancel() {
        session?.cancel()
        session = nil
        phase = .home
    }

    func fail(_ text: String) {
        session = nil
        message = text
        phase = .home
    }

    func build() async {
        guard let folder = scanFolder, phase == .capturing else { return }
        session = nil   // free the camera and memory before reconstructing
        progress = 0
        phase = .building
        UIApplication.shared.isIdleTimerDisabled = true
        defer { UIApplication.shared.isIdleTimerDisabled = false }

        let output = folder.appendingPathComponent("board.usdz")
        do {
            var config = PhotogrammetrySession.Configuration()
            config.checkpointDirectory = folder.appendingPathComponent("Checkpoints")
            let photogrammetry = try PhotogrammetrySession(
                input: folder.appendingPathComponent("Images"),
                configuration: config)
            try photogrammetry.process(requests: [.modelFile(url: output)])

            for try await result in photogrammetry.outputs {
                switch result {
                case .requestProgress(_, let fraction):
                    progress = fraction
                case .requestError(_, let error):
                    fail("Build failed: \(error.localizedDescription)")
                    return
                case .processingComplete:
                    modelURL = output
                    phase = .done
                    return
                case .processingCancelled:
                    fail("Build cancelled.")
                    return
                default:
                    break
                }
            }
        } catch {
            fail("Build failed: \(error.localizedDescription)")
        }
    }
}

struct ContentView: View {
    @StateObject private var model = ScanModel()
    @State private var preview: URL?

    var body: some View {
        switch model.phase {
        case .home:
            VStack(spacing: 20) {
                Text("BoardScan").font(.largeTitle.bold())
                Text("Use soft, bright light. Put the board on newspaper or another busy pattern.")
                    .multilineTextAlignment(.center)
                if model.supported {
                    Button("New scan") { model.start() }.buttonStyle(.borderedProminent)
                } else {
                    Text("This iPhone needs LiDAR (a Pro model) to scan.")
                }
                if let message = model.message {
                    Text(message).foregroundStyle(.red)
                }
            }
            .padding()

        case .capturing:
            if let session = model.session {
                CaptureScreen(session: session, model: model)
            }

        case .building:
            VStack(spacing: 20) {
                ProgressView(value: model.progress)
                Text("Building 3D model: \(Int(model.progress * 100))%")
                Text("Keep the app open.")
            }
            .padding()

        case .done:
            VStack(spacing: 20) {
                Text("Model ready").font(.title)
                if let url = model.modelURL {
                    Button("View 3D model") { preview = url }.buttonStyle(.borderedProminent)
                    ShareLink("Share model", item: url)
                }
                Text("Photos and model are saved in Files > On My iPhone > BoardScan.")
                    .multilineTextAlignment(.center)
                Button("Back") { model.phase = .home }
            }
            .padding()
            .quickLookPreview($preview)
        }
    }
}

struct CaptureScreen: View {
    let session: ObjectCaptureSession
    let model: ScanModel

    var body: some View {
        ZStack {
            ObjectCaptureView(session: session)

            VStack {
                HStack {
                    Button("Cancel") { model.cancel() }
                    Spacer()
                    Text("\(session.numberOfShotsTaken) photos")
                }
                .padding()
                .background(.ultraThinMaterial)

                Spacer()
                controls.padding()
            }
        }
        .onChange(of: session.state) { _, state in
            if case .completed = state {
                Task { await model.build() }
            } else if case .failed(let error) = state {
                model.fail("Capture failed: \(error.localizedDescription)")
            }
        }
    }

    @ViewBuilder private var controls: some View {
        switch session.state {
        case .ready:
            Button("Find board") { _ = session.startDetecting() }
                .buttonStyle(.borderedProminent)
        case .detecting:
            Button("Start capturing") { session.startCapturing() }
                .buttonStyle(.borderedProminent)
        case .capturing:
            VStack(spacing: 12) {
                Button("Take photo") { session.requestImageCapture() }
                    .disabled(!session.canRequestImageCapture)
                if session.userCompletedScanPass {
                    Button("Another pass (different height)") { session.beginNewScanPass() }
                }
                Button("Finish and build") { session.finish() }
                    .disabled(session.numberOfShotsTaken < 20)
            }
            .buttonStyle(.borderedProminent)
        default:
            ProgressView()
        }
    }
}
