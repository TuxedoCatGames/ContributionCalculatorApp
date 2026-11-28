//
//  AboutView.swift
//  ContributionCalculator
//
//  Created by Robert Keifer on 10/29/26.
//

import SwiftUI

enum AppInfo {
    static var displayName: String {
        if let displayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String,
           !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return displayName
        }
        if let bundleName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
           !bundleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return bundleName
        }
        return "401(k) Contribution Calculator"
    }
}

struct AboutView: View {
    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Version \(version) (\(build))"
    }
    
    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath))
                .resizable()
                .frame(width: 80, height: 80)
                .shadow(radius: 4, y: 2)
            
            VStack(spacing: 4) {
                Text(AppInfo.displayName)
                    .font(.headline)
                
                Text(appVersion)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Text("Copyright © 2026 Tuxedo Cat Games.\nAll rights reserved.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            Spacer()
        }
        .padding(24)
        .frame(width: 350, height: 250)
    }
}
