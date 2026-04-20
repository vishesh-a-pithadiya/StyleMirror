import SwiftUI
import PhotosUI
import Photos

struct CameraCaptureView: View {
    @EnvironmentObject var storage: StorageService
    @Environment(\.dismiss) private var dismiss
    @State private var gender: Gender? = nil          // nil = not yet chosen
    @State private var faceImage: UIImage?
    @State private var bodyImage: UIImage?
    @State private var scanMode: ScanMode = .face
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var isAnalyzing = false
    @State private var retryCountdown: Int? = nil
    @State private var analysisError: String?
    @State private var showError = false
    @State private var completedResult: AnalysisResult?
    @State private var showResults = false
    @State private var step: CaptureStep = .capture

    enum CaptureStep {
        case capture, review
    }

    var body: some View {
        NavigationStack {
            Group {
                if gender == nil {
                    genderSelectView
                } else if isAnalyzing {
                    analyzingView
                } else if let result = completedResult, showResults {
                    ResultsView(result: result, onDone: { dismiss() })
                } else if step == .review, let currentImage = (scanMode == .face ? faceImage : bodyImage) {
                    reviewView(image: currentImage)
                } else {
                    captureView
                }
            }
            .background(SM.Colors.background)
        }
        .alert("Analysis Failed", isPresented: $showError) {
            Button("OK") { analysisError = nil }
        } message: {
            Text(analysisError ?? "Something went wrong.")
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPickerRepresentable(selectedImage: scanMode == .face ? $faceImage : $bodyImage)
                .ignoresSafeArea()
                .onDisappear {
                    if (scanMode == .face && faceImage != nil) || (scanMode == .body && bodyImage != nil) {
                        step = .review
                    }
                }
        }
        .sheet(isPresented: $showLibrary) {
            PhotoLibraryPickerRepresentable(selectedImage: scanMode == .face ? $faceImage : $bodyImage)
                .ignoresSafeArea()
                .onDisappear {
                    if (scanMode == .face && faceImage != nil) || (scanMode == .body && bodyImage != nil) {
                        step = .review
                    }
                }
        }
    }

    // MARK: - Gender Select View

