//
//  BoringHeader.swift
//  QuotaNotch
//

import SwiftUI

struct BoringHeader: View {
    @EnvironmentObject private var vm: BoringViewModel
    @ObservedObject private var coordinator = BoringViewCoordinator.shared

    var body: some View {
        HStack(spacing: 0) {
            Color.clear.frame(maxWidth: .infinity)

            Rectangle()
                .fill(
                    NSScreen.screen(withUUID: coordinator.selectedScreenUUID)?.safeAreaInsets.top ?? 0 > 0
                        ? .black
                        : .clear
                )
                .frame(width: vm.closedNotchSize.width)
                .mask { NotchShape() }

            Button {
                SettingsWindowController.shared.showWindow()
            } label: {
                Image(systemName: "gear")
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(.gray)
        .environmentObject(vm)
    }
}

#Preview {
    BoringHeader().environmentObject(BoringViewModel())
}
