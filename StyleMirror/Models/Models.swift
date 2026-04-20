import Foundation

struct FacialTraits: Codable {
    // ── Face shape ──────────────────────────────────────────────
    /// Single-word category: oval / round / square / heart / diamond / oblong / triangle
    let faceShape: String
    /// 2–3 sentence explanation of the shape, proportions observed, and what it means for styling
    let faceShapeDetail: String
    /// Facial thirds balance: hairline→brows / brows→nose-tip / nose-tip→chin (e.g. "balanced", "longer lower third")
    let facialThirds: String
    /// Most prominent facial feature (e.g. "strong jawline", "high cheekbones", "expressive eyes")
    let dominantFeature: String

    // ── Skin ────────────────────────────────────────────────────
    let skinTone: String
    /// warm / cool / neutral / olive
    let skinUndertone: String

    // ── Features ────────────────────────────────────────────────
    let eyeShape: String
    let eyeColor: String
    let noseShape: String
    let lipShape: String
    let jawline: String
    let cheekbones: String
    let foreheadSize: String

    // ── Hair ────────────────────────────────────────────────────
    let hairColor: String
    /// André Walker curl type: e.g. "1b – straight with slight body", "2c – wavy, thick S-waves",
    /// "3a – loose curls", "4b – tight z-pattern coils"
    let hairCurlPattern: String
    /// fine / medium / coarse
    let hairTexture: String
    /// sparse / medium / dense
    let hairDensity: String
    /// low / medium / high
    let hairVolume: String
    /// e.g. "rounded", "widow's peak", "M-shape", "straight", "receding at temples"
    let hairlineShape: String
    /// Any notable growth pattern: e.g. "strong crown cowlick", "grows forward at nape", "none observed"
    let growthPattern: String

    // ── Lenient decoder: missing fields fall back to "" ─────────
    private enum CodingKeys: String, CodingKey {
        case faceShape, faceShapeDetail, facialThirds, dominantFeature
        case skinTone, skinUndertone
        case eyeShape, eyeColor, noseShape, lipShape, jawline, cheekbones, foreheadSize
        case hairColor, hairCurlPattern, hairTexture, hairDensity, hairVolume
        case hairlineShape, growthPattern
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func str(_ key: CodingKeys) -> String {
            (try? c.decodeIfPresent(String.self, forKey: key)) ?? ""
        }
        faceShape        = str(.faceShape)
        faceShapeDetail  = str(.faceShapeDetail)
        facialThirds     = str(.facialThirds)
        dominantFeature  = str(.dominantFeature)
        skinTone         = str(.skinTone)
        skinUndertone    = str(.skinUndertone)
        eyeShape         = str(.eyeShape)
        eyeColor         = str(.eyeColor)
        noseShape        = str(.noseShape)
        lipShape         = str(.lipShape)
        jawline          = str(.jawline)
        cheekbones       = str(.cheekbones)
        foreheadSize     = str(.foreheadSize)
        hairColor        = str(.hairColor)
        hairCurlPattern  = str(.hairCurlPattern)
        hairTexture      = str(.hairTexture)
        hairDensity      = str(.hairDensity)
        hairVolume       = str(.hairVolume)
        hairlineShape    = str(.hairlineShape)
        growthPattern    = str(.growthPattern)
    }

