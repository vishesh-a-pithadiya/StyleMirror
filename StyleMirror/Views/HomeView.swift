import SwiftUI

struct HomeView: View {
    @EnvironmentObject var storage: StorageService
    @State private var showCamera = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: SM.Spacing.xs) {
                    // Logo
                    HStack(spacing: 0) {
                        Text("Style")
                            .font(.system(size: 36, weight: .light))
                        Text("Mirror")
                            .font(.system(size: 36, weight: .bold))
                    }
                    .foregroundStyle(SM.Colors.text)

                    Text("Discover your style through AI-powered analysis")
                        .font(.subheadline)
                        .foregroundStyle(SM.Colors.textSecondary)
                        .padding(.bottom, SM.Spacing.lg)

                    // Scan Button
                    Button {
                        if storage.hasApiKey {
                            showCamera = true
                        }
                    } label: {
                        VStack(spacing: SM.Spacing.sm) {
                            Text("◎")
                                .font(.system(size: 48))
                            Text(storage.hasApiKey ? "Start Scan" : "Set Up API Key First")
                                .font(.system(size: 16, weight: .semibold))
                            Text(storage.hasApiKey
                                 ? "Take a photo to get personalized style recommendations"
                                 : "Add your free Gemini API key in Settings to begin")
                                .font(.system(size: 13))
                                .opacity(0.7)
                                .multilineTextAlignment(.center)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, SM.Spacing.xl)
                        .padding(.horizontal, SM.Spacing.lg)
                        .background(SM.Colors.accent)
                        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.lg))
                    }
                    .padding(.bottom, SM.Spacing.md)

                    // Feature Cards
                    HStack(spacing: SM.Spacing.sm) {
                        FeatureCard(icon: "✦", title: "Face Analysis", desc: "Shape, tone & features")
                        FeatureCard(icon: "◈", title: "Colour Season", desc: "Your personal palette")
                        FeatureCard(icon: "◇", title: "Style Guide", desc: "Hair, clothes & more")
                    }
                    .padding(.bottom, SM.Spacing.xl)

                    // Recent Results
                    if !storage.results.isEmpty {
                        Text("Recent Analyses")
                            .font(.system(size: 18, weight: .semibold))
                            .padding(.bottom, SM.Spacing.sm)

                        ForEach(storage.results.prefix(3)) { result in
                            NavigationLink(destination: ResultsView(result: result)) {
                                RecentResultRow(result: result)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, SM.Spacing.lg)
                .padding(.bottom, SM.Spacing.xxl)
            }
            .background(SM.Colors.background)
            .fullScreenCover(isPresented: $showCamera) {
                CameraCaptureView()
                    .environmentObject(storage)
            }
        }
    }
}

struct FeatureCard: View {
    let icon: String
    let title: String
    let desc: String

    var body: some View {
        VStack(spacing: SM.Spacing.xs) {
            Text(icon)
                .font(.system(size: 24))
            Text(title)
                .font(.system(size: 12, weight: .semibold))
            Text(desc)
                .font(.system(size: 10))
                .foregroundStyle(SM.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(SM.Spacing.md)
        .multilineTextAlignment(.center)
        .background(SM.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: SM.Radius.md)
                .stroke(SM.Colors.border, lineWidth: 1)
        )
    }
}

struct RecentResultRow: View {
    let result: AnalysisResult

    var body: some View {
        HStack(spacing: SM.Spacing.md) {
            if let uiImage = UIImage(data: result.facePhotoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: SM.Radius.sm))
            } else {
                RoundedRectangle(cornerRadius: SM.Radius.sm)
                    .fill(SM.Colors.surfaceAlt)
                    .frame(width: 48, height: 48)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(result.facialTraits.faceShape.capitalized) face · \(result.facialTraits.hairCurlPattern.prefix(2)) hair")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(SM.Colors.text)
                Text(result.createdAt, style: .date)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SM.Colors.textTertiary)
            }

            Spacer()

            Text("›")
                .font(.system(size: 24))
                .foregroundStyle(SM.Colors.textTertiary)
        }
        .padding(SM.Spacing.md)
        .background(SM.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: SM.Radius.md)
                .stroke(SM.Colors.border, lineWidth: 1)
        )
    }
}
