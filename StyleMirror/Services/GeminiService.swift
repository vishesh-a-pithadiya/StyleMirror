import Foundation
import UIKit

class AIService {
    static let shared = AIService()

    // OpenRouter endpoints
    private let baseURL = "https://openrouter.ai/api/v1/chat/completions"
    private let modelsURL = "https://openrouter.ai/api/v1/models"
    // Cached list of working free vision models fetched at runtime
    private var resolvedModels: [String] = []
    // Models that returned 429 upstream this session — skip them first
    private var exhaustedModels: Set<String> = []
    // Hardcoded fallback — only used if the models fetch itself fails
    private let hardcodedFallbacks = [
        "meta-llama/llama-3.2-11b-vision-instruct:free",
        "qwen/qwen2-vl-72b-instruct:free",
        "google/gemini-2.0-flash-thinking-exp:free",
    ]
    private var callCount = 0

    var onRetryCountdown: ((Int?) -> Void)?

    private init() {}

    // MARK: - Image resize

    private func resizeImage(_ image: UIImage, maxDimension: CGFloat = 512) -> UIImage {
        let size = image.size
        let ratio = min(maxDimension / size.width, maxDimension / size.height)
        if ratio >= 1.0 { return image }
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
    }

    // MARK: - Public entry point

    // Fetch all free vision-capable models from OpenRouter and cache them
    private func fetchFreeVisionModels(apiKey: String) async -> [String] {
        guard let url = URL(string: modelsURL) else { return hardcodedFallbacks }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = json["data"] as? [[String: Any]] else {
            print("⚠️ [AIService] Could not fetch models list, using hardcoded fallbacks")
            return hardcodedFallbacks
        }

        // Filter for free models that support image input
        let freeVisionModels = models.compactMap { model -> String? in
            guard let id = model["id"] as? String,
                  id.hasSuffix(":free") else { return nil }
            // Check architecture supports image input
            if let arch = model["architecture"] as? [String: Any],
               let modalities = arch["input_modalities"] as? [String],
               modalities.contains("image") {
                return id
            }
            return nil
        }

        print("✅ [AIService] Found \(freeVisionModels.count) free vision models: \(freeVisionModels)")
        return freeVisionModels.isEmpty ? hardcodedFallbacks : freeVisionModels
    }

    func analyze(apiKeys: [String], gender: Gender, faceImage: UIImage, bodyImage: UIImage?) async throws -> GeminiRawResponse {
        guard !apiKeys.isEmpty else { throw AIError.invalidApiKey }

        // Fetch available models once using the first key
        if resolvedModels.isEmpty {
            resolvedModels = await fetchFreeVisionModels(apiKey: apiKeys[0])
        }

        for key in apiKeys {
            print("🔑 [AIService] Trying key ending in …\(key.suffix(6))")
            // Put working models first — exhausted ones go to the end
            let orderedModels = resolvedModels.sorted { a, _ in !exhaustedModels.contains(a) }
            for model in orderedModels {
                if exhaustedModels.contains(model) {
                    print("⏭️ [AIService] Skipping previously exhausted model: \(model)")
                }
                print("🤖 [AIService] Using model: \(model)")
                do {
                    return try await analyzeWithKey(apiKey: key, model: model, gender: gender, faceImage: faceImage, bodyImage: bodyImage)
                } catch AIError.modelNotFound {
                    print("⚠️ [AIService] Model \(model) not available, trying next model")
                    exhaustedModels.insert(model)
                    continue
                } catch AIError.rateLimitedWithDelay {
                    print("⚠️ [AIService] Model \(model) rate-limited upstream, trying next model")
                    exhaustedModels.insert(model)
                    continue
                } catch AIError.parseError {
                    // Bad/incomplete JSON from this model — try the next one instead of failing
                    print("⚠️ [AIService] Model \(model) returned unparseable JSON, trying next model")
                    continue
                } catch {
                    throw error
                }
            }
        }
        throw AIError.allKeysExhausted
    }

    // MARK: - Core request

    private func analyzeWithKey(apiKey: String, model: String, gender: Gender, faceImage: UIImage, bodyImage: UIImage?) async throws -> GeminiRawResponse {
        let resizedFace = resizeImage(faceImage)
        guard let faceData = resizedFace.jpegData(compressionQuality: 0.4) else {
            throw AIError.imageConversionFailed
        }
        let faceBase64 = faceData.base64EncodedString()
        let includeBody = bodyImage != nil

        // Build content array: text + image(s)
        var imageContents: [[String: Any]] = [
            ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(faceBase64)"]]
        ]

        if let bodyImage {
            let resizedBody = resizeImage(bodyImage)
            if let bodyData = resizedBody.jpegData(compressionQuality: 0.4) {
                let bodyBase64 = bodyData.base64EncodedString()
                imageContents.append(["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(bodyBase64)"]])
            }
        }

