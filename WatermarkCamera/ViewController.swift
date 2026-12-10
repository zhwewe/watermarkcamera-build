import UIKit
import AVFoundation
import Photos

final class ViewController: UIViewController, AVCapturePhotoCaptureDelegate {

    // MARK: - 相机
    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var videoInput: AVCaptureDeviceInput?
    private var currentPosition: AVCaptureDevice.Position = .back

    // MARK: - 水印数据
    private let locationService = LocationService()
    private var addressText = "定位中..."
    private var clockTimer: Timer?
    private var watermarkedImage: UIImage?

    private var projectName: String {
        get { UserDefaults.standard.string(forKey: "projectName") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "projectName") }
    }

    // MARK: - UI
    private let overlay = WatermarkOverlayView()
    private let previewContainer = UIView()
    private let topBar = UIView()
    private let projectLabel = UILabel()
    private let flipButton = UIButton(type: .system)
    private let shutterButton = UIButton(type: .custom)
    private let resultView = UIImageView()
    private let retakeButton = UIButton(type: .system)
    private let saveButton = UIButton(type: .system)
    private let hintLabel = UILabel()

    // MARK: - 生命周期
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupUI()
        setupCamera()

        projectLabel.text = "工程：\(projectName.isEmpty ? "点击设置" : projectName)"
        overlay.update(project: projectName, address: addressText)

        locationService.requestLocation { [weak self] text in
            guard let self = self else { return }
            self.addressText = text
            self.overlay.update(project: self.projectName, address: text)
        }

        clockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.overlay.update(project: self.projectName, address: self.addressText)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = previewContainer.bounds
    }

    // MARK: - 界面
    private func setupUI() {
        previewContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(previewContainer)
        NSLayoutConstraint.activate([
            previewContainer.topAnchor.constraint(equalTo: view.topAnchor),
            previewContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            previewContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            previewContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        overlay.translatesAutoresizingMaskIntoConstraints = false
        overlay.isUserInteractionEnabled = false
        previewContainer.addSubview(overlay)
        NSLayoutConstraint.activate([
            overlay.leadingAnchor.constraint(equalTo: previewContainer.leadingAnchor, constant: 16),
            overlay.trailingAnchor.constraint(equalTo: previewContainer.trailingAnchor, constant: -16),
            overlay.bottomAnchor.constraint(equalTo: previewContainer.bottomAnchor, constant: -150)
        ])

        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        view.addSubview(topBar)
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 50)
        ])

        projectLabel.translatesAutoresizingMaskIntoConstraints = false
        projectLabel.textColor = .white
        projectLabel.font = .systemFont(ofSize: 15, weight: .medium)
        projectLabel.isUserInteractionEnabled = true
        projectLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(editProjectName)))
        topBar.addSubview(projectLabel)
        NSLayoutConstraint.activate([
            projectLabel.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 16),
            projectLabel.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -70),
            projectLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor)
        ])

        flipButton.setTitle("翻转", for: .normal)
        flipButton.tintColor = .white
        flipButton.translatesAutoresizingMaskIntoConstraints = false
        flipButton.addTarget(self, action: #selector(flipCamera), for: .touchUpInside)
        topBar.addSubview(flipButton)
        NSLayoutConstraint.activate([
            flipButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -12),
            flipButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor)
        ])

        shutterButton.translatesAutoresizingMaskIntoConstraints = false
        shutterButton.backgroundColor = .white
        shutterButton.layer.cornerRadius = 35
        shutterButton.layer.borderWidth = 3
        shutterButton.layer.borderColor = UIColor.gray.cgColor
        shutterButton.addTarget(self, action: #selector(takePhoto), for: .touchUpInside)
        view.addSubview(shutterButton)
        NSLayoutConstraint.activate([
            shutterButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            shutterButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            shutterButton.widthAnchor.constraint(equalToConstant: 70),
            shutterButton.heightAnchor.constraint(equalToConstant: 70)
        ])

        hintLabel.text = "轻点顶部「工程」修改名称"
        hintLabel.textColor = .white
        hintLabel.font = .systemFont(ofSize: 12)
        hintLabel.textAlignment = .center
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintLabel)
        NSLayoutConstraint.activate([
            hintLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hintLabel.bottomAnchor.constraint(equalTo: shutterButton.topAnchor, constant: -16)
        ])

        resultView.translatesAutoresizingMaskIntoConstraints = false
        resultView.contentMode = .scaleAspectFit
        resultView.backgroundColor = .black
        resultView.isHidden = true
        view.addSubview(resultView)
        NSLayoutConstraint.activate([
            resultView.topAnchor.constraint(equalTo: view.topAnchor),
            resultView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            resultView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            resultView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        retakeButton.setTitle("重拍", for: .normal)
        retakeButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        retakeButton.translatesAutoresizingMaskIntoConstraints = false
        retakeButton.addTarget(self, action: #selector(retake), for: .touchUpInside)
        resultView.addSubview(retakeButton)
        NSLayoutConstraint.activate([
            retakeButton.leadingAnchor.constraint(equalTo: resultView.leadingAnchor, constant: 24),
            retakeButton.bottomAnchor.constraint(equalTo: resultView.safeAreaLayoutGuide.bottomAnchor, constant: -30)
        ])

        saveButton.setTitle("保存到相册", for: .normal)
        saveButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.addTarget(self, action: #selector(savePhoto), for: .touchUpInside)
        resultView.addSubview(saveButton)
        NSLayoutConstraint.activate([
            saveButton.trailingAnchor.constraint(equalTo: resultView.trailingAnchor, constant: -24),
            saveButton.bottomAnchor.constraint(equalTo: resultView.safeAreaLayoutGuide.bottomAnchor, constant: -30)
        ])
    }

    // MARK: - 相机
    private func setupCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted { self?.configureCamera() }
            }
        default:
            break
        }
    }

    private func configureCamera() {
        session.beginConfiguration()
        session.sessionPreset = .high
        if let device = cameraDevice(position: currentPosition),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
            videoInput = input
        }
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }
        session.commitConfiguration()

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = previewContainer.bounds
        previewContainer.layer.insertSublayer(layer, at: 0)
        previewLayer = layer

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    private func cameraDevice(position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: position
        ).devices.first
    }

    @objc private func flipCamera() {
        currentPosition = (currentPosition == .back) ? .front : .back
        session.beginConfiguration()
        if let input = videoInput { session.removeInput(input) }
        if let device = cameraDevice(position: currentPosition),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
            videoInput = input
        }
        session.commitConfiguration()
    }

    @objc private func takePhoto() {
        photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        let info = WatermarkInfo(projectName: projectName,
                                 address: addressText,
                                 date: Date())
        let rendered = WatermarkRenderer.renderedImage(from: image, info: info)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.watermarkedImage = rendered
            self.resultView.image = rendered
            self.resultView.isHidden = false
            self.session.stopRunning()
        }
    }

    @objc private func retake() {
        resultView.isHidden = true
        watermarkedImage = nil
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
        }
    }

    @objc private func savePhoto() {
        guard let image = watermarkedImage else { return }
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }) { [weak self] saved, error in
            DispatchQueue.main.async {
                let alert = UIAlertController(
                    title: saved ? "已保存到相册" : "保存失败",
                    message: error?.localizedDescription,
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "好", style: .default))
                self?.present(alert, animated: true)
            }
        }
    }

    @objc private func editProjectName() {
        let alert = UIAlertController(title: "工程名称",
                                      message: "输入工程名称，将显示在照片水印上",
                                      preferredStyle: .alert)
        alert.addTextField { [weak self] tf in
            tf.placeholder = "例如：XX小区改造项目"
            tf.text = self?.projectName
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "确定", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let name = alert.textFields?.first?.text ?? ""
            self.projectName = name
            self.projectLabel.text = "工程：\(name.isEmpty ? "点击设置" : name)"
            self.overlay.update(project: name, address: self.addressText)
        })
        present(alert, animated: true)
    }
}
