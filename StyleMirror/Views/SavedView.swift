import SwiftUI

struct SavedView: View {
    @EnvironmentObject var storage: StorageService
    @State private var resultToDelete: AnalysisResult?
    @State private var showDeleteAlert = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: SM.Spacing.md) {
                    Text("Saved Results")
                        .font(.system(size: 32, weight: .bold, design: .default))
                        .tracking(-0.5)
                        .padding(.bottom, SM.Spacing.sm)

                    if storage.results.isEmpty {
                        emptyState
                    } else {
                        ForEach(storage.results) { result in
                            NavigationLink(destination: ResultsView(result: result)) {
                                SavedResultCard(result: result) {
                                    resultToDelete = result
                                    showDeleteAlert = true
                                }
                            }
                            .buttonStyle(.plain)
                        }

                        Text("Swipe left or long press to delete")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(SM.Colors.textTertiary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, SM.Spacing.sm)
                    }
                }
                .padding(.horizontal, SM.Spacing.lg)
                .padding(.bottom, SM.Spacing.xxl)
            }
            .background(SM.Colors.background)
            .alert("Delete Analysis", isPresented: $showDeleteAlert) {
                Button("Cancel", role: .cancel) { resultToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let r = resultToDelete {
                        withAnimation {
                            storage.deleteResult(id: r.id)
                        }
                        resultToDelete = nil
                    }
                }
            } message: {
                Text("Are you sure you want to remove this result?")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: SM.Spacing.md) {
            Spacer().frame(height: 80)
            Image(systemName: "heart")
                .font(.system(size: 48))
                .foregroundStyle(SM.Colors.textTertiary)
            Text("No saved analyses yet")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(SM.Colors.textSecondary)
            Text("Your style analyses will appear here after you scan")
                .font(.subheadline)
                .foregroundStyle(SM.Colors.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct SavedResultCard: View {
    let result: AnalysisResult
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: SM.Spacing.md) {
            if let uiImage = UIImage(data: result.facePhotoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
            } else {
                RoundedRectangle(cornerRadius: SM.Radius.md)
                    .fill(SM.Colors.surfaceAlt)
                    .frame(width: 72, height: 72)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(result.facialTraits.faceShape.capitalized) face · \(result.facialTraits.hairCurlPattern.prefix(2)) hair")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(SM.Colors.text)

                Text("\(result.facialTraits.faceShape) face · \(result.facialTraits.skinTone)")
                    .font(.system(size: 13))
                    .foregroundStyle(SM.Colors.textSecondary)

                Text(result.createdAt, format: .dateTime.month(.wide).day().year())
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SM.Colors.textTertiary)
                    .padding(.bottom, SM.Spacing.xs)

                HStack(spacing: SM.Spacing.xs) {
                    TagPill("\(result.haircuts.count) haircuts")
                    TagPill("\(result.clothing.count) outfits")
                    TagPill("\(result.accessories.count) acc.")
                }
            }

            Spacer()

            Text("›")
                .font(.system(size: 24))
                .foregroundStyle(SM.Colors.textTertiary)
        }
        .padding(SM.Spacing.md)
        .background(SM.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: SM.Radius.lg)
                .stroke(SM.Colors.border, lineWidth: 1)
        )
        .contextMenu {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

struct TagPill: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(SM.Colors.textSecondary)
            .padding(.horizontal, SM.Spacing.sm)
            .padding(.vertical, 2)
            .background(SM.Colors.surfaceAlt)
            .clipShape(Capsule())
    }
}