        let userContent: [[String: Any]] = [["type": "text", "text": buildPrompt(gender: gender, includeBody: includeBody)]] + imageContents

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "user", "content": userContent]
            ],
            "max_tokens": 2048,
            "temperature": 0.7
        ]

        guard let url = URL(string: baseURL) else { throw AIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("https://github.com/stylemirror", forHTTPHeaderField: "HTTP-Referer")
        request.setValue("StyleMirror", forHTTPHeaderField: "X-Title")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        callCount += 1
        print("📡 [AIService] Call #\(callCount) at \(Date()) — payload: \(request.httpBody?.count ?? 0) bytes")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else { throw AIError.networkError }

        print("📥 [AIService] HTTP \(httpResponse.statusCode)")

        if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
            throw AIError.invalidApiKey
        }

        if httpResponse.statusCode == 404 {
            let bodyText = String(data: data, encoding: .utf8) ?? ""
            print("⚠️ [AIService] 404 for model \(model): \(bodyText)")
            throw AIError.modelNotFound
        }

        if httpResponse.statusCode == 429 {
            let bodyText = String(data: data, encoding: .utf8) ?? ""
            print("❌ [AIService] 429: \(bodyText)")
            // Parse retry-after header first, fall back to 60s
            let retrySeconds: Int
            if let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After"),
               let parsed = Int(retryAfter) {
                retrySeconds = parsed
            } else {
                retrySeconds = 60
            }
            throw AIError.rateLimitedWithDelay(retrySeconds)
        }

        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown"
            print("❌ [AIService] HTTP \(httpResponse.statusCode): \(errorText)")
            throw AIError.apiError(httpResponse.statusCode, errorText)
        }

        // Parse OpenAI-compatible response
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let choices = json?["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let text = message["content"] as? String else {
            let raw = String(data: data, encoding: .utf8) ?? ""
            print("❌ [AIService] Unexpected response shape: \(raw)")
            throw AIError.noResponse
        }

        print("✅ [AIService] Got response (\(text.count) chars), extracting JSON")

        guard let jsonData = extractJSON(from: text) else {
            print("❌ [AIService] Could not locate JSON object in response:\n\(text.prefix(400))")
            throw AIError.parseError
        }

        do {
            var parsed = try JSONDecoder().decode(GeminiRawResponse.self, from: jsonData)
            parsed = addProductLinks(to: parsed)
            return parsed
        } catch {
            let preview = String(data: jsonData, encoding: .utf8)?.prefix(400) ?? "<binary>"
            print("❌ [AIService] Decode failed — \(error)\nJSON preview: \(preview)")
            throw AIError.parseError
        }
    }

    // MARK: - Prompt

    private func buildPrompt(gender: Gender, includeBody: Bool) -> String {
        let bodyNote = includeBody
            ? "Photo 1: face/head. Photo 2: full body."
            : "Photo: face only. Set bodyTraits to null."

        let bodyTemplate = includeBody
            ? "{\"bodyType\":\"\",\"shoulderWidth\":\"\",\"proportions\":\"\"}"
            : "null"

        // Gender-specific guidance injected into the prompt
        let genderContext: String
        switch gender {
        case .male:
            genderContext = """
            GENDER CONTEXT — this person identifies as MALE. Apply these rules:
            - Face shape: describe in masculine terms (e.g. strong jaw, angular features, brow ridge prominence).
            - Body types to use: athletic/inverted-triangle, rectangle/straight, oval/round, triangle/pear, trapezoid.
            - Haircuts: men's cuts ONLY — e.g. tapered fade, undercut, quiff, pompadour, crew cut, buzz cut, textured crop, side-part, slick-back, bro flow, French crop, Caesar cut. Never suggest women's cuts.
            - Clothing: menswear — suits, chinos, Oxford shirts, polos, denim jackets, bombers, selvedge jeans, loafers, Chelsea boots, etc.
            - Accessories: watches, leather belts, tie bars, bracelets, signet rings, caps, sunglasses suited to men.
            """
        case .female:
            genderContext = """
            GENDER CONTEXT — this person identifies as FEMALE. Apply these rules:
            - Face shape: describe in feminine terms (e.g. delicate jawline, soft cheekbones, brow arch).
            - Body types to use: hourglass, pear/triangle, apple/oval, rectangle/straight, inverted-triangle.
            - Haircuts: women's cuts ONLY — e.g. lob, bob, pixie, shag, curtain bangs, face-framing layers, beachy waves, blunt cut, wolf cut, bixie, french girl layers. Never suggest men's cuts.
            - Clothing: womenswear — wrap dresses, midi skirts, blazers, wide-leg trousers, blouses, slip dresses, co-ords, feminine knitwear, etc.
            - Accessories: necklaces, earrings, headbands, silk scarves, structured handbags, delicate rings, etc.
            """
        case .nonBinary:
            genderContext = """
            GENDER CONTEXT — this person identifies as NON-BINARY. Apply these rules:
            - Body types: use neutral terms — lean/ectomorph, athletic/mesomorph, fuller/endomorph.
            - Haircuts: gender-neutral cuts — e.g. textured crop, curtain bangs, shaggy lob, disconnected undercut, bixie, buzz with grown-out top, soft layers.
            - Clothing: gender-neutral pieces — oversized blazers, wide-leg trousers, longline shirts, unisex knitwear, straight-leg jeans, gender-fluid suiting, relaxed denim.
            - Accessories: chunky rings, layered necklaces, bucket hats, neutral-strap bags, bold sunglasses.
            """
        }

        return """
        You are an expert personal stylist, face-shape analyst, and trichologist. \(bodyNote)
        Return ONLY raw JSON — no markdown fences, no explanation, no preamble.

        \(genderContext)

        ANALYSIS RULES:
        1. FACE SHAPE — use the facial-thirds method and width-to-length ratio. Identify one of: oval, round, square, heart, diamond, oblong, triangle. Write a 2-sentence faceShapeDetail tailored to the gender context above.
        2. HAIR TYPING — André Walker system: 1a/1b/1c (straight), 2a/2b/2c (wavy), 3a/3b/3c (curly), 4a/4b/4c (coily). State code + label, e.g. "2b – medium waves with defined S-bends". Also assess density (sparse/medium/dense), texture (fine/medium/coarse), volume (low/medium/high), hairline shape, growth patterns.
        3. SKIN — tone, undertone (warm/cool/neutral/olive), eye colour.
        4. HAIRCUT RECOMMENDATIONS — use ONLY the cut styles listed in the gender context. Explain how each cut works with the face shape AND hair type.
        5. COLOUR SEASON — derive from undertone + eye + hair colour (e.g. "Warm Autumn", "Cool Summer").
        6. CLOTHING — recommend items not currently visible, from the gender-appropriate wardrobe described above. Include 3 flattering colours and 2 fabric textures per item.
        7. Be specific, positive, and actionable.

        JSON schema (fill every field):
        {"facialTraits":{"faceShape":"","faceShapeDetail":"","facialThirds":"","dominantFeature":"","skinTone":"","skinUndertone":"","eyeShape":"","eyeColor":"","noseShape":"","lipShape":"","jawline":"","cheekbones":"","foreheadSize":"","hairColor":"","hairCurlPattern":"","hairTexture":"","hairDensity":"","hairVolume":"","hairlineShape":"","growthPattern":""},"bodyTraits":\(bodyTemplate),"colorPalette":{"season":"","bestColors":["","","","",""],"avoidColors":["","",""],"patternSuggestions":["",""]},"haircuts":[{"name":"","description":"","whyItWorks":""},{"name":"","description":"","whyItWorks":""},{"name":"","description":"","whyItWorks":""}],"clothing":[{"category":"","item":"","description":"","whyItWorks":"","colors":["","",""],"textures":["",""]},{"category":"","item":"","description":"","whyItWorks":"","colors":["","",""],"textures":["",""]},{"category":"","item":"","description":"","whyItWorks":"","colors":["","",""],"textures":["",""]},{"category":"","item":"","description":"","whyItWorks":"","colors":["","",""],"textures":["",""]},{"category":"","item":"","description":"","whyItWorks":"","colors":["","",""],"textures":["",""]}],"accessories":[{"item":"","description":"","whyItWorks":""},{"item":"","description":"","whyItWorks":""},{"item":"","description":"","whyItWorks":""}]}
        """
    }

    // MARK: - JSON extraction

    /// Finds the outermost {...} object in the model's response, regardless of
    /// surrounding prose, markdown fences, or leading/trailing whitespace.
    private func extractJSON(from text: String) -> Data? {
        // 1. Strip common markdown fences first
        var s = text
        for fence in ["```json\n", "```json", "```\n", "```"] {
            s = s.replacingOccurrences(of: fence, with: "")
        }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)

        // 2. Walk the string to find the first '{' and its matching '}'
        guard let startIdx = s.firstIndex(of: "{") else { return nil }
        var depth = 0
        var endIdx: String.Index? = nil
        var inString = false
        var prev: Character = " "

        for i in s[startIdx...].indices {
            let ch = s[i]
            if ch == "\"" && prev != "\\" { inString.toggle() }
            if !inString {
                if ch == "{" { depth += 1 }
                else if ch == "}" {
                    depth -= 1
                    if depth == 0 { endIdx = i; break }
                }
            }
            prev = ch
        }

        guard let end = endIdx else { return nil }
        let jsonString = String(s[startIdx...end])
        return jsonString.data(using: .utf8)
    }

    // MARK: - Product links

    private func addProductLinks(to response: GeminiRawResponse) -> GeminiRawResponse {
        let haircuts = response.haircuts.map { cut -> HaircutRecommendation in
            var h = cut
            h.imageSearchUrl = "https://www.google.com/search?tbm=isch&q=\(encode(cut.name + " haircut"))"
            h.productLinks = [
                ProductLink(store: "Amazon", searchUrl: "https://www.amazon.com/s?k=\(encode(cut.name + " hair products"))"),
                ProductLink(store: "Ulta", searchUrl: "https://www.ulta.com/search?search=\(encode(cut.name))")
            ]
            return h
        }
        let clothing = response.clothing.map { item -> ClothingRecommendation in
            var c = item
            // Include first recommended colour in search for better visual results
            let colorHint = item.colors?.first.map { " \($0)" } ?? ""
            c.imageSearchUrl = "https://www.google.com/search?tbm=isch&q=\(encode(item.item + colorHint + " outfit fashion"))"
            c.productLinks = [
                ProductLink(store: "ASOS", searchUrl: "https://www.asos.com/search/?q=\(encode(item.item))"),
                ProductLink(store: "Nordstrom", searchUrl: "https://www.nordstrom.com/sr?keyword=\(encode(item.item))"),
                ProductLink(store: "Zara", searchUrl: "https://www.zara.com/us/en/search?searchTerm=\(encode(item.item))")
            ]
            return c
        }
        let accessories = response.accessories.map { acc -> AccessoryRecommendation in
            var a = acc
            a.imageSearchUrl = "https://www.google.com/search?tbm=isch&q=\(encode(acc.item + " accessory"))"
            a.productLinks = [
                ProductLink(store: "Amazon", searchUrl: "https://www.amazon.com/s?k=\(encode(acc.item))"),
                ProductLink(store: "Nordstrom", searchUrl: "https://www.nordstrom.com/sr?keyword=\(encode(acc.item))")
            ]
            return a
        }
        return GeminiRawResponse(
            facialTraits: response.facialTraits,
            bodyTraits: response.bodyTraits,
            colorPalette: response.colorPalette,
            haircuts: haircuts,
            clothing: clothing,
            accessories: accessories
        )
    }

    private func encode(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text
    }
}

// Keep GeminiService as a typealias so nothing else needs to change
typealias GeminiService = AIService

enum AIError: LocalizedError {
    case imageConversionFailed
    case invalidURL
    case networkError
    case invalidApiKey
    case modelNotFound
    case rateLimitedWithDelay(Int)
    case allKeysExhausted
    case apiError(Int, String)
    case noResponse
    case parseError

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed: return "Failed to process the image. Please try again."
        case .invalidURL: return "Invalid API configuration."
        case .networkError: return "Network error. Please check your connection."
        case .invalidApiKey: return "Invalid API key. Check your OpenRouter key in Settings."
        case .modelNotFound: return "AI model unavailable."
        case .rateLimitedWithDelay(let s): return "Rate limit hit — auto-retrying in \(s)s."
        case .allKeysExhausted: return "All available models failed. Please try again — a different model will be used."
        case .apiError(let code, _): return "API error (\(code)). Please try again."
        case .noResponse: return "No response from AI. Please try again."
        case .parseError: return "Failed to parse AI response. Please try again."
        }
    }
}

// Keep GeminiError as a typealias so CameraCaptureView compiles unchanged
typealias GeminiError = AIError
