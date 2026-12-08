import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        AsyncContent(load: { try await model.fetch { try await $0.getProfile() } }) { profile in
            ProfileContent(profile: profile)
        }
        .background(Palette.background)
    }
}

private struct ProfileContent: View {
    @EnvironmentObject private var model: AppModel
    let profile: UserProfile

    var body: some View {
        let initials = profile.name.split(separator: " ").prefix(2).compactMap { $0.first.map { String($0).uppercased() } }.joined()
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text(initials)
                        .font(.title2)
                        .foregroundStyle(Brand.teal)
                        .frame(width: 72, height: 72)
                        .background(Brand.navy, in: Circle())
                    Text(profile.name).font(.title2.weight(.semibold)).foregroundStyle(Palette.onSurface)
                    Text(profile.email).font(.subheadline).foregroundStyle(Palette.onSurfaceVariant)
                }
                .padding(.vertical, 24)
                ListDivider()
                DetailRow(label: "Role", value: profile.role.prefix(1).uppercased() + profile.role.dropFirst())
                DetailRow(label: "Company ID", value: String(profile.companyId))
                DetailRow(label: "Server", value: model.session.baseUrl)
                DetailRow(label: "App version", value: AppInfo.versionName)
                Button {
                    model.signOut()
                } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                }
                .buttonStyle(OutlinedButtonStyle())
                .padding(16)
                .accessibilityIdentifier("sign-out")
            }
        }
    }
}
