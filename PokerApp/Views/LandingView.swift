//
//  LandingView.swift
//  PokerApp
//
//  Created by Yogesh Thambidurai on 9/30/25.
//

import SwiftUI

struct LandingView: View {
    @State private var username: String = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Spacer()
                
                // App Title
                VStack(spacing: 8) {
                    Text("Offline Poker")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text("Play poker anywhere, anytime")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Username Input Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Username")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    TextField("Enter your username", text: $username)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        #if os(iOS) || os(iPadOS)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        #endif
                        .font(.body)
                }
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Action Buttons
                VStack(spacing: 16) {
                    NavigationLink(destination: HostGameView(username: username.trimmingCharacters(in: .whitespacesAndNewlines))) {
                        HStack {
                            Image(systemName: "crown.fill")
                            Text("Host Game")
                        }
                        .font(.headline)
                        .foregroundColor(isUsernameValid ? .white : .gray)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(isUsernameValid ? Color.blue : Color.gray.opacity(0.3))
                        .cornerRadius(12)
                    }
                    .disabled(!isUsernameValid)
                    #if os(macOS)
                    .buttonStyle(.plain)
                    #endif
                    
                    NavigationLink(destination: JoinGameView(username: username.trimmingCharacters(in: .whitespacesAndNewlines))) {
                        HStack {
                            Image(systemName: "person.2.fill")
                            Text("Join Game")
                        }
                        .font(.headline)
                        .foregroundColor(isUsernameValid ? .blue : .gray)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isUsernameValid ? Color.blue : Color.gray, lineWidth: 2)
                        )
                    }
                    .disabled(!isUsernameValid)
                    #if os(macOS)
                    .buttonStyle(.plain)
                    #endif
                }
                .padding(.horizontal, 20)
                
                Spacer()
            }
            .padding()
            .navigationTitle("")
            #if os(iOS) || os(iPadOS)
            .navigationBarHidden(true)
            #endif
        }
        #if os(iOS)
        .navigationViewStyle(StackNavigationViewStyle())
        #endif
    }
    
    // MARK: - Computed Properties
    
    private var isUsernameValid: Bool {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedUsername.isEmpty && 
               trimmedUsername.count >= 2 && 
               trimmedUsername.count <= 20
    }
}

// MARK: - Placeholder Views
// JoinGameView moved to separate file

// MARK: - Preview

#Preview {
    LandingView()
}
