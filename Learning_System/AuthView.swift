//
//  AuthView.swift
//  Learning_System
//

import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    @State private var isSignUp = false
    @State private var displayName = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mode", selection: $isSignUp) {
                        Text("Sign In").tag(false)
                        Text("Sign Up").tag(true)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    if isSignUp {
                        SimpleInputField(title: "Display Name", text: $displayName)
                    }
                    SimpleInputField(title: "Email", text: $email, isEmail: true)
                    SimpleInputField(title: "Password", text: $password, isSecure: true)
                }

                if let error = authViewModel.errorMessage {
                    Section {
                        Text(error)
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }

                Section {
                    Button(isSignUp ? "Create Account" : "Sign In") {
                        if isSignUp {
                            authViewModel.signUp(email: email, password: password, displayName: displayName)
                        } else {
                            authViewModel.signIn(email: email, password: password)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(authViewModel.isLoading)
                }
            }
            .navigationTitle("Learning Blog")
        }
    }
}

private struct SimpleInputField: View {
    let title: String
    @Binding var text: String
    var isEmail = false
    var isSecure = false

    var body: some View {
        if isSecure {
            SecureField(title, text: $text)
        } else {
            TextField(title, text: $text)
                .keyboardType(isEmail ? .emailAddress : .default)
                .textInputAutocapitalization(isEmail ? .never : .words)
                .autocorrectionDisabled()
        }
    }
}

struct AuthView_Previews: PreviewProvider {
    static var previews: some View {
        AuthView()
            .environmentObject(AuthViewModel())
    }
}
