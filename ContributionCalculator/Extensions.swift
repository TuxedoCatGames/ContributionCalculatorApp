//
//  Extensions.swift
//  ContributionCalculator
//
//  Created by Robert Keifer on 11/2/26.
//

import Foundation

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

extension Decimal {
    /// Utility to round Decimal to 2 decimal places (currency rounding)
    func roundedToTwoDecimals(mode: NSDecimalNumber.RoundingMode = .plain) -> Decimal {
        var result = Decimal()
        var mutableSelf = self
        NSDecimalRound(&result, &mutableSelf, 2, mode)
        return result
    }
}
