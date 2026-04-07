import SwiftUI

struct StandupView: View {
    @StateObject private var store = StandupStore()

    private var s: CGFloat { store.isFullscreen ? 2.0 : 1.5 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerView
            Divider().opacity(0.3).padding(.horizontal, 10 * s)

            if let day = store.currentDay {
                contentView(day)
            } else {
                emptyView
            }

            Divider().opacity(0.3).padding(.horizontal, 10 * s)
            footerView
        }
        .frame(width: store.isFullscreen ? nil : 420)
        .frame(maxWidth: store.isFullscreen ? .infinity : nil, maxHeight: store.isFullscreen ? .infinity : nil)
        .fixedSize(horizontal: !store.isFullscreen, vertical: !store.isFullscreen)
        .background(
            VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
        )
        .clipShape(RoundedRectangle(cornerRadius: store.isFullscreen ? 0 : 14, style: .continuous))
        .overlay(
            store.isFullscreen ? nil :
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.white.opacity(0.08), lineWidth: 0.5)
        )
        .padding(store.isFullscreen ? 0 : 1)
        .animation(.easeInOut(duration: 0.3), value: store.isFullscreen)
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            Image(systemName: "doc.text")
                .font(.system(size: 11 * s, weight: .medium))
                .foregroundStyle(.secondary)
            Text("Standup")
                .font(.system(size: 12 * s, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary.opacity(0.8))
            Spacer()

            Button(action: { store.navigateDay(offset: -1) }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 9 * s, weight: .semibold))
                    .foregroundStyle(store.canGoBack ? .secondary : .quaternary)
            }
            .buttonStyle(.plain)
            .disabled(!store.canGoBack)

            Text(store.displayDate)
                .font(.system(size: 10 * s, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .onTapGesture { store.goToToday() }

            Button(action: { store.navigateDay(offset: 1) }) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9 * s, weight: .semibold))
                    .foregroundStyle(store.canGoForward ? .secondary : .quaternary)
            }
            .buttonStyle(.plain)
            .disabled(!store.canGoForward)
        }
        .padding(.horizontal, 14 * s)
        .padding(.top, 12 * s)
        .padding(.bottom, 8 * s)
    }

    // MARK: - Content

    private func contentView(_ day: StandupDay) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                repoPills(day.repos)

                if !day.done.isEmpty {
                    sectionHeader("Done")
                    ForEach(Array(day.done.enumerated()), id: \.offset) { _, item in
                        bulletView(item)
                    }
                }

                if !day.inProgress.isEmpty {
                    sectionHeader("In Progress")
                    ForEach(Array(day.inProgress.enumerated()), id: \.offset) { _, item in
                        bulletView(item)
                    }
                }

                if !day.summaryEN.isEmpty {
                    Divider().opacity(0.2).padding(.horizontal, 4 * s).padding(.top, 8 * s)
                    VStack(alignment: .leading, spacing: 3 * s) {
                        Text(day.summaryEN)
                            .font(.system(size: 10 * s))
                            .foregroundStyle(.secondary)
                        if !day.summaryTR.isEmpty {
                            Text(day.summaryTR)
                                .font(.system(size: 10 * s))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.horizontal, 14 * s)
                    .padding(.top, 6 * s)
                    .padding(.bottom, 4 * s)
                }
            }
            .padding(.vertical, 6 * s)
            .frame(maxWidth: store.isFullscreen ? 700 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: store.isFullscreen ? .center : .leading)
        }
        .frame(maxHeight: store.isFullscreen ? .infinity : 400)
    }

    private func repoPills(_ repos: [String]) -> some View {
        HStack(spacing: 4 * s) {
            ForEach(repos, id: \.self) { repo in
                let short = repo
                    .replacingOccurrences(of: "cypher-", with: "")
                Text(short)
                    .font(.system(size: 8 * s, weight: .medium, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 6 * s)
                    .padding(.vertical, 2 * s)
                    .background(.quaternary.opacity(0.5))
                    .clipShape(Capsule())
            }
            Spacer()
        }
        .padding(.horizontal, 14 * s)
        .padding(.bottom, 4 * s)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10 * s, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14 * s)
            .padding(.top, 8 * s)
            .padding(.bottom, 2 * s)
    }

    private func bulletView(_ item: BulletItem) -> some View {
        VStack(alignment: .leading, spacing: 1 * s) {
            HStack(alignment: .top, spacing: 5 * s) {
                Text("\u{2022}")
                    .font(.system(size: 10 * s))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 0.5 * s)
                Text(item.text)
                    .font(.system(size: 10.5 * s))
                    .foregroundStyle(.primary.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !item.hashes.isEmpty {
                HStack(spacing: 4 * s) {
                    ForEach(item.hashes, id: \.self) { hash in
                        let short = String(hash.prefix(7))
                        Text(short)
                            .font(.system(size: 8 * s, weight: .regular, design: .monospaced))
                            .foregroundStyle(.quaternary)
                    }
                }
                .padding(.leading, 12 * s)
            }
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 2 * s)
    }

    // MARK: - Empty State

    private var emptyView: some View {
        VStack(spacing: 8 * s) {
            Text("No standup for \(store.displayDate)")
                .font(.system(size: 11 * s))
                .foregroundStyle(.tertiary)
            if store.isGenerating {
                ProgressView()
                    .scaleEffect(0.6 * s)
                    .frame(height: 16 * s)
            } else if store.canGenerate {
                Button(action: { store.generateStandup() }) {
                    HStack(spacing: 4 * s) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 10 * s))
                        Text("Generate")
                            .font(.system(size: 10 * s, weight: .medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 4 * s)
                    .background(.quaternary.opacity(0.5))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: store.isFullscreen ? .infinity : nil)
        .padding(.vertical, 24 * s)
    }

    // MARK: - Footer

    private var footerView: some View {
        HStack {
            Text(store.isFullscreen ? "" : "drag to move")
                .font(.system(size: 9 * s))
                .foregroundStyle(.quaternary)
            Spacer()
            Button(action: { store.goToToday(); store.refreshAvailableDates(); store.loadDate(store.currentDate) }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 9 * s))
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
            .help("Refresh")

            if store.isGenerating {
                ProgressView()
                    .scaleEffect(0.5 * s)
                    .frame(width: 12 * s, height: 12 * s)
            } else if store.canGenerate {
                Button(action: { store.generateStandup() }) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 9 * s))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("Generate standup")
            }

            Button(action: { store.toggleFullscreen() }) {
                Image(systemName: store.isFullscreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 9 * s))
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
            .help(store.isFullscreen ? "Exit fullscreen" : "Fullscreen")

            Button(action: { NSApp.terminate(nil) }) {
                Image(systemName: "xmark")
                    .font(.system(size: 9 * s))
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
            .help("Quit")
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 6 * s)
    }
}

// MARK: - Visual Effect

struct VisualEffectBlur: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = 14
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