    // Default memberwise init (used when constructing manually in tests / previews)
    init(faceShape: String = "", faceShapeDetail: String = "", facialThirds: String = "",
         dominantFeature: String = "", skinTone: String = "", skinUndertone: String = "",
         eyeShape: String = "", eyeColor: String = "", noseShape: String = "",
         lipShape: String = "", jawline: String = "", cheekbones: String = "",
         foreheadSize: String = "", hairColor: String = "", hairCurlPattern: String = "",
         hairTexture: String = "", hairDensity: String = "", hairVolume: String = "",
         hairlineShape: String = "", growthPattern: String = "") {
        self.faceShape = faceShape; self.faceShapeDetail = faceShapeDetail
        self.facialThirds = facialThirds; self.dominantFeature = dominantFeature
        self.skinTone = skinTone; self.skinUndertone = skinUndertone
        self.eyeShape = eyeShape; self.eyeColor = eyeColor
        self.noseShape = noseShape; self.lipShape = lipShape
        self.jawline = jawline; self.cheekbones = cheekbones
        self.foreheadSize = foreheadSize; self.hairColor = hairColor
        self.hairCurlPattern = hairCurlPattern; self.hairTexture = hairTexture
        self.hairDensity = hairDensity; self.hairVolume = hairVolume
        self.hairlineShape = hairlineShape; self.growthPattern = growthPattern
    }
}

struct BodyTraits: Codable {
    let bodyType: String
    let shoulderWidth: String
    let proportions: String
}

struct HaircutRecommendation: Codable, Identifiable {
    var id: String { name }
    let name: String
    let description: String
    let whyItWorks: String
    var imageSearchUrl: String?
    var productLinks: [ProductLink]?
}

struct ClothingRecommendation: Codable, Identifiable {
    var id: String { "\(category)-\(item)" }
    let category: String
    let item: String
    let description: String
    let whyItWorks: String
    /// Colors that look best for this piece (e.g. "terracotta", "sage green")
    var colors: [String]?
    /// Fabrics / textures recommended (e.g. "linen", "matte jersey")
    var textures: [String]?
    var imageSearchUrl: String?
    var productLinks: [ProductLink]?
}

/// Season-based personal color palette derived from skin tone + undertone + coloring
struct ColorPalette: Codable {
    /// e.g. "Warm Autumn", "Cool Summer", "Clear Spring"
    let season: String
    /// Best colours to wear (colour names)
    let bestColors: [String]
    /// Colours to avoid
    let avoidColors: [String]
    /// Pattern / print suggestions
    let patternSuggestions: [String]
}

struct AccessoryRecommendation: Codable, Identifiable {
    var id: String { item }
    let item: String
    let description: String
    let whyItWorks: String
    var imageSearchUrl: String?
    var productLinks: [ProductLink]?
}

struct ProductLink: Codable, Identifiable {
    var id: String { "\(store)-\(searchUrl)" }
    let store: String
    let searchUrl: String
}

struct AnalysisResult: Codable, Identifiable {
    let id: String
    let createdAt: Date
    let gender: Gender
    let facialTraits: FacialTraits
    let bodyTraits: BodyTraits?
    let colorPalette: ColorPalette?
    let haircuts: [HaircutRecommendation]
    let clothing: [ClothingRecommendation]
    let accessories: [AccessoryRecommendation]
    let facePhotoData: Data
    let bodyPhotoData: Data?
}

struct GeminiRawResponse: Codable {
    let facialTraits: FacialTraits
    let bodyTraits: BodyTraits?
    let colorPalette: ColorPalette?
    let haircuts: [HaircutRecommendation]
    let clothing: [ClothingRecommendation]
    let accessories: [AccessoryRecommendation]
}

enum ScanMode {
    case face, body
}

enum Gender: String, CaseIterable, Codable {
    case male        = "Male"
    case female      = "Female"
    case nonBinary   = "Non-binary"

    var icon: String {
        switch self {
        case .male:      return "person.crop.square"
        case .female:    return "person.crop.square.fill"
        case .nonBinary: return "person.crop.square.badge.plus"
        }
    }

    /// Term used in prompt context
    var promptLabel: String {
        switch self {
        case .male:      return "male"
        case .female:    return "female"
        case .nonBinary: return "non-binary"
        }
    }
}

enum AppTab {
    case home, saved, settings
}

enum ResultTab: String, CaseIterable {
    case face    = "Face & Hair"
    case colors  = "My Colors"
    case hair    = "Haircuts"
    case clothing = "Clothing"
    case accessories = "Accessories"
}
