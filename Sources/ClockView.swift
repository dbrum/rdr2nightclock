import AppKit
import SwiftUI

final class ClockState: ObservableObject {
    @Published var now = Date()
    @Published var offset = UserDefaults.standard.double(forKey: "gameOffset")
    @Published var use24Hour = UserDefaults.standard.bool(forKey: "use24Hour")
    @Published var pinned = UserDefaults.standard.bool(forKey: "pinned")
    @Published var calibrated = UserDefaults.standard.bool(forKey: "calibrated")
    @Published var expanded = UserDefaults.standard.bool(forKey: "expanded")
    var clock: GameClock { GameClock(offset: offset) }
    var panelSize: NSSize { NSSize(width: 400, height: expanded ? 214 : 86) }
}

private struct WindowDragArea: NSViewRepresentable {
    final class DragView: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
    func makeNSView(context: Context) -> NSView { DragView() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct ClockView: View {
    @ObservedObject var state: ClockState
    var onPin: () -> Void = {}
    var onSettings: () -> Void = {}
    var onExpand: () -> Void = {}
    var onMatch: () -> Void = {}
    var onReset: () -> Void = {}

    private let cream = Color(red: 0.95, green: 0.92, blue: 0.87)
    private let muted = Color(red: 0.65, green: 0.66, blue: 0.61)
    private let gold = Color(red: 0.84, green: 0.75, blue: 0.57)
    private let background = Color(red: 0.09, green: 0.10, blue: 0.09)
    private let nightColor = Color(red: 0.30, green: 0.27, blue: 0.37)

    private var time: String {
        let digits = state.clock.digits(at: state.now, use24Hour: state.use24Hour)
        return state.use24Hour ? digits : digits + " " + state.clock.meridiem(at: state.now)
    }
    private var nextPhase: String { state.clock.isNight(at: state.now) ? "Day" : "Night" }
    private var nextIcon: String { state.clock.isNight(at: state.now) ? "sun.max" : "moon" }
    private var countdown: String {
        let seconds = state.clock.nextBoundary(at: state.now).seconds
        return seconds < 60 ? "in \(seconds) sec" : "in \(seconds / 60)m \(String(format: "%02d", seconds % 60))s"
    }

    var body: some View {
        Group {
            if state.expanded { expandedView } else { compactView }
        }
        .frame(width: state.panelSize.width, height: state.panelSize.height)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(red: 0.34, green: 0.36, blue: 0.32), lineWidth: 1))
        .environment(\.colorScheme, .dark)
    }

    private var compactView: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 0.77, green: 0.30, blue: 0.24))
                .frame(width: 3, height: 40)
                .overlay(WindowDragArea()).help("Drag to move")
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text("Current In Game Time").font(.system(size: 10, weight: .semibold)).tracking(1)
                    if state.calibrated {
                        Text("· MATCHED").font(.system(size: 8, weight: .semibold)).foregroundStyle(gold)
                    }
                }
                .foregroundStyle(muted)
                .overlay(WindowDragArea()).help("RDR2 Time of Day · Drag to move")
                Button(action: onExpand) { clockText(size: 30) }
                    .buttonStyle(.plain).help("Show day/night timeline")
                    .accessibilityLabel("Game time \(time). Expand clock")
            }
            Spacer(minLength: 4)
            Button(action: onExpand) {
                HStack(spacing: 14) {
                    VStack(alignment: .trailing, spacing: 5) {
                        Label(nextPhase, systemImage: nextIcon).font(.system(size: 11)).foregroundStyle(gold)
                        Text(countdown).font(.system(size: 11)).monospacedDigit().foregroundStyle(muted)
                    }
                    Image(systemName: "chevron.down").font(.system(size: 11)).foregroundStyle(muted)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).help("Expand clock").accessibilityLabel("Expand clock. \(nextPhase) \(countdown) real time")
        }.padding(.horizontal, 18)
    }

    private var expandedView: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Current In Game Time").font(.system(size: 9, weight: .semibold)).tracking(1).foregroundStyle(muted)
                        .overlay(WindowDragArea()).help("RDR2 Time of Day · Drag to move")
                    Button(action: onExpand) { clockText(size: 32) }
                        .buttonStyle(.plain).help("Collapse clock").accessibilityLabel("Game time \(time). Collapse clock")
                }
                WindowDragArea().frame(maxWidth: .infinity, minHeight: 32).help("Drag to move")
                control(state.pinned ? "Unpin from top" : "Keep on top", image: state.pinned ? "pin.fill" : "pin", action: onPin)
                    .foregroundStyle(state.pinned ? gold : muted)
                control("Clock settings", image: "slider.horizontal.3", action: onSettings).foregroundStyle(muted)
                control("Collapse clock", image: "chevron.up", action: onExpand).foregroundStyle(muted)
            }
            HStack {
                Text("\(state.clock.nextBoundary(at: state.now).label) · \(nextPhase) begins")
                    .font(.system(size: 12)).foregroundStyle(cream.opacity(0.8))
                Spacer()
                let seconds = state.clock.nextBoundary(at: state.now).seconds
                Text("Countdown to \(nextPhase.lowercased()) · " + String(format: "%02d:%02d", seconds / 60, seconds % 60))
                    .font(.system(size: 11, design: .monospaced)).foregroundStyle(gold)
            }
            timeline
            HStack(spacing: 5) {
                Text(state.calibrated ? "Matched to your session" : "Community clock")
                    .font(.system(size: 10)).foregroundStyle(state.calibrated ? gold : muted)
                if state.calibrated {
                    Button("Reset", action: onReset).buttonStyle(.plain)
                        .font(.system(size: 10, weight: .medium)).foregroundStyle(cream)
                        .help("Reset to community time")
                }
                Spacer(minLength: 3)
                Button("Match my game →", action: onMatch).buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(gold)
            }
        }.padding(18)
    }

    private var timeline: some View {
        VStack(spacing: 9) {
            GeometryReader { geometry in
                let width = geometry.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.46, green: 0.47, blue: 0.39))
                    HStack(spacing: 0) {
                        nightColor.frame(width: width * 5 / 24)
                        Color.clear
                        nightColor.frame(width: width * 2 / 24)
                    }.clipShape(Capsule())
                    RoundedRectangle(cornerRadius: 1)
                        .fill(gold).frame(width: 3, height: 13)
                        .offset(x: min(width - 3, max(0, width * state.clock.seconds(at: state.now) / GameClock.day - 1.5)))
                }
            }.frame(height: 7)
            HStack {
                ForEach(["00", "06", "12", "18", "24"], id: \.self) { label in
                    Text(label)
                    if label != "24" { Spacer() }
                }
            }.font(.system(size: 9, design: .monospaced)).foregroundStyle(muted)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("24-hour timeline. Night from 22:00 to 05:00. Current game time \(time).")
    }

    private func clockText(size: CGFloat) -> some View {
        Text(time).font(.system(size: size, weight: .medium)).monospacedDigit()
            .tracking(-0.7).foregroundStyle(cream).fixedSize().contentTransition(.identity)
    }

    private func control(_ label: String, image: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: image).font(.system(size: 12)).frame(width: 24, height: 28).contentShape(Rectangle())
        }.buttonStyle(.plain).help(label).accessibilityLabel(label)
    }
}
