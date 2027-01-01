//
//  InstructionsView.swift
//  ContributionCalculator
//
//  Created by Robert Keifer on 12/21/26.
//

import SwiftUI

struct InstructionsView: View {
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("How to Use the Calculator")
                        .font(.title2)
                        .bold()
                }
                Spacer()
                Button("Close") {
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
            }
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    InstructionRow(title: "1. Enter Values & Calculate", detail: "Fill in your regular earnings, cap limits, employer match and raise percentages, week raise goes into effect, and target contribution percentages in the sidebar. Click **Calculate Strategy** to view the paycheck breakdown. Click a row for an explanation of the logic used to calculate that row.")
                    
                    InstructionRow(title: "2. Mid-Year Reassessment", detail: "Use **YTD Pre-Tax/Roth** and **Starting Week** if you started mid-year or already made prior contributions, allowing the app to accurately reassess remaining contributions.")
                    
                    InstructionRow(title: "3. Green (Cumulative Caps)", detail: "Highlighted green cumulative pre-tax/Roth amounts indicate that an annual IRS contribution cap has been successfully reached. Cumulative total highlighted green indicates that the total combined contribution has reached the pre-tax cap, causing a system switch to Roth only contributions until the catch-up Roth cap is met.")
                    
                    InstructionRow(title: "4. Red (Employer Match Warnings)", detail: "Highlighted red total contributions warn you that your contribution for that specific paycheck fell below the full employer match threshold.")
                    
                    InstructionRow(title: "5. Yellow (Automatic Adjustments)", detail: "Highlighted yellow contribution amounts indicate an automatic system adjustment where contributions deviated from your set percentages due to caps or catch-up rules.\n\nHighlighted yellow dates indicate when a pay date was shifted to the prior/next year due to a holiday.")
                    
                    InstructionRow(title: "6. Orange (Missed Caps)", detail: "Highlighted orange cumulative contribution amounts indicate missed annual IRS caps at year-end.")
                    
                    InstructionRow(title: "Objective", detail: "Tune contribution percentages to smooth paycheck deductions across the year, avoiding sudden Roth spikes, while capturing the full employer match and hitting annual contribution caps by year-end.")
                }
            }
        }
        .padding(24)
        .frame(width: 600, height: 400)
    }
}

struct InstructionRow: View {
    let title: String
    let detail: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline)
            Text(.init(detail))
                .font(.body)
                .foregroundColor(.secondary)
        }
    }
}
