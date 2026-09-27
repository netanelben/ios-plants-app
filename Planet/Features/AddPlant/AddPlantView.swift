import PhotosUI
import SwiftUI

struct AddPlantView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var languageStore: LanguageStore
    @EnvironmentObject private var householdStore: HouseholdStore
    @EnvironmentObject private var plantStore: PlantStore

    @State private var step: Step = .pick
    @State private var imageData: Data?
    @State private var previewImage: UIImage?
    @State private var identification: PlantIdentification?
    @State private var nickname = ""
    @State private var errorMessage: String?
    @State private var showCamera = false
    @State private var photoItem: PhotosPickerItem?
    @State private var identifyTask: Task<Void, Never>?

    private let gemini = GeminiPlantService()
    #if targetEnvironment(simulator)
    private let cameraAvailable = false
    #else
    private let cameraAvailable = UIImagePickerController.isSourceTypeAvailable(.camera)
    #endif

    enum Step {
        case pick, analyzing, confirm
    }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .pick:
                    pickSource
                case .analyzing:
                    AnalyzingPulse()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .confirm:
                    confirmForm
                }
            }
            .planetScreen()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        identifyTask?.cancel()
                        dismiss()
                    }
                    .foregroundStyle(Palette.inkMuted)
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker(imageData: $imageData)
                    .ignoresSafeArea()
            }
            .onChange(of: imageData) { _, data in
                guard let data else { return }
                previewImage = UIImage(data: data)
                startIdentification(with: data)
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    do {
                        guard let raw = try await item.loadTransferable(type: Data.self) else {
                            errorMessage = PlanetText.localized("That photo could not be read. Try another.")
                            return
                        }
                        imageData = ImageCompressor.jpeg(from: raw) ?? raw
                    } catch {
                        errorMessage = PlanetText.localized("That photo could not be read. Try another.")
                    }
                }
            }
            .onDisappear {
                identifyTask?.cancel()
            }
        }
        .tint(Palette.leaf)
    }

    private var title: LocalizedStringKey {
        switch step {
        case .pick: return "Add a plant"
        case .analyzing: return "Looking closely"
        case .confirm: return "Name this plant"
        }
    }

    private var pickSource: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "camera.macro")
                .font(.system(size: 48))
                .foregroundStyle(Palette.leaf)
            Text("Photograph a houseplant")
                .font(Typography.title)
                .multilineTextAlignment(.center)
            Text("A leaf and the whole plant in daylight works best.")
                .font(Typography.body)
                .foregroundStyle(Palette.inkMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            if let errorMessage {
                ErrorBanner(message: errorMessage)
                    .padding(.top, 8)
            }

            VStack(spacing: 12) {
                if cameraAvailable {
                    Button {
                        errorMessage = nil
                        showCamera = true
                    } label: {
                        Label("Take a photo", systemImage: "camera.fill")
                    }
                    .buttonStyle(PlanetPrimaryButtonStyle())
                }

                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle")
                        Text("Choose from library")
                    }
                    .font(Typography.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(Palette.leaf)
                    .background(Palette.surface, in: PlanetShape.card)
                    .overlay(PlanetShape.card.stroke(Palette.hairline, lineWidth: 1))
                    .contentShape(PlanetShape.card)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 12)

            Spacer()
        }
        .padding(ThemeMetrics.padding)
    }

    private var confirmForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PlantPhoto(image: previewImage)
                    .aspectRatio(4 / 5, contentMode: .fit)

                if let identification {
                    if !identification.identified {
                        ErrorBanner(message: PlanetText.localized("This plant could not be named. You can still save it with your own nickname."))
                    } else if !identification.isHouseplant {
                        Text("This may not be a typical houseplant. You can still keep it in your journal.")
                            .font(Typography.callout)
                            .foregroundStyle(Palette.inkMuted)
                    }

                    if identification.identified {
                        Text(identification.commonName)
                            .font(Typography.display)
                        if !identification.scientificName.isEmpty {
                            Text(identification.scientificName)
                                .font(Typography.body)
                                .italic()
                                .foregroundStyle(Palette.inkMuted)
                        }
                        if identification.confidence > 0 {
                            Text("About \(Int((identification.confidence * 100).rounded()))% match")
                                .font(Typography.caption)
                                .foregroundStyle(Palette.inkMuted)
                        }
                    }
                }

                if let errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Nickname")
                        .careLabelStyle()
                    TextField("Living room fern", text: $nickname)
                        .font(Typography.body)
                        .padding(14)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Palette.hairline, lineWidth: 1)
                        )
                }

                if let identification, identification.identified {
                    HStack(spacing: 12) {
                        WateringBadge(status: .upcoming, daysUntil: identification.wateringIntervalDays)
                        LightBadge(level: identification.lightLevel)
                        HumidityBadge(level: identification.humidityLevel)
                        if householdStore.hasHouseCat {
                            CatSafetyBadge(isSafe: !identification.toxicToPets)
                        }
                    }
                    CareCard(symbol: "drop", label: "Water", value: PlanetText.localized("Every \(identification.wateringIntervalDays) days"))
                    CareCard(symbol: "sun.max", label: "Light", value: identification.light)
                }

                WaterButton(title: "Save to journal") {
                    savePlant()
                }
                .padding(.top, 4)

                Button("Try another photo") {
                    resetToPick()
                }
                .buttonStyle(PlanetQuietButtonStyle())
                .padding(.bottom, 10)
            }
            .padding(ThemeMetrics.padding)
        }
        .scrollContentBackground(.hidden)
    }

    private func startIdentification(with data: Data) {
        identifyTask?.cancel()
        errorMessage = nil
        step = .analyzing
        identifyTask = Task {
            do {
                let result = try await gemini.identify(
                    imageJPEG: data,
                    languageCode: languageStore.language.rawValue
                )
                guard !Task.isCancelled else { return }
                identification = result
                if nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    nickname = result.commonName
                }
                step = .confirm
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                identification = .unidentified
                errorMessage = error.localizedDescription
                step = .confirm
            }
        }
    }

    private func savePlant() {
        guard let imageData else { return }
        let info = identification ?? .unidentified
        let plant = Plant(nickname: nickname, identification: info)
        do {
            try plantStore.add(plant, photoJPEG: imageData)
            dismiss()
        } catch {
            errorMessage = PlanetText.localized("The plant could not be saved. Try again.")
        }
    }

    private func resetToPick() {
        identifyTask?.cancel()
        imageData = nil
        previewImage = nil
        identification = nil
        nickname = ""
        errorMessage = nil
        photoItem = nil
        step = .pick
    }
}

#Preview {
    AddPlantView()
        .environmentObject(LanguageStore.shared)
        .environmentObject(HouseholdStore.shared)
        .environmentObject(PlantStore.shared)
}
