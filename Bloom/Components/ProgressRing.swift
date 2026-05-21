import SwiftUI

struct ProgressRing: View {
    let progress: Double            // 0...1
    var lineWidth: CGFloat = 12
    var gradient: AngularGradient = AngularGradient(
        colors: [Theme.blushDeep, Theme.lavenderDeep, Theme.peach, Theme.blushDeep],
        center: .center
    )

    @State private var animatedProgress: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    gradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.8), value: animatedProgress)
        }
        .onAppear { animatedProgress = progress }
        .onChange(of: progress) { _, newValue in animatedProgress = newValue }
    }
}

struct ProgressRingWithLabel: View {
    let progress: Double
    let value: String
    let label: String
    var size: CGFloat = 110

    var body: some View {
        ProgressRing(progress: progress)
            .frame(width: size, height: size)
            .overlay {
                VStack(spacing: 2) {
                    Text(value)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text(label)
                        .font(.bloomCaption)
                        .foregroundStyle(.secondary)
                }
            }
    }
}

#Preview {
    HStack(spacing: 20) {
        ProgressRingWithLabel(progress: 0.6, value: "3/5", label: "Sessions")
        ProgressRingWithLabel(progress: 0.85, value: "85%", label: "Done")
    }
    .padding()
}
