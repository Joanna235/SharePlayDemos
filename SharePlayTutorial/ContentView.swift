//
//  ContentView.swift
//  SharePlayTutorial
//
//  Created by Joanna  Lin  on 2025-08-09.
//

import SwiftUI
import RealityKit
import RealityKitContent
import Combine
import GroupActivities
#if canImport(UIKit)
import UIKit
#endif

struct ContentView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack {
            RealityView { content in
                
                
                // Add initial RealityKit content
                if let scene = try? await Entity(named: "Scene", in: realityKitContentBundle) {
                    content.add(scene)
                }
            } update: { content in
                
                
                // Update when SwiftUI state changes
                if let scene = content.entities.first {
                    var t = scene.transform
                    let s: Float = viewModel.enlarged ? 1.4 : 1.0
                    t.scale = .init(repeating: s)
                    scene.transform = t
                }
            }
            .task { viewModel.registerGroupActivity() }
            .task { viewModel.configureGroupSession() }
            .animation(.easeInOut, value: viewModel.enlarged)

            VStack {
                Button(action: viewModel.toggleEnlarge) {
                    Text("Enlarge Sphere")
                }
                
                
                
                .buttonStyle(.bordered)
                .tint(viewModel.enlarged ? .green : .gray)

                Button(action: viewModel.toggleSharePlay,
                       label: { Text("SharePlay") })
                .buttonStyle(.bordered)
                .tint(viewModel.sharePlayEnabled ? .green : .gray)
            }
            .padding()
            #if os(visionOS)
            .glassBackgroundEffect()
            #endif
        }
    }
}

struct EnlargeMessage: Codable {
    let enlarged: Bool
}

class ContentViewModel: ObservableObject {
    @Published var enlarged = false

    @Published var sharePlayEnabled = false
    var sharePlaySession: GroupSession<PlayTogetherGroupActivity>?

    var tasks = Set<Task<Void, Never>>()
    var subscriptions: Set<AnyCancellable> = []
    var sharePlayMessenger: GroupSessionMessenger?

    func toggleSharePlay() {
        if !self.sharePlayEnabled {
            startSharePlay()
        } else {
            endSharePlay()
            
            
            
            }
    }

    func startSharePlay() {
        Task {
            let activity = PlayTogetherGroupActivity()
            switch await activity.prepareForActivation() {
            case .activationPreferred:
                do {
                    
                    
                    
                    _ = try await activity.activate()
                } catch {
                    print("SharePlay unable to activate the activity: \(error)")
                }
            case .activationDisabled:
                print("SharePlay group activity activation disabled")
            case .cancelled:
                print("SharePlay group activity activation cancelled")
            @unknown default:
                print("SharePlay group activity activation unknown case")
            }
        }
    }

    func endSharePlay() {
        self.sharePlaySession?.end()
    }

    func toggleEnlarge() {
        enlarged.toggle()
        sendEnlargeMessage(EnlargeMessage(enlarged: enlarged))
    }

    func sendEnlargeMessage(_ message: EnlargeMessage) {
        Task {
            do {
                try await sharePlayMessenger?.send(message)
            } catch {
                print("sendEnlargeMessage failed \(error)")
            }
        }
    }

    func registerGroupActivity() {
        #if canImport(UIKit)
        let itemProvider = NSItemProvider()
        itemProvider.registerGroupActivity(PlayTogetherGroupActivity())
        let configuration = UIActivityItemsConfiguration(itemProviders: [itemProvider])
        configuration.metadataProvider = { key in
            
            
            
            guard key == .linkPresentationMetadata else { return Void.self }
            return PlayTogetherGroupActivity().metadata
        }
        UIApplication.shared
            .connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?
            .windows
            .first?
            .rootViewController?
            .activityItemsConfiguration = configuration
        #endif
    }

    func configureGroupSession() {
        Task {
            for await session in PlayTogetherGroupActivity.sessions() {
                self.sharePlaySession = session

                // Create messenger BEFORE using it anywhere
                let messenger = GroupSessionMessenger(session: session)
                self.sharePlayMessenger = messenger

                // For late joining users
                session.$activeParticipants
                    .sink { [weak self] participants in
                        guard let self else { return }
                        // Send current state to everyone who (re)appears
                        Task {
                            do {
                                try await messenger.send(
                                    EnlargeMessage(enlarged: self.enlarged),
                                    to: .only(participants)
                                )
                            } catch {
                                print("Failed to send state to participants: \(error)")
                            }
                        }
                    }
                    .store(in: &self.subscriptions)

                // When the session ends
                session.$state
                    .sink { [weak self] state in
                        guard let self else { return }
                        if case .invalidated = state {
                            self.sharePlayMessenger = nil
                            self.tasks.forEach { $0.cancel() }
                            self.tasks = []
                            self.subscriptions = []
                            self.sharePlaySession = nil
                            self.sharePlayEnabled = false
                        }
                    }
                    .store(in: &self.subscriptions)

                self.tasks.insert(
                    Task { [weak self] in
                        guard let self else { return }
                        for await (message, _) in messenger.messages(of: EnlargeMessage.self) {
                            self.handle(message)
                        }
                    }
                )

                // Flip UI flag on main thread
                DispatchQueue.main.async {
                    self.sharePlayEnabled = true
                }

                session.join()
            }
        }
    }

    func handle(_ message: EnlargeMessage) {
       
        DispatchQueue.main.async {
            self.enlarged = message.enlarged
        }
    }
}

