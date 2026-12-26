import SwiftUI
import AVFoundation
import simd
import Darwin

struct Reading: Codable {
    let fx, fy, cx, cy, lensPosition: Float
}
struct Export: Codable {
    let model, camera, timestamp: String
    let width, height: Int
    let zoom: Double
    let cameraMatrix: [[Float]]
    let samples: [Reading]
    let calibrated, clinicalUse: Bool
    let units, distortionStatus: String
}

final class Reader: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var message = "Arka ana kamera • Görüntü kaydedilmez"
    @Published var url: URL?
    @Published var busy = false
    private let q = DispatchQueue(label:"ga.metadata")
    private var session: AVCaptureSession?
    private var device: AVCaptureDevice?
    private var samples: [Reading] = []
    private var serial = 0
    private func finish(_ text:String, _ file:URL? = nil) {
        session?.stopRunning()
        session = nil
        device = nil
        DispatchQueue.main.async {
            self.busy = false
            self.message = text
            self.url = file
        }
    }
    func begin() {
        guard !busy else { return }
        busy = true
        url = nil
        message = "Telefonu sabit tutun. Netlik bekleniyor…"
        AVCaptureDevice.requestAccess(for:.video) { granted in
            self.q.async {
                if granted { self.start() }
                else { self.finish("Ayarlar’dan kamera izni verin.") }
            }
        }
    }
    private func start() {
        serial += 1
        let token = serial
        samples.removeAll()
        guard let d = AVCaptureDevice.default(.builtInWideAngleCamera, for:.video, position:.back),
              let input = try? AVCaptureDeviceInput(device:d) else { finish("Ana kamera açılamadı."); return }
        for preset in [AVCaptureSession.Preset.hd1920x1080, .hd1280x720, .high] {
            let s = AVCaptureSession()
            guard s.canAddInput(input) else { continue }
            s.addInput(input)
            guard s.canSetSessionPreset(preset) else { s.removeInput(input); continue }
            s.sessionPreset = preset
            let out = AVCaptureVideoDataOutput()
            out.alwaysDiscardsLateVideoFrames = true
            guard s.canAddOutput(out) else { s.removeInput(input); continue }
            s.addOutput(out)
            guard let c = out.connection(with:.video) else { s.removeInput(input); continue }
            if c.isVideoStabilizationSupported { c.preferredVideoStabilizationMode = .off }
            guard c.isCameraIntrinsicMatrixDeliverySupported else { s.removeInput(input); continue }
            c.isCameraIntrinsicMatrixDeliveryEnabled = true
            out.setSampleBufferDelegate(self, queue:q)
            session = s
            device = d
            s.startRunning()
            q.asyncAfter(deadline:.now()+12) {
                if self.serial == token && self.session != nil { self.finish("Yeterli veri alınamadı. Sabit ışıkta tekrar deneyin.") }
            }
            return
        }
        finish("Bu yapılandırmalarda kamera matrisi desteklenmiyor.")
    }
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let d = device, session?.outputs.first === output else { return }
        if d.isAdjustingFocus { samples.removeAll(); return }
        guard let pixel = CMSampleBufferGetImageBuffer(sampleBuffer),
              let data = CMGetAttachment(sampleBuffer, key:kCMSampleBufferAttachmentKey_CameraIntrinsicMatrix, attachmentModeOut:nil) as? Data,
              data.count == MemoryLayout<simd_float3x3>.size else { return }
        let matrix = data.withUnsafeBytes { $0.loadUnaligned(as:simd_float3x3.self) }
        let w = CVPixelBufferGetWidth(pixel), h = CVPixelBufferGetHeight(pixel)
        let a = Reading(fx:matrix[0].x,fy:matrix[1].y,cx:matrix[2].x,cy:matrix[2].y,lensPosition:d.lensPosition)
        guard a.fx > 0, a.fy > 0, a.cx > 0, a.cy > 0, a.cx < Float(w), a.cy < Float(h),
              abs(matrix[2].z-1)<0.001 else { return }
        samples.append(a)
        guard samples.count == 20 else { return }
        func median(_ key: KeyPath<Reading,Float>) -> Float {
            let values = samples.map { $0[keyPath:key] }.sorted()
            return (values[9]+values[10])/2
        }
        let fx = median(\.fx), fy = median(\.fy), cx = median(\.cx), cy = median(\.cy)
        var info = utsname()
        uname(&info)
        let model = withUnsafeBytes(of: &info.machine) { String(decoding:$0.prefix(while: { $0 != 0 }), as:UTF8.self) }
        let result = Export(model:model,camera:d.localizedName,timestamp:ISO8601DateFormatter().string(from:Date()),
            width:w,height:h,zoom:Double(d.videoZoomFactor),cameraMatrix:[[fx,0,cx],[0,fy,cy],[0,0,1]],
            samples:samples,calibrated:false,clinicalUse:false,units:"px",distortionStatus:"unmeasured")
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("GA-"+UUID().uuidString+".json")
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted,.sortedKeys]
            try encoder.encode(result).write(to:file, options:.atomic)
            finish("\(model)   •   \(w) × \(h)\nfx  \(fx)     fy  \(fy)\ncx  \(cx)     cy  \(cy)",file)
        } catch { finish(error.localizedDescription) }
    }
}
@main struct GACamera: App {
    @StateObject var reader = Reader()
    var body: some Scene {
        WindowGroup {
            ScrollView {
                VStack(alignment:.leading,spacing:24) {
                    Text("G&A   /   DENTAL LAB").bold().foregroundStyle(.mint)
                    Text("Kamera verileri").font(.largeTitle.bold())
                    Text("İyi aydınlatılmış bir modele doğrultun. Telefonu tarama mesafesinde sabit tutun.")
                    Text(reader.message).font(.body.monospaced()).frame(maxWidth:.infinity,alignment:.leading).padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
                    if reader.busy { ProgressView() }
                    Button("Kamera verilerini oku") { reader.begin() }.buttonStyle(.borderedProminent).disabled(reader.busy)
                    if let file = reader.url { ShareLink(item:file) { Label("JSON paylaş",systemImage:"square.and.arrow.up") } }
                    Text("20 örnek • Lens bozulması ölçülmez. Bu okuma klinik kalibrasyon sağlamaz.").font(.footnote).foregroundStyle(.secondary)
                }.padding(24)
            }.tint(.teal).preferredColorScheme(.dark)
        }
    }
}
