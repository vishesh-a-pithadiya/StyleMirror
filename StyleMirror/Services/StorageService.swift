import Foundation

@MainActor
class StorageService: ObservableObject {
    static let shared = StorageService()

    @Published var results: [AnalysisResult] = []
    @Published var apiKeys: [String] = []

    private let resultsKey = "stylemirror_results"
    private let apiKeysKey = "stylemirror_api_keys"
    private let defaults = UserDefaults.standard

    var hasApiKey: Bool { !apiKeys.isEmpty }
    // Primary key shown in settings (first key)
    var primaryApiKey: String { apiKeys.first ?? "" }

    private init() {
        loadApiKeys()
        loadResults()
    }

    // MARK: - API Keys

    func addApiKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !apiKeys.contains(trimmed) else { return }
        apiKeys.append(trimmed)
        persistApiKeys()
    }

    func removeApiKey(at index: Int) {
        guard apiKeys.indices.contains(index) else { return }
        apiKeys.remove(at: index)
        persistApiKeys()
    }

    func removeApiKey(_ key: String) {
        apiKeys.removeAll { $0 == key }
        persistApiKeys()
    }

    private func loadApiKeys() {
        // Migrate old single key if present
        if let old = defaults.string(forKey: "stylemirror_api_key"), !old.isEmpty {
            apiKeys = [old]
            defaults.removeObject(forKey: "stylemirror_api_key")
            persistApiKeys()
            return
        }
        apiKeys = defaults.stringArray(forKey: apiKeysKey) ?? []
    }

    private func persistApiKeys() {
        defaults.set(apiKeys, forKey: apiKeysKey)
    }

    // MARK: - Results

    func saveResult(_ result: AnalysisResult) {
        results.insert(result, at: 0)
        persistResults()
    }

    func deleteResult(id: String) {
        results.removeAll { $0.id == id }
        persistResults()
    }

    func getResult(id: String) -> AnalysisResult? {
        results.first { $0.id == id }
    }

    private func loadResults() {
        guard let data = defaults.data(forKey: resultsKey) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        results = (try? decoder.decode([AnalysisResult].self, from: data)) ?? []
    }

    private func persistResults() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(results) {
            defaults.set(data, forKey: resultsKey)
        }
    }
}