    private var genderSelectView: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.title2)
                        .foregroundStyle(SM.Colors.text)
                }
                Spacer()
            }
            .padding(.horizontal, SM.Spacing.lg)
            .padding(.vertical, SM.Spacing.md)

            Spacer()

            VStack(spacing: SM.Spacing.lg) {
                Text("Who are we styling?")
                    .font(.system(size: 26, weight: .bold))
                    .multilineTextAlignment(.center)

                Text("This helps us recommend the right haircuts and wardrobe for you.")
                    .font(.subheadline)
                    .foregroundStyle(SM.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, SM.Spacing.lg)

                VStack(spacing: SM.Spacing.md) {
                    ForEach(Gender.allCases, id: \.self) { option in
                        Button {
                            gender = option
                        } label: {
                            HStack(spacing: SM.Spacing.md) {
                                Image(systemName: option.icon)
                                    .font(.system(size: 20))
                                    .frame(width: 28)
                                Text(option.rawValue)
                                    .font(.system(size: 17, weight: .semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(SM.Colors.textTertiary)
                            }
                            .foregroundStyle(SM.Colors.text)
                            .padding(SM.Spacing.lg)
                            .background(SM.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: SM.Radius.lg))
                            .overlay(
                                RoundedRectangle(cornerRadius: SM.Radius.lg)
                                    .stroke(SM.Colors.border, lineWidth: 1)
                            )
                        }
                    }
                }
                .padding(.horizontal, SM.Spacing.lg)
            }

            Spacer()
            Spacer()
        }
    }

    // MARK: - Capture View

    private var captureView: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button {
                    if scanMode == .body {
                        // Go back to face review
                        scanMode = .face
                        step = .review
                    } else {
                        // Go back to gender selection
                        gender = nil
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundStyle(SM.Colors.text)
                }
                Spacer()
                Text(scanMode == .face ? "Face Photo" : "Body Photo")
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
                Color.clear.frame(width: 28)
            }
            .padding(.horizontal, SM.Spacing.lg)
            .padding(.vertical, SM.Spacing.md)

            Spacer()

            // Guide
            VStack(spacing: SM.Spacing.lg) {
                Image(systemName: scanMode == .face ? "face.smiling" : "figure.stand")
                    .font(.system(size: 64))
                    .foregroundStyle(SM.Colors.textTertiary)

                Text(scanMode == .face
                     ? "Take a clear photo of your face"
                     : "Take a full body photo")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(SM.Colors.textSecondary)
            }

            Spacer()

            // Action Buttons
            VStack(spacing: SM.Spacing.md) {
                Button {
                    showCamera = true
                } label: {
                    HStack {
                        Image(systemName: "camera.fill")
                        Text("Take Photo")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, SM.Spacing.md)
                    .background(SM.Colors.accent)
                    .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
                }

                Button {
                    showLibrary = true
                } label: {
                    HStack {
                        Image(systemName: "photo.on.rectangle")
                        Text("Choose from Library")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(SM.Colors.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, SM.Spacing.md)
                    .background(SM.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
                    .overlay(
                        RoundedRectangle(cornerRadius: SM.Radius.md)
                            .stroke(SM.Colors.accent, lineWidth: 1.5)
                    )
                }
            }
            .padding(.horizontal, SM.Spacing.lg)
            .padding(.bottom, SM.Spacing.xxl)
        }
    }

    // MARK: - Review View

    private func reviewView(image: UIImage) -> some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button {
                    if scanMode == .face {
                        faceImage = nil
                    } else {
                        bodyImage = nil
                    }
                    step = .capture
                } label: {
                    Text("Retake")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(SM.Colors.accent)
                }
                Spacer()
                Text(scanMode == .face ? "Face Photo" : "Body Photo")
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
                Color.clear.frame(width: 60)
            }
            .padding(.horizontal, SM.Spacing.lg)
            .padding(.vertical, SM.Spacing.md)

            // Photo preview
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black)

            // Actions
            VStack(spacing: SM.Spacing.sm) {
                if scanMode == .face && bodyImage == nil {
                    Button {
                        scanMode = .body
                        step = .capture
                    } label: {
                        Text("+ Add Body Photo")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(SM.Colors.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, SM.Spacing.md)
                            .overlay(
                                RoundedRectangle(cornerRadius: SM.Radius.md)
                                    .stroke(SM.Colors.accent, lineWidth: 1.5)
                            )
                    }

                    Text("Optional — improves clothing recommendations")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(SM.Colors.textTertiary)
                }

                Button {
                    startAnalysis()
                } label: {
                    Text(scanMode == .body ? "Analyze Both Photos" : "Analyze Face Only")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, SM.Spacing.md)
                        .background(SM.Colors.accent)
                        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
                }
            }
            .padding(.horizontal, SM.Spacing.lg)
            .padding(.vertical, SM.Spacing.lg)
        }
    }

    // MARK: - Analyzing View

    private var analyzingView: some View {
        VStack(spacing: SM.Spacing.md) {
            if let seconds = retryCountdown {
                ZStack {
                    Circle()
                        .stroke(SM.Colors.border, lineWidth: 4)
                        .frame(width: 80, height: 80)
                    Text("\(seconds)")
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .foregroundStyle(SM.Colors.text)
                }
                Text("Rate limit reached")
                    .font(.system(size: 20, weight: .semibold))
                    .padding(.top, SM.Spacing.sm)
                Text("Auto-retrying in \(seconds) second\(seconds == 1 ? "" : "s")…")
                    .font(.subheadline)
                    .foregroundStyle(SM.Colors.textSecondary)
            } else {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(SM.Colors.text)
                Text("Analyzing your features...")
                    .font(.system(size: 24, weight: .semibold))
                    .padding(.top, SM.Spacing.md)
                Text("Generating personalised style recommendations")
                    .font(.subheadline)
                    .foregroundStyle(SM.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(SM.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Analysis

    private func startAnalysis() {
        guard let faceImage, let selectedGender = gender, !isAnalyzing else { return }
        isAnalyzing = true
        retryCountdown = nil

        GeminiService.shared.onRetryCountdown = { seconds in
            self.retryCountdown = seconds
        }

        Task {
            do {
                let response = try await GeminiService.shared.analyze(
                    apiKeys: storage.apiKeys,
                    gender: selectedGender,
                    faceImage: faceImage,
                    bodyImage: bodyImage
                )

                let result = AnalysisResult(
                    id: UUID().uuidString,
                    createdAt: Date(),
                    gender: selectedGender,
                    facialTraits: response.facialTraits,
                    bodyTraits: response.bodyTraits,
                    colorPalette: response.colorPalette,
                    haircuts: response.haircuts,
                    clothing: response.clothing,
                    accessories: response.accessories,
                    facePhotoData: faceImage.jpegData(compressionQuality: 0.7) ?? Data(),
                    bodyPhotoData: bodyImage?.jpegData(compressionQuality: 0.7)
                )

                await MainActor.run {
                    storage.saveResult(result)
                    completedResult = result
                    isAnalyzing = false
                    showResults = true
                }
            } catch {
                await MainActor.run {
                    isAnalyzing = false
                    retryCountdown = nil
                    GeminiService.shared.onRetryCountdown = nil
                    analysisError = error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

// MARK: - Camera Picker (UIImagePickerController)

struct CameraPickerRepresentable: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraDevice = .front
        picker.allowsEditing = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPickerRepresentable
        init(_ parent: CameraPickerRepresentable) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.selectedImage = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Photo Library Picker (PHPickerViewController)

struct PhotoLibraryPickerRepresentable: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.selectionLimit = 1
        config.filter = .images
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoLibraryPickerRepresentable
        init(_ parent: PhotoLibraryPickerRepresentable) { self.parent = parent }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            // If cancelled or nothing selected — dismiss immediately
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                parent.dismiss()
                return
            }
            // Load the image FIRST, then dismiss so that selectedImage is set
            // before the .onDisappear check in CameraCaptureView fires
            provider.loadObject(ofClass: UIImage.self) { [weak self] image, _ in
                DispatchQueue.main.async {
                    self?.parent.selectedImage = image as? UIImage
                    self?.parent.dismiss()
                }
            }
        }
    }
}
