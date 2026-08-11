//
//  ContentView.swift
//  QuotaNotch
//

import Defaults
import SwiftUI

@MainActor
struct ContentView: View {
    @EnvironmentObject private var vm: BoringViewModel
    @ObservedObject private var coordinator = BoringViewCoordinator.shared
    @ObservedObject private var musicManager = MusicManager.shared

    @State private var hoverTask: Task<Void, Never>?
    @State private var isHovering = false
    @State private var haptics = false

    @Namespace private var albumArtNamespace

    private let animationSpring = Animation.interactiveSpring(
        response: 0.38,
        dampingFraction: 0.8,
        blendDuration: 0
    )

    private var currentNotchShape: NotchShape {
        NotchShape(
            topCornerRadius: vm.notchState == .open
                ? cornerRadiusInsets.opened.top
                : cornerRadiusInsets.closed.top,
            bottomCornerRadius: vm.notchState == .open
                ? cornerRadiusInsets.opened.bottom
                : cornerRadiusInsets.closed.bottom
        )
    }

    private var computedChinWidth: CGFloat {
        guard vm.notchState == .closed,
              hasMedia,
              !vm.hideOnClosed else {
            return vm.closedNotchSize.width
        }

        return vm.closedNotchSize.width
            + (2 * max(0, vm.effectiveClosedNotchHeight - 12) + 20)
    }

    private var hasMedia: Bool {
        musicManager.isPlaying || !musicManager.isPlayerIdle
    }

    private var topSafeAreaInset: CGFloat {
        vm.screenUUID
            .flatMap { NSScreen.screen(withUUID: $0) }?
            .safeAreaInsets.top ?? 0
    }

    var body: some View {
        VStack(spacing: 0) {
            notchLayout
                .frame(alignment: .top)
                .padding(
                    .horizontal,
                    vm.notchState == .open
                        ? cornerRadiusInsets.opened.top
                        : cornerRadiusInsets.closed.bottom
                )
                .padding([.horizontal, .bottom], vm.notchState == .open ? 12 : 0)
                .background(.black)
                .clipShape(currentNotchShape)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(.black)
                        .frame(height: 1)
                        .padding(.horizontal, currentNotchShapeTopRadius)
                }
                .shadow(
                    color: vm.notchState == .open || isHovering
                        ? .black.opacity(0.7)
                        : .clear,
                    radius: 6
                )
                .padding(.bottom, vm.effectiveClosedNotchHeight == 0 ? 10 : 0)
                .frame(height: vm.notchState == .open ? vm.notchSize.height : nil)
                .animation(
                    vm.notchState == .open
                        ? .spring(response: 0.42, dampingFraction: 0.8)
                        : .spring(response: 0.45, dampingFraction: 1),
                    value: vm.notchState
                )
                .contentShape(Rectangle())
                .onHover(perform: handleHover)
                .onTapGesture(perform: openNotch)
                .onAppear(perform: openForFirstLaunchIfNeeded)
                .onChange(of: vm.notchState) { _, newState in
                    if newState == .closed && isHovering {
                        isHovering = false
                    }
                }
                .sensoryFeedback(.alignment, trigger: haptics)
                .contextMenu {
                    Button("Settings") {
                        SettingsWindowController.shared.showWindow()
                    }
                    .keyboardShortcut(",", modifiers: .command)
                }

            if vm.chinHeight > 0 {
                Rectangle()
                    .fill(Color.black.opacity(0.01))
                    .frame(width: computedChinWidth, height: vm.chinHeight)
            }
        }
        .padding(.bottom, 8)
        .frame(maxWidth: windowSize.width, maxHeight: windowSize.height, alignment: .top)
        .offset(y: -topSafeAreaInset)
        .compositingGroup()
        .environmentObject(vm)
    }

    private var currentNotchShapeTopRadius: CGFloat {
        vm.notchState == .open ? cornerRadiusInsets.opened.top : cornerRadiusInsets.closed.top
    }

    @ViewBuilder
    private var notchLayout: some View {
        VStack(alignment: .leading) {
            if coordinator.firstLaunch {
                Spacer()
                HelloAnimation()
                    .frame(width: getClosedNotchSize().width, height: 80)
                    .padding(.top, 40)
                    .onAppear(perform: vm.closeHello)
                Spacer()
            } else if vm.notchState == .closed {
                if hasMedia && !vm.hideOnClosed {
                    musicLiveActivity
                } else {
                    Rectangle()
                        .fill(.clear)
                        .frame(
                            width: vm.closedNotchSize.width - 20,
                            height: vm.effectiveClosedNotchHeight
                        )
                }
            } else {
                BoringHeader()
                    .frame(height: max(24, vm.effectiveClosedNotchHeight))
            }

            if vm.notchState == .open {
                NotchHomeView(albumArtNamespace: albumArtNamespace)
                    .transition(
                        .scale(scale: 0.8, anchor: .top)
                            .combined(with: .opacity)
                            .animation(.smooth(duration: 0.35))
                    )
                    .allowsHitTesting(true)
            }
        }
    }

    private var musicLiveActivity: some View {
        HStack {
            Image(nsImage: musicManager.albumArt)
                .resizable()
                .scaledToFill()
                .clipShape(RoundedRectangle(cornerRadius: MusicPlayerImageSizes.cornerRadiusInset.closed))
                .matchedGeometryEffect(id: "albumArt", in: albumArtNamespace)
                .frame(
                    width: max(0, vm.effectiveClosedNotchHeight - 12),
                    height: max(0, vm.effectiveClosedNotchHeight - 12)
                )

            Rectangle()
                .fill(.black)
                .frame(width: vm.closedNotchSize.width - cornerRadiusInsets.closed.top)

            Rectangle()
                .fill(Color(nsColor: musicManager.avgColor).gradient)
                .frame(
                    width: max(0, vm.effectiveClosedNotchHeight - 12),
                    height: max(0, vm.effectiveClosedNotchHeight - 12)
                )
                .mask {
                    AudioSpectrumView(isPlaying: $musicManager.isPlaying)
                        .frame(width: 16, height: 12)
                }
        }
        .frame(height: vm.effectiveClosedNotchHeight)
    }

    private func openNotch() {
        withAnimation(animationSpring) {
            vm.open()
        }
    }

    private func openForFirstLaunchIfNeeded() {
        Task {
            try? await Task.sleep(for: .seconds(1))
            guard coordinator.firstLaunch else { return }
            openNotch()
        }
    }

    private func handleHover(_ hovering: Bool) {
        hoverTask?.cancel()

        if hovering {
            withAnimation(animationSpring) {
                isHovering = true
            }

            guard vm.notchState == .closed,
                  Defaults[.openNotchOnHover] else { return }

            haptics.toggle()
            hoverTask = Task {
                try? await Task.sleep(for: .seconds(Defaults[.minimumHoverDuration]))
                guard !Task.isCancelled, isHovering, vm.notchState == .closed else { return }
                openNotch()
            }
        } else {
            hoverTask = Task {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled else { return }

                withAnimation(animationSpring) {
                    isHovering = false
                }
                if vm.notchState == .open {
                    vm.close()
                }
            }
        }
    }
}

#Preview {
    let vm = BoringViewModel()
    vm.open()
    return ContentView()
        .environmentObject(vm)
        .frame(width: vm.notchSize.width, height: vm.notchSize.height)
}
