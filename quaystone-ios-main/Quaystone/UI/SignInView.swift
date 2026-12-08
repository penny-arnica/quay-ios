import SwiftUI

struct SignInView: View {
    @EnvironmentObject private var model: AppModel

    @State private var email = ""
    @State private var password = ""
    @State private var code = ""
    @State private var advanced = false
    @State private var server = ""
    @FocusState private var codeFocused: Bool

    var body: some View {
        let ui = model.signInUi
        ZStack {
            Brand.navy.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    QuaystoneMark().frame(width: 112, height: 112)
                    Text("Quaystone")
                        .font(.title)
                        .foregroundStyle(.white)
                    Text("Invoicing for growing businesses")
                        .font(.subheadline)
                        .foregroundStyle(Color(hex: 0x9FD8DE))

                    VStack(alignment: .leading, spacing: 12) {
                        if ui.challenge == nil {
                            credentialFields
                        } else {
                            codeFields
                        }

                        if let error = ui.error {
                            Text(error)
                                .font(.subheadline)
                                .foregroundStyle(Palette.error)
                                .accessibilityIdentifier("sign-in-error")
                        }

                        Button {
                            if ui.challenge == nil { submitCredentials() } else { submitCode() }
                        } label: {
                            if ui.busy {
                                ProgressView().tint(Palette.onPrimary)
                            } else {
                                Text(ui.challenge == nil ? "Sign in" : "Verify")
                            }
                        }
                        .buttonStyle(FilledButtonStyle())
                        .disabled(ui.busy)
                        .accessibilityIdentifier("sign-in-submit")

                        if ui.challenge == nil {
                            Button(advanced ? "Hide advanced" : "Advanced") {
                                withAnimation { advanced.toggle() }
                            }
                            .font(.subheadline.weight(.medium))
                            .tint(Palette.primary)
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("advanced-toggle")
                        } else {
                            Button("Use a different account") {
                                code = ""
                                model.cancelCode()
                            }
                            .font(.subheadline.weight(.medium))
                            .tint(Palette.primary)
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(20)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20))
                    .padding(.top, 24)
                }
                .padding(24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .onAppear {
            email = model.session.email
            server = model.session.baseUrl
        }
        .onChange(of: ui.challenge) { _, challenge in
            if challenge != nil {
                codeFocused = true
            }
        }
    }

    @ViewBuilder
    private var credentialFields: some View {
        Text("Sign in").font(.title2.weight(.semibold)).foregroundStyle(Palette.onSurface)
        TextField("Email", text: $email)
            .textFieldStyle(OutlinedFieldStyle())
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.next)
            .accessibilityIdentifier("email")
        SecureField("Password", text: $password)
            .textFieldStyle(OutlinedFieldStyle())
            .submitLabel(.done)
            .onSubmit(submitCredentials)
            .accessibilityIdentifier("password")
        if advanced {
            VStack(alignment: .leading, spacing: 4) {
                TextField("Server address", text: $server)
                    .textFieldStyle(OutlinedFieldStyle())
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .accessibilityIdentifier("server-address")
                Text("Default: \(AppInfo.defaultBaseUrl)")
                    .font(.caption)
                    .foregroundStyle(Palette.onSurfaceVariant)
                    .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var codeFields: some View {
        Text("Two-factor code").font(.title2.weight(.semibold)).foregroundStyle(Palette.onSurface)
        Text("Enter the 6-digit code from your authenticator app.")
            .font(.subheadline)
            .foregroundStyle(Palette.onSurfaceVariant)
        TextField("Code", text: $code)
            .textFieldStyle(OutlinedFieldStyle())
            .keyboardType(.numberPad)
            .focused($codeFocused)
            .onChange(of: code) { _, value in
                let digits = String(value.filter(\.isNumber).prefix(8))
                if digits != value {
                    code = digits
                }
            }
            .accessibilityIdentifier("code")
    }

    private func submitCredentials() {
        if !model.signInUi.busy && !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty {
            model.submitCredentials(email: email, password: password, baseUrl: server)
        }
    }

    private func submitCode() {
        if !model.signInUi.busy && !code.trimmingCharacters(in: .whitespaces).isEmpty {
            model.submitCode(code)
        }
    }
}

struct OutlinedFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .foregroundStyle(Palette.onSurface)
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.outline, lineWidth: 1))
    }
}
