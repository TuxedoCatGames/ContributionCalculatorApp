//
//  Extensions.swift
//  ContributionCalculator
//
//  Created by Robert Keifer on 11/2/26.
//

import Foundation

extension Decimal {
    /// Utility to round Decimal to 2 decimal places (currency rounding)
    func roundedToTwoDecimals(mode: NSDecimalNumber.RoundingMode = .plain) -> Decimal {
        var result = Decimal()
        var mutableSelf = self
        NSDecimalRound(&result, &mutableSelf, 2, mode)
        return result
    }
}
