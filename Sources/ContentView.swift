import SwiftUI
import UIKit

struct ContentView: View {
    var body: some View {
        TabView {
            BreatheView()
                .tabItem {
                    Label("Breathe", systemImage: "wind")
                }

            ReflexGameView()
                .tabItem {
                    Label("Reflex", systemImage: "bolt.circle.fill")
                }
        }
        .preferredColorScheme(.dark)
        .tint(.cyan)
    }
}

// MARK: - 1. Tactile Breathing Studio
struct BreatheView: View {
    enum Phase: String, CaseIterable {
        case inhale = "Inhale"
        case hold = "Hold"
        case exhale = "Exhale"

        var duration: TimeInterval {
            switch self {
            case .inhale, .hold, .exhale: return 4.0
            }
        }

        var targetScale: CGFloat {
            switch self {
            case .inhale: return 1.28
            case .hold: return 1.28
            case .exhale: return 0.78
            }
        }
    }

    @State private var isActive = false
    @State private var phase: Phase = .inhale
    @State private var secondsLeft: Int = 4
    @State private var completedCycles = 0
    @State private var ticker: Timer?

    private let haptics = UIImpactFeedbackGenerator(style: .soft)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.08, blue: 0.16), .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 32) {
                VStack(spacing: 6) {
                    Text("PULSEPAD")
                        .font(.caption.weight(.bold))
                        .tracking(4)
                        .foregroundStyle(.cyan.opacity(0.85))
                    Text("Cycles completed: \(completedCycles)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.cyan.opacity(0.55), .blue.opacity(0.15), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 150
                            )
                        )
                        .frame(width: 240, height: 240)
                        .scaleEffect(isActive ? phase.targetScale : 0.9)
                        .animation(.easeInOut(duration: phase.duration), value: phase)

                    Circle()
                        .strokeBorder(.cyan.opacity(0.6), lineWidth: 2)
                        .frame(width: 170, height: 170)
                        .scaleEffect(isActive ? phase.targetScale : 0.9)
                        .animation(.easeInOut(duration: phase.duration), value: phase)

                    VStack(spacing: 4) {
                        Text(isActive ? phase.rawValue : "Ready")
                            .font(.title2.weight(.semibold))
                        Text(isActive ? "\(secondsLeft)s" : "4-4-4 Pace")
                            .font(.system(.largeTitle, design: .monospaced).weight(.bold))
                            .foregroundStyle(.cyan)
                    }
                }
                .onTapGesture {
                    toggleSession()
                }

                HStack(spacing: 16) {
                    Button(action: toggleSession) {
                        Label(isActive ? "Pause" : "Start Session", systemImage: isActive ? "pause.fill" : "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)

                    Button(role: .destructive, action: resetSession) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.headline)
                            .padding(14)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, 28)
            }
        }
        .onDisappear {
            stopTicker()
        }
    }

    private func toggleSession() {
        haptics.impactOccurred()
        if isActive {
            stopTicker()
            isActive = false
        } else {
            isActive = true
            startTicker()
        }
    }

    private func resetSession() {
        stopTicker()
        isActive = false
        phase = .inhale
        secondsLeft = 4
        completedCycles = 0
    }

    private func startTicker() {
        stopTicker()
        ticker = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if secondsLeft > 1 {
                secondsLeft -= 1
            } else {
                advancePhase()
            }
        }
    }

    private func advancePhase() {
        haptics.impactOccurred()
        switch phase {
        case .inhale:
            phase = .hold
            secondsLeft = 4
        case .hold:
            phase = .exhale
            secondsLeft = 4
        case .exhale:
            completedCycles += 1
            phase = .inhale
            secondsLeft = 4
        }
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }
}

// MARK: - 2. Reflex Arcade Mini-Game
struct ReflexGameView: View {
    enum State {
        case idle, waiting, ready, tooEarly, result
    }

    @State private var gameState: State = .idle
    @State private var armedAt: Date?
    @State private var lastMs: Int?
    @State private var bestMs: Int?
    @State private var armWorkItem: DispatchWorkItem?

    private var padColor: Color {
        switch gameState {
        case .idle: return Color.indigo.opacity(0.45)
        case .waiting: return Color.orange.opacity(0.55)
        case .ready: return Color.green.opacity(0.75)
        case .tooEarly: return Color.red.opacity(0.65)
        case .result: return Color.cyan.opacity(0.45)
        }
    }

    private var headline: String {
        switch gameState {
        case .idle: return "Tap to Arm"
        case .waiting: return "Wait for Green..."
        case .ready: return "TAP NOW!"
        case .tooEarly: return "Too Early!"
        case .result: return "\(lastMs ?? 0) ms"
        }
    }

    private var subtitle: String {
        switch gameState {
        case .idle: return "Test your reaction speed"
        case .waiting: return "Do not tap yet"
        case .ready: return "Hit the pad as fast as you can"
        case .tooEarly: return "Tap to try again"
        case .result: return "Tap to play another round"
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("REFLEX LAB")
                        .font(.caption.weight(.bold))
                        .tracking(3)
                        .foregroundStyle(.cyan)
                    Text("Best: \(bestMs.map { "\($0) ms" } ?? "--")")
                        .font(.title3.weight(.semibold).monospacedDigit())
                }
                Spacer()
            }
            .padding(.horizontal, 24)

            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(padColor)
                .overlay(
                    VStack(spacing: 12) {
                        Text(headline)
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                        Text(subtitle)
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding()
                )
                .padding(.horizontal, 24)
                .frame(maxHeight: .infinity)
                .onTapGesture {
                    handleTap()
                }
                .animation(.easeOut(duration: 0.15), value: gameState)
        }
        .padding(.vertical, 20)
        .background(Color.black.ignoresSafeArea())
        .onDisappear {
            armWorkItem?.cancel()
        }
    }

    private func handleTap() {
        switch gameState {
        case .idle, .tooEarly, .result:
            armWorkItem?.cancel()
            gameState = .waiting
            let delay = Double.random(in: 1.2...3.4)
            let item = DispatchWorkItem {
                armedAt = Date()
                gameState = .ready
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            }
            armWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)

        case .waiting:
            armWorkItem?.cancel()
            gameState = .tooEarly
            UINotificationFeedbackGenerator().notificationOccurred(.error)

        case .ready:
            guard let start = armedAt else { return }
            let elapsed = Int(Date().timeIntervalSince(start) * 1000)
            lastMs = elapsed
            if let currentBest = bestMs {
                bestMs = min(currentBest, elapsed)
            } else {
                bestMs = elapsed
            }
            gameState = .result
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

#Preview {
    ContentView()
}
