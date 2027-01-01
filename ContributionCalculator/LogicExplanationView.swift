//
//  LogicExplanationView.swift
//  ContributionCalculator
//
//  Created by Robert Keifer on 12/21/26.
//

import SwiftUI

struct LogicExplanationView: View {
    let row: PaycheckDetail
    let preTaxCap: Decimal
    let afterTaxCap: Decimal
    
    @Environment(\.dismiss) private var dismiss
    
    private var logicSummary: (title: String, summary: String, rule: String) {
        switch row.logic {
        case 0:
            return (
                title: "Logic 0 — Default Split Contributions",
                summary: "Neither cap is blocking this paycheck, and the desired pre-tax deferral does not push combined contributions over the pre-tax cap.",
                rule: "Applies your configured Pre-Tax % and Roth % directly to this week's earnings."
            )
        case 1:
            return (
                title: "Logic 1 — Combined Total Hits Pre-Tax Cap (Catch-Up Roth Active)",
                summary: "Combined contributions plus this week's desired total exceed the pre-tax cap while catch-up Roth room remains.",
                rule: "Switches to the Final Pre-Tax %, fills any remaining room until the combined total reaches the pre-tax cap, routes the overflow to catch-up Roth (up to the remaining catch-up cap), and returns any leftover back to pre-tax."
            )
        case 2:
            return (
                title: "Logic 2 — Catch-Up Cap Met (Pre-Tax Only)",
                summary: "Remaining catch-up Roth balance is $0, so no additional catch-up Roth allocation is made.",
                rule: "Uses the Final Pre-Tax %, sets Roth to $0, and caps pre-tax at the remaining pre-tax balance."
            )
        case 3:
            return (
                title: "Logic 3 — Catch-Up Roth Cap Hit / Remainder Routing",
                summary: "Fallback branch when catch-up Roth room is exhausted or constrained relative to the pre-tax cap check.",
                rule: "Uses the Final Pre-Tax %, caps pre-tax at the remaining pre-tax balance, and routes any excess into Roth."
            )
        default:
            return (
                title: "Logic \(row.logic) — Unclassified Branch",
                summary: "No matching branch description was recorded for this row.",
                rule: "Check calculateStrategy() to verify how this logic code was assigned."
            )
        }
    }
    
    private static let mmddyyyy: DateFormatter = {
        let df = DateFormatter()
        df.calendar = .current
        df.timeZone = .current
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "MM/dd/yyyy"
        return df
    }()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Calculation Logic for \(Self.mmddyyyy.string(from: row.weekDate))")
                        .font(.title2)
                        .bold()
                    Text(logicSummary.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Why This Branch Ran")
                    .font(.headline)
                Text(logicSummary.summary)
                Text(logicSummary.rule)
                    .foregroundStyle(.secondary)
            }
            
            GroupBox("Row Snapshot") {
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                    GridRow {
                        Text("Earnings:")
                        Text(formatCurrency(row.earnings))
                        Text("Total Contrib.:")
                        Text(formatCurrency(row.totalContribution))
                    }
                    GridRow {
                        Text("Pre-Tax:")
                        Text("\(formatCurrency(row.preTaxAmount)) (\(formatPct(row.preTaxPct)))")
                        Text("Cum. Pre-Tax:")
                        Text("\(formatCurrency(row.cumulativePreTax)) / \(formatCurrency(preTaxCap))")
                    }
                    GridRow {
                        Text("Roth:")
                        Text("\(formatCurrency(row.afterTaxAmount)) (\(formatPct(row.afterTaxPct)))")
                        Text("Cum. Roth:")
                        Text("\(formatCurrency(row.cumulativeAfterTax)) / \(formatCurrency(afterTaxCap))")
                    }
                    GridRow {
                        Text("Cum. Total:")
                        Text(formatCurrency(row.cumulativeTotal))
                        Text("Logic Code:")
                        Text("\(row.logic)")
                    }
                }
                .font(.body.monospacedDigit())
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(4)
            }
            
            Spacer()
        }
        .padding(24)
        .frame(width: 600, height: 400)
    }
    
    private func formatCurrency(_ value: Decimal) -> String {
        String(format: "$%.2f", NSDecimalNumber(decimal: value).doubleValue)
    }
    
    private func formatPct(_ value: Decimal) -> String {
        let pct = NSDecimalNumber(decimal: value * 100).intValue
        return "\(pct)%"
    }
}

