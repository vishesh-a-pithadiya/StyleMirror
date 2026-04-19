import SwiftUI

struct ResultsView: View {
    let result: AnalysisResult
    /// When non-nil, shows a Done button that calls this closure (used when presented modally)
    var onDone: (() -> Void)? = nil
    @State private var activeTab: ResultTab = .face
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header with Done button (only shown when presented modally from camera)
            if let onDone {
                HStack {
                    Text("Your Results")
                        .font(.system(size: 18, weight: .semibold))
                    Spacer()
                    Button("Done") { onDone() }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(SM.Colors.accent)
                }
                .padding(.horizontal, SM.Spacing.lg)
                .padding(.vertical, SM.Spacing.md)
                .background(SM.Colors.background)
                .overlay(alignment: .bottom) { Divider() }
            }

            // Tab bar
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: SM.Spacing.xs) {
                    ForEach(ResultTab.allCases, id: \.self) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                activeTab = tab
                            }
                        } label: {
                            Text(tab.rawValue)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(activeTab == tab ? .white : SM.Colors.textSecondary)
                                .padding(.horizontal, SM.Spacing.md)
                                .padding(.vertical, SM.Spacing.sm + 2)
                                .background(activeTab == tab ? SM.Colors.accent : .clear)
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(.horizontal, SM.Spacing.md)
            }
            .padding(.vertical, SM.Spacing.sm)
            .background(SM.Colors.background)
            .overlay(alignment: .bottom) {
                Divider()
            }

            // Content
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: SM.Spacing.md) {
                    switch activeTab {
                    case .face:
                        FaceAndHairSection(result: result)
                    case .colors:
                        ColorPaletteSection(result: result)
                    case .hair:
                        HairSection(result: result)
                    case .clothing:
                        ClothingSection(result: result)
                    case .accessories:
                        AccessoriesSection(result: result)
                    }
                }
                .padding(SM.Spacing.lg)
                .padding(.bottom, SM.Spacing.xxl)
            }
        }
        .background(SM.Colors.background)
        .navigationTitle(onDone == nil ? "Your Results" : "")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Face & Hair

struct FaceAndHairSection: View {
    let result: AnalysisResult

    var body: some View {
        let t = result.facialTraits

        // Photos
        HStack(spacing: SM.Spacing.md) {
            if let uiImage = UIImage(data: result.facePhotoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: SM.Radius.lg))
            }
            if let bodyData = result.bodyPhotoData, let uiImage = UIImage(data: bodyData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: SM.Radius.lg))
            }
        }

        // ── Face Shape ───────────────────────────────────────
        SectionLabel(text: "FACE SHAPE")

        CardContainer {
            HStack(alignment: .top, spacing: SM.Spacing.md) {
                // Big shape badge
                ZStack {
                    RoundedRectangle(cornerRadius: SM.Radius.md)
                        .fill(SM.Colors.accent.opacity(0.12))
                        .frame(width: 64, height: 64)
                    Text(faceShapeEmoji(t.faceShape))
                        .font(.system(size: 32))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(t.faceShape.capitalized)
                        .font(.system(size: 22, weight: .bold))
                    if !t.dominantFeature.isEmpty {
                        Text("Standout feature: \(t.dominantFeature)")
                            .font(.system(size: 13))
                            .foregroundStyle(SM.Colors.textSecondary)
                    }
                }
            }

            if !t.faceShapeDetail.isEmpty {
                WhyBox(label: "Shape analysis:", text: t.faceShapeDetail)
            }

            if !t.facialThirds.isEmpty {
                TraitRow(label: "Facial thirds", value: t.facialThirds)
            }
        }

        // ── Facial Features grid ─────────────────────────────
        SectionLabel(text: "FACIAL FEATURES")

        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: SM.Spacing.sm) {
            TraitCell(label: "Skin Tone",   value: t.skinTone)
            TraitCell(label: "Undertone",   value: t.skinUndertone)
            TraitCell(label: "Eye Shape",   value: t.eyeShape)
            TraitCell(label: "Eye Color",   value: t.eyeColor)
            TraitCell(label: "Jawline",     value: t.jawline)
            TraitCell(label: "Cheekbones",  value: t.cheekbones)
            TraitCell(label: "Nose",        value: t.noseShape)
            TraitCell(label: "Lips",        value: t.lipShape)
            TraitCell(label: "Forehead",    value: t.foreheadSize)
        }

        // ── Hair Profile ─────────────────────────────────────
        SectionLabel(text: "HAIR PROFILE")

        CardContainer {
            // Curl pattern — hero row
            HStack(spacing: SM.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: SM.Radius.md)
                        .fill(SM.Colors.accent.opacity(0.12))
                        .frame(width: 52, height: 52)
                    Text(curlEmoji(t.hairCurlPattern))
                        .font(.system(size: 26))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("CURL PATTERN")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(SM.Colors.textTertiary)
                        .tracking(1)
                    Text(t.hairCurlPattern)
                        .font(.system(size: 16, weight: .semibold))
                }
            }

            Divider()

            // Hair stats grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: SM.Spacing.sm) {
                TraitCell(label: "Color",     value: t.hairColor)
                TraitCell(label: "Texture",   value: t.hairTexture)
                TraitCell(label: "Density",   value: t.hairDensity)
                TraitCell(label: "Volume",    value: t.hairVolume)
            }

            if !t.hairlineShape.isEmpty {
                TraitRow(label: "Hairline",        value: t.hairlineShape)
            }
            if !t.growthPattern.isEmpty && t.growthPattern.lowercased() != "none observed" {
                TraitRow(label: "Growth pattern",  value: t.growthPattern)
            }
        }

        // ── Body ─────────────────────────────────────────────
        if let body = result.bodyTraits {
            SectionLabel(text: "BODY ANALYSIS")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: SM.Spacing.sm) {
                TraitCell(label: "Body Type",  value: body.bodyType)
                TraitCell(label: "Shoulders",  value: body.shoulderWidth)
            }
            TraitCell(label: "Proportions", value: body.proportions)
        }
    }

    private func faceShapeEmoji(_ shape: String) -> String {
        switch shape.lowercased() {
        case "oval":     return "🥚"
        case "round":    return "🔵"
        case "square":   return "🟦"
        case "heart":    return "🩷"
        case "diamond":  return "💎"
        case "oblong", "rectangular", "rectangle": return "📏"
        case "triangle": return "🔻"
        default:         return "✨"
        }
    }

    private func curlEmoji(_ pattern: String) -> String {
        let p = pattern.lowercased()
        if p.hasPrefix("1") { return "➖" }
        if p.hasPrefix("2") { return "〰️" }
        if p.hasPrefix("3") { return "🌀" }
        if p.hasPrefix("4") { return "🔱" }
        return "💇"
    }
}

