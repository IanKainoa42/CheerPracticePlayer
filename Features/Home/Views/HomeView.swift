import SwiftUI

struct HomeView: View {
    let session: PrototypeSession
    let library: MixLibraryStore
    let onSelectMix: (SavedMix) -> Void
    let onImportTapped: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                PPColors.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    StuntScopePromoBanner()
                    if library.mixes.isEmpty {
                        emptyState
                    } else {
                        libraryList
                    }
                }
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if !library.mixes.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: onImportTapped) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(PPColors.accentYellow)
                        }
                        .accessibilityLabel("Import Mix")
                    }
                }
            }
        }
    }

    // MARK: - StuntScope

    /// The StuntScope "free right now" promo. Its last day is 31 December 2026 on the device's clock;
    /// from 1 January 2027 the announcement stops showing by itself, so a build that is never updated
    /// does not keep saying it after the subscription starts.
    private enum StuntScopeFreePromo {
        static let end = DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: .current,
                                        year: 2027, month: 1, day: 1).date ?? .distantPast
        static var isActive: Bool { Date() < end }
    }

    /// Library stays the first tab, so this is what existing installs see.
    /// StuntScope 1.0 is free on the App Store for a limited time.
    private struct StuntScopePromoBanner: View {
        @AppStorage("dismissedStuntScopeFreePromo") private var dismissed = false
        @Environment(\.openURL) private var openURL

        private static let storeURL = URL(string: "https://apps.apple.com/app/id6823235453")!

        var body: some View {
            if !dismissed && StuntScopeFreePromo.isActive {
                HStack(alignment: .center, spacing: 8) {
                    Button { openURL(Self.storeURL) } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "video.badge.waveform")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(PPColors.background)
                                .frame(width: 40, height: 40)
                                .background(PPColors.accentYellow, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("StuntScope")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("Free right now")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(PPColors.accentYellow)
                                Text("Record a stunt or tumbling pass. The replay opens the moment you stop.")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.7))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("StuntScope, free right now. Opens the App Store.")

                    Button { dismissed = true } label: {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss StuntScope announcement")
                }
                .padding(12)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
        }
    }

    // MARK: - Library list

    private var libraryList: some View {
        List {
            if let activeID = session.mix?.id {
                Section {
                    ForEach(library.mixes) { saved in
                        Button {
                            onSelectMix(saved)
                        } label: {
                            MixLibraryRow(
                                savedMix: saved,
                                isActive: saved.mix.id == activeID
                            )
                        }
                        .buttonStyle(.borderless)
                    }
                    .onDelete(perform: deleteMixes)
                }
            } else {
                ForEach(library.mixes) { saved in
                    Button {
                        onSelectMix(saved)
                    } label: {
                        MixLibraryRow(savedMix: saved, isActive: false)
                    }
                    .buttonStyle(.borderless)
                }
                .onDelete(perform: deleteMixes)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    private func deleteMixes(at offsets: IndexSet) {
        for index in offsets {
            library.remove(id: library.mixes[index].id)
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "tray.full")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(PPColors.textTertiary)

            VStack(spacing: 8) {
                Text("No Saved Mixes")
                    .font(PPFonts.title(22))
                    .foregroundStyle(PPColors.textPrimary)

                Text("Import a mix and save it here for one-tap reuse.")
                    .font(PPFonts.body(14))
                    .foregroundStyle(PPColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Button(action: onImportTapped) {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 16, weight: .bold))
                    Text("IMPORT MIX")
                        .font(PPFonts.headline(15))
                        .tracking(1.2)
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Capsule().fill(PPColors.accentYellow))
            }
            .buttonStyle(.plain)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Row

private struct MixLibraryRow: View {
    let savedMix: SavedMix
    let isActive: Bool

    private var markedDuration: TimeInterval {
        savedMix.sections.reduce(0) { $0 + $1.duration }
    }

    private var coveragePercent: Int {
        guard savedMix.duration > 0 else { return 0 }
        return Int((markedDuration / savedMix.duration * 100).rounded())
    }

    private var addedString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: savedMix.dateAdded)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [PPColors.accentYellow, PPColors.accentOrange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)

                Image(systemName: "waveform")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.black)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(savedMix.displayName)
                        .font(PPFonts.headline(16))
                        .foregroundStyle(PPColors.textPrimary)
                        .lineLimit(1)

                    if isActive {
                        Text("ACTIVE")
                            .font(PPFonts.caption(9))
                            .tracking(1.0)
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(PPColors.accentYellow))
                    }
                }

                HStack(spacing: 10) {
                    Label(Formatters.clock(savedMix.duration), systemImage: "clock")
                    Label("\(savedMix.sectionCount) sections", systemImage: "scissors")
                    if savedMix.sectionCount > 0 {
                        Label("\(Formatters.clock(markedDuration)) marked", systemImage: "waveform")
                    }
                }
                .font(PPFonts.mono(11))
                .foregroundStyle(PPColors.textTertiary)

                HStack(spacing: 10) {
                    if !savedMix.blocks.isEmpty {
                        Label("\(Formatters.clock(savedMix.estimatedSessionDuration)) run", systemImage: "stopwatch")
                    }
                    if savedMix.sectionCount > 0 {
                        Text("\(coveragePercent)% covered")
                    }
                    Text("Added \(addedString)")
                }
                .font(PPFonts.caption(10))
                .foregroundStyle(PPColors.textTertiary.opacity(0.7))
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(PPColors.textTertiary)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}
