import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var storage: StorageService
    @State private var newKeyInput: String = ""
    @State private var showAddedAlert = false
    @State private var showDuplicateAlert = false
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: SM.Spacing.xl) {
                Text("Settings")
                    .font(.system(size: 32, weight: .bold))
                    .tracking(-0.5)

                // API Keys Section
                VStack(alignment: .leading, spacing: SM.Spacing.sm) {
                    Text("OpenRouter API Key")
                        .font(.system(size: 18, weight: .semibold))

                    Text("StyleMirror uses OpenRouter's free vision AI. Get a free API key — no credit card needed, 200 requests/day.")
                        .font(.subheadline)
                        .foregroundStyle(SM.Colors.textSecondary)
                        .lineSpacing(3)

                    Button {
                        if let url = URL(string: "https://openrouter.ai/keys") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Get Free OpenRouter Key →")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(SM.Colors.accent)
                            .padding(.vertical, SM.Spacing.sm + 2)
                            .padding(.horizontal, SM.Spacing.md)
                            .background(SM.Colors.surfaceAlt)
                            .clipShape(RoundedRectangle(cornerRadius: SM.Radius.sm))
                    }

                    // Existing keys list
                    if !storage.apiKeys.isEmpty {
                        VStack(spacing: SM.Spacing.xs) {
                            ForEach(Array(storage.apiKeys.enumerated()), id: \.offset) { index, key in
                                HStack(spacing: SM.Spacing.md) {
                                    Circle()
                                        .fill(SM.Colors.success)
                                        .frame(width: 8, height: 8)

                                    VStack(alignment: .leading, spacing: 1) {
                                        Text("Key \(index + 1)")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(SM.Colors.textTertiary)
                                        Text("…\(key.suffix(12))")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(SM.Colors.text)
                                    }

                                    Spacer()

                                    Button {
                                        withAnimation {
                                            storage.removeApiKey(at: index)
                                        }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 14))
                                            .foregroundStyle(SM.Colors.error)
                                    }
                                }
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
                    }

                    // Add new key
                    HStack(spacing: SM.Spacing.sm) {
                        SecureField("Paste new API key", text: $newKeyInput)
                            .textFieldStyle(.plain)
                            .padding(SM.Spacing.md)
                            .background(SM.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
                            .overlay(
                                RoundedRectangle(cornerRadius: SM.Radius.md)
                                    .stroke(SM.Colors.border, lineWidth: 1)
                            )
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .focused($isFieldFocused)

                        Button {
                            let trimmed = newKeyInput.trimmingCharacters(in: .whitespaces)
                            guard !trimmed.isEmpty else { return }
                            isFieldFocused = false
                            if storage.apiKeys.contains(trimmed) {
                                showDuplicateAlert = true
                            } else {
                                storage.addApiKey(trimmed)
                                newKeyInput = ""
                                showAddedAlert = true
                            }
                        } label: {
                            Text("Add")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.vertical, SM.Spacing.md)
                                .padding(.horizontal, SM.Spacing.lg)
                                .background(newKeyInput.trimmingCharacters(in: .whitespaces).isEmpty
                                            ? SM.Colors.accent.opacity(0.4)
                                            : SM.Colors.accent)
                                .clipShape(RoundedRectangle(cornerRadius: SM.Radius.md))
                        }
                        .disabled(newKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    if storage.apiKeys.isEmpty {
                        Text("No API keys configured. Add at least one to start scanning.")
                            .font(.system(size: 13))
                            .foregroundStyle(SM.Colors.error)
                    } else {
                        Text("\(storage.apiKeys.count) key\(storage.apiKeys.count == 1 ? "" : "s") configured — keys are tried in order, rotating on quota errors.")
                            .font(.system(size: 13))
                            .foregroundStyle(SM.Colors.textTertiary)
                            .lineSpacing(3)
                    }
                }

                // About Section
                VStack(alignment: .leading, spacing: SM.Spacing.sm) {
                    Text("About")
                        .font(.system(size: 18, weight: .semibold))
                    Text("StyleMirror analyzes your facial features and body type using AI to find celebrity matches and personalized style recommendations.")
                        .font(.subheadline)
                        .foregroundStyle(SM.Colors.textSecondary)
                        .lineSpacing(4)
                    Text("Your photos are sent to OpenRouter's API for analysis and are not stored on any server. All results are saved locally on your device.")
                        .font(.subheadline)
                        .foregroundStyle(SM.Colors.textSecondary)
                        .lineSpacing(4)
                }

                // Privacy Section
                VStack(alignment: .leading, spacing: SM.Spacing.sm) {
                    Text("Privacy")
                        .font(.system(size: 18, weight: .semibold))
                    VStack(alignment: .leading, spacing: SM.Spacing.sm) {
                        PrivacyRow("Photos are processed by OpenRouter AI and not stored remotely")
                        PrivacyRow("Your API keys are stored only on this device")
                        PrivacyRow("All analysis results are saved locally")
                        PrivacyRow("No account or personal data required")
                    }
                }
            }
            .padding(.horizontal, SM.Spacing.lg)
            .padding(.bottom, SM.Spacing.xxl)
        }
        .background(SM.Colors.background)
        .onTapGesture { isFieldFocused = false }
        .alert("Key Added", isPresented: $showAddedAlert) {
            Button("OK") {}
        } message: {
            Text("API key saved. StyleMirror will use this key and rotate to the next one if the quota is hit.")
        }
        .alert("Duplicate Key", isPresented: $showDuplicateAlert) {
            Button("OK") {}
        } message: {
            Text("This API key has already been added.")
        }
    }
}

struct PrivacyRow: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        HStack(alignment: .top, spacing: SM.Spacing.sm) {
            Text("•")
                .foregroundStyle(SM.Colors.textTertiary)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(SM.Colors.textSecondary)
                .lineSpacing(4)
        }
    }
}