/// Single full-width key/value row (used inside cards)
struct TraitRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(SM.Colors.textSecondary)
                .frame(width: 120, alignment: .leading)
            Text(value.isEmpty ? "—" : value)
                .font(.system(size: 13))
                .foregroundStyle(SM.Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct TraitCell: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(SM.Colors.textTertiary)
                .textCase(.uppercase)
                .tracking(0.5)
            Text(value.capitalized)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(SM.Colors.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, SM.Spacing.sm + 2)
        .padding(.horizontal, SM.Spacing.md)
        .background(SM.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: SM.Radius.md)
                .stroke(SM.Colors.border, lineWidth: 1)
        )
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(SM.Colors.textTertiary)
            .tracking(1.5)
            .padding(.top, SM.Spacing.sm)
    }
}

// MARK: - Color Palette

struct ColorPaletteSection: View {
    let result: AnalysisResult

    var body: some View {
        if let palette = result.colorPalette {
            // Season badge
            CardContainer {
                HStack(spacing: SM.Spacing.sm) {
                    Image(systemName: "paintpalette.fill")
                        .foregroundStyle(SM.Colors.accent)
                        .font(.system(size: 20))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("YOUR COLOUR SEASON")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(SM.Colors.textTertiary)
                            .tracking(1.2)
                        Text(palette.season)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(SM.Colors.text)
                    }
                }
            }

            // Best colours
            SectionLabel(text: "WEAR THESE COLOURS")
            CardContainer {
                FlowLayout(spacing: SM.Spacing.sm) {
                    ForEach(palette.bestColors, id: \.self) { color in
                        ColorChip(name: color, style: .good)
                    }
                }
            }

            // Avoid colours
            SectionLabel(text: "COLOURS TO AVOID")
            CardContainer {
                FlowLayout(spacing: SM.Spacing.sm) {
                    ForEach(palette.avoidColors, id: \.self) { color in
                        ColorChip(name: color, style: .avoid)
                    }
                }
            }

            // Patterns
            SectionLabel(text: "PATTERN & PRINT TIPS")
            CardContainer {
                FlowLayout(spacing: SM.Spacing.sm) {
                    ForEach(palette.patternSuggestions, id: \.self) { pattern in
                        Text(pattern)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(SM.Colors.textSecondary)
                            .padding(.horizontal, SM.Spacing.md)
                            .padding(.vertical, SM.Spacing.xs + 2)
                            .background(SM.Colors.surfaceAlt)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(SM.Colors.border, lineWidth: 1))
                    }
                }
            }
        } else {
            ContentUnavailableView(
                "No Colour Analysis",
                systemImage: "paintpalette",
                description: Text("Re-scan to get your personal colour palette.")
            )
        }
    }
}

