import SwiftUI

struct ExerciseCheckRow: View {
    let name: String
    let isCompleted: Bool
    let isRecommended: Bool
    var color: Color = Theme.lavenderDeep
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(isCompleted ? color : Color.primary.opacity(0.2), lineWidth: 2)
                        .frame(width: 24, height: 24)
                    if isCompleted {
                        Circle().fill(color).frame(width: 24, height: 24)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }

                Text(name)
                    .font(.bloomBody)
                    .strikethrough(isCompleted, color: .secondary)
                    .foregroundStyle(isCompleted ? .secondary : .primary)

                Spacer()

                if isRecommended {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(color.opacity(0.7))
                }
            }
            .contentShape(Rectangle())
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}

struct ExerciseLibraryRow: View {
    let name: String
    let category: String
    let isFavorite: Bool
    let isRecommended: Bool
    let onFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.lavenderDeep.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: "figure.strengthtraining.functional")
                    .foregroundStyle(Theme.lavenderDeep)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name).font(.bloomBody)
                    if isRecommended {
                        Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(Theme.peach)
                    }
                }
                Text(category)
                    .font(.bloomCaption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: onFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(isFavorite ? Theme.blushDeep : .secondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}