struct ColorChip: View {
    enum ChipStyle { case good, avoid }
    let name: String
    let style: ChipStyle

    var body: some View {
        HStack(spacing: SM.Spacing.xs) {
            Circle()
                .fill(swatchColor)
                .frame(width: 10, height: 10)
            Text(name)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(style == .good ? SM.Colors.text : SM.Colors.textSecondary)
        }
        .padding(.horizontal, SM.Spacing.sm + 2)
        .padding(.vertical, SM.Spacing.xs + 2)
        .background(style == .good ? SM.Colors.surfaceAlt : SM.Colors.background)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(style == .good ? SM.Colors.accent.opacity(0.4) : SM.Colors.border, lineWidth: 1))
    }

    /// Best-effort mapping from common colour names → SwiftUI Color.
    /// Falls back to a neutral swatch when the name isn't recognised.
    private var swatchColor: Color {
        let key = name.lowercased()
        let map: [String: Color] = [
            "red": .red, "crimson": .red, "scarlet": .red,
            "pink": .pink, "blush": Color(red: 1, green: 0.71, blue: 0.76), "rose": .pink,
            "orange": .orange, "coral": Color(red: 1, green: 0.5, blue: 0.31),
            "terracotta": Color(red: 0.8, green: 0.4, blue: 0.28),
            "yellow": .yellow, "gold": Color(red: 1, green: 0.84, blue: 0),
            "green": .green, "olive": Color(red: 0.5, green: 0.5, blue: 0),
            "sage": Color(red: 0.6, green: 0.73, blue: 0.56),
            "teal": .teal, "turquoise": Color(red: 0.25, green: 0.88, blue: 0.82),
            "blue": .blue, "navy": Color(red: 0, green: 0, blue: 0.5),
            "cobalt": Color(red: 0, green: 0.28, blue: 0.73),
            "indigo": .indigo, "purple": .purple, "lavender": Color(red: 0.71, green: 0.49, blue: 0.86),
            "brown": Color(red: 0.6, green: 0.4, blue: 0.2),
            "camel": Color(red: 0.76, green: 0.6, blue: 0.42),
            "tan": Color(red: 0.82, green: 0.71, blue: 0.55),
            "beige": Color(red: 0.96, green: 0.96, blue: 0.86),
            "ivory": Color(red: 1, green: 1, blue: 0.94),
            "cream": Color(red: 1, green: 0.99, blue: 0.82),
            "white": .white, "black": .black,
            "grey": .gray, "gray": .gray, "charcoal": Color(red: 0.21, green: 0.27, blue: 0.31),
            "silver": Color(red: 0.75, green: 0.75, blue: 0.75),
            "burgundy": Color(red: 0.5, green: 0, blue: 0.13),
            "wine": Color(red: 0.45, green: 0.07, blue: 0.13),
            "burnt orange": Color(red: 0.8, green: 0.33, blue: 0.0),
            "mustard": Color(red: 1, green: 0.86, blue: 0.35),
            "forest green": Color(red: 0.13, green: 0.55, blue: 0.13),
            "mint": Color(red: 0.6, green: 1, blue: 0.8),
            "peach": Color(red: 1, green: 0.8, blue: 0.64),
            "mauve": Color(red: 0.88, green: 0.69, blue: 0.69),
        ]
        for (k, v) in map where key.contains(k) { return v }
        return SM.Colors.accent.opacity(0.5)
    }
}

// MARK: - Hair

struct HairSection: View {
    let result: AnalysisResult

    var body: some View {
        SectionLabel(text: "RECOMMENDED HAIRCUTS")

        ForEach(result.haircuts) { cut in
            CardContainer {
                Text(cut.name)
                    .font(.system(size: 18, weight: .semibold))
                Text(cut.description)
                    .font(.subheadline)
                    .foregroundStyle(SM.Colors.textSecondary)

                WhyBox(label: "Why it works for you:", text: cut.whyItWorks)

                if let url = cut.imageSearchUrl {
                    LinkButton(text: "See Examples →", urlString: url)
                }

                if let links = cut.productLinks, !links.isEmpty {
                    ShopLinksRow(label: "Shop styling products:", links: links)
                }
            }
        }
    }
}

// MARK: - Clothing

struct ClothingSection: View {
    let result: AnalysisResult

    var body: some View {
        SectionLabel(text: "CLOTHING RECOMMENDATIONS")

        ForEach(result.clothing) { item in
            CardContainer {
                Text(item.category.uppercased())
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(SM.Colors.textTertiary)
                    .tracking(1)
                Text(item.item)
                    .font(.system(size: 18, weight: .semibold))
                Text(item.description)
                    .font(.subheadline)
                    .foregroundStyle(SM.Colors.textSecondary)

                // Colour swatches
                if let colors = item.colors, !colors.isEmpty {
                    VStack(alignment: .leading, spacing: SM.Spacing.xs) {
                        Text("BEST COLOURS")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(SM.Colors.textTertiary)
                            .tracking(1)
                        FlowLayout(spacing: SM.Spacing.xs) {
                            ForEach(colors, id: \.self) { color in
                                ColorChip(name: color, style: .good)
                            }
                        }
                    }
                }

                // Texture / fabric tags
                if let textures = item.textures, !textures.isEmpty {
                    VStack(alignment: .leading, spacing: SM.Spacing.xs) {
                        Text("FABRICS & TEXTURES")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(SM.Colors.textTertiary)
                            .tracking(1)
                        FlowLayout(spacing: SM.Spacing.xs) {
                            ForEach(textures, id: \.self) { texture in
                                HStack(spacing: 4) {
                                    Image(systemName: "square.fill")
                                        .font(.system(size: 8))
                                        .foregroundStyle(SM.Colors.accent.opacity(0.6))
                                    Text(texture)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(SM.Colors.textSecondary)
                                }
                                .padding(.horizontal, SM.Spacing.sm + 2)
                                .padding(.vertical, SM.Spacing.xs + 1)
                                .background(SM.Colors.surfaceAlt)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(SM.Colors.border, lineWidth: 1))
                            }
                        }
                    }
                }

                WhyBox(label: "Why it flatters you:", text: item.whyItWorks)

                if let url = item.imageSearchUrl {
                    LinkButton(text: "See Examples →", urlString: url)
                }

                if let links = item.productLinks, !links.isEmpty {
                    ShopLinksRow(label: "Shop now:", links: links)
                }
            }
        }
    }
}

// MARK: - Accessories

struct AccessoriesSection: View {
    let result: AnalysisResult

    var body: some View {
        SectionLabel(text: "ACCESSORY RECOMMENDATIONS")

        ForEach(result.accessories) { item in
            CardContainer {
                Text(item.item)
                    .font(.system(size: 18, weight: .semibold))
                Text(item.description)
                    .font(.subheadline)
                    .foregroundStyle(SM.Colors.textSecondary)

                WhyBox(label: "Why it complements you:", text: item.whyItWorks)

                if let url = item.imageSearchUrl {
                    LinkButton(text: "See Examples →", urlString: url)
                }

                if let links = item.productLinks, !links.isEmpty {
                    ShopLinksRow(label: "Shop now:", links: links)
                }
            }
        }
    }
}

// MARK: - Reusable Components

struct CardContainer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: SM.Spacing.sm) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SM.Spacing.lg)
        .background(SM.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: SM.Radius.lg)
                .stroke(SM.Colors.border, lineWidth: 1)
        )
    }
}

struct WhyBox: View {
    let label: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: SM.Spacing.xs) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(SM.Colors.textSecondary)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(SM.Colors.text)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SM.Spacing.md)
        .background(SM.Colors.surfaceAlt)
        .clipShape(RoundedRectangle(cornerRadius: SM.Radius.sm))
    }
}

struct LinkButton: View {
    let text: String
    let urlString: String

    var body: some View {
        Button {
            if let url = URL(string: urlString) {
                UIApplication.shared.open(url)
            }
        } label: {
            Text(text)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(SM.Colors.accent)
        }
    }
}

struct ShopLinksRow: View {
    let label: String
    let links: [ProductLink]

    var body: some View {
        VStack(alignment: .leading, spacing: SM.Spacing.sm) {
            Divider()
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(SM.Colors.textTertiary)
                .tracking(0.5)

            FlowLayout(spacing: SM.Spacing.sm) {
                ForEach(links) { link in
                    Button {
                        if let url = URL(string: link.searchUrl) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text(link.store)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(SM.Colors.accent)
                            .padding(.vertical, SM.Spacing.sm)
                            .padding(.horizontal, SM.Spacing.md)
                            .background(SM.Colors.surfaceAlt)
                            .clipShape(RoundedRectangle(cornerRadius: SM.Radius.sm))
                            .overlay(
                                RoundedRectangle(cornerRadius: SM.Radius.sm)
                                    .stroke(SM.Colors.border, lineWidth: 1)
                            )
                    }
                }
            }
        }
    }
}

// MARK: - FlowLayout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: .unspecified
            )
        }
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, origins: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var origins: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            origins.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            totalWidth = max(totalWidth, currentX - spacing)
            totalHeight = currentY + lineHeight
        }

        return (CGSize(width: totalWidth, height: totalHeight), origins)
    }
}
