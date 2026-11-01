//
//  ContributionCalculatorApp.swift
//  ContributionCalculator
//
//  Created by Robert Keifer on 10/24/26.
//

import SwiftUI

@main
struct ContributionCalculatorApp: App {
    
    @Environment(\.openWindow) private var openWindow
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 800, minHeight: 400)
                .onAppear {
                    if let window = NSApp.windows.first {
                        window.setFrameAutosaveName("ContributionCalculatorMainWindow")
                    }
                }
        }
        
        Window("About 401(k) Contribution Calculator", id: "about") {
            AboutView()
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About 401(k) Contribution Calculator") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "about")
                }
            }
        }
    }
}

struct PaycheckDetail: Identifiable {
    let id = UUID()
    let week: Int
    let logic: Int
    let earnings: Decimal
    let preTaxPct: Decimal
    let preTaxAmount: Decimal
    let afterTaxPct: Decimal
    let afterTaxAmount: Decimal
    let totalContribution: Decimal
    let cumulativePreTax: Decimal
    let cumulativeAfterTax: Decimal
    let cumulativeTotal: Decimal
}

struct Default {
    static let regularEarnings: Decimal = 5000.00
    static let preTaxCap: Decimal = 24500.00
    static let aftTaxCap: Decimal = 8000.00
    static let employerMatchPercent: Decimal = 6
    static let raisePercent: Decimal = 2.0
    static let raiseWeek: Int = 8
    static let preTaxPercentage: Int = 15
    static let afterTaxPercentage: Int = 6
    static let ytdPreTax: Decimal = 0.0
    static let ytdAfterTax: Decimal = 0.0
    static let startingWeek: Int = 1
}

struct SavedProfile: Codable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let regularEarnings: String
    let preTaxCap: String
    let aftTaxCap: String
    let employerMatchPercent: String
    let raisePercent: String
    let raiseWeek: String
    let preTaxPercentage: String
    let afterTaxPercentage: String
    let ytdPreTax: String
    let ytdAfterTax: String
    let startingWeek: String
}

struct ContentView: View {
    // Inputs (Initialized to zeros/empty on fresh launch instead of restoring previous values)
    @State private var regularEarnings: String = "0"
    @State private var preTaxCap: String = "\(Default.preTaxCap)"
    @State private var aftTaxCap: String = "\(Default.aftTaxCap)"
    @State private var employerMatchPercent: String = "\(Default.employerMatchPercent)"
    @State private var raisePercent: String = "\(Default.raisePercent)"
    @State private var raiseWeek: String = "\(Default.raiseWeek)"
    @State private var preTaxPercentage: String = "0"
    @State private var afterTaxPercentage: String = "0"
    @State private var ytdPreTax: String = "0"
    @State private var ytdAfterTax: String = "0"
    @State private var startingWeek: String = "1"
    
    // Column size/customization persistence
    @AppStorage("table_column_customization") private var columnCustomization: TableColumnCustomization<PaycheckDetail>
    
    // Saved profiles state
    @AppStorage("saved_profiles_json") private var savedProfilesData: String = "[]"
    @State private var selectedProfileName: String = ""
    @State private var showSaveProfileAlert = false
    @State private var newProfileName = ""
    
    @State private var showInstructions = false
    
    // Outputs / Results
    @State private var schedule: [PaycheckDetail] = []
    @State private var errorMessage: String? = nil
    
    private var savedProfiles: [SavedProfile] {
        guard let data = savedProfilesData.data(using: .utf8),
              let profiles = try? JSONDecoder().decode([SavedProfile].self, from: data) else {
            return []
        }
        return profiles
    }
    
    private func saveProfiles(_ profiles: [SavedProfile]) {
        if let data = try? JSONEncoder().encode(profiles),
           let jsonString = String(data: data, encoding: .utf8) {
            savedProfilesData = jsonString
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            
            HStack(spacing: 0) {
                // Left Sidebar: Configuration Inputs (Fixed width, non-collapsible, vertically scrollable)
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 10) {
                        
                        // Named Profiles Picker & Management
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Saved Profiles")
                                .font(.caption)
                                .bold()
                                .foregroundColor(.secondary)
                            
                            // Dropdown on its own full-width row so it never gets squished
                            Picker("", selection: $selectedProfileName) {
                                Text("Select Profile").tag("")
                                ForEach(savedProfiles) { profile in
                                    Text(profile.name).tag(profile.name)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity)
                            .onChange(of: selectedProfileName) { _, newName in
                                if let profile = savedProfiles.first(where: { $0.name == newName }) {
                                    loadProfile(profile)
                                }
                            }
                            
                            // Action buttons row underneath
                            HStack(spacing: 6) {
                                if selectedProfileName.isEmpty {
                                    // No profile selected: Only show "Save New" and "Reset"
                                    Button(action: { showSaveProfileAlert = true }) {
                                        Label("Save New", systemImage: "plus.square")
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(.bordered)
                                    .help("Save Current Inputs as New Profile")
                                } else {
                                    // Profile selected: Show "Save Existing", "Save As New", and "Delete"
                                    Button(action: { overwriteProfile(name: selectedProfileName) }) {
                                        Image(systemName: "arrow.down.doc")
                                    }
                                    .help("Save Changes to '\(selectedProfileName)'")
                                    
                                    Button(action: { showSaveProfileAlert = true }) {
                                        Image(systemName: "plus.square.on.square")
                                    }
                                    .help("Save as New Profile")
                                    
                                    Button(action: deleteCurrentProfile) {
                                        Image(systemName: "trash")
                                    }
                                    .help("Delete Selected Profile")
                                }
                                
                                // Reset button is always available
                                Button(action: resetToDefaults) {
                                    Image(systemName: "arrow.counterclockwise")
                                }
                                .help("Reset Inputs to Default / Zeros")
                            }
                        }
                        .padding(.bottom, 4)
                        
                        Divider()
                        
                        Group {
                            inputField(title: "Regular Earnings", text: $regularEarnings)
                            inputField(title: "YTD Pre-Tax ($)", text: $ytdPreTax)
                            inputField(title: "YTD After-Tax ($)", text: $ytdAfterTax)
                            inputField(title: "Starting Week", text: $startingWeek)
                            inputField(title: "Pre-Tax Cap ($)", text: $preTaxCap)
                            inputField(title: "Catch-up Cap ($)", text: $aftTaxCap)
                            inputField(title: "Full Employer Match (%)", text: $employerMatchPercent)
                            inputField(title: "Raise Percent (%)", text: $raisePercent)
                            inputField(title: "Raise Effective Week", text: $raiseWeek)
                            inputField(title: "Pre-Tax Percentage (%)", text: $preTaxPercentage)
                            inputField(title: "After-Tax Percentage (%)", text: $afterTaxPercentage)
                        }
                        
                        Button(action: calculateStrategy) {
                            Text("Calculate Strategy")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        
                    }
                    .padding()
                }
                .frame(width: 220)
                .background(Color(NSColor.windowBackgroundColor))
                
                Divider()
                
                // Right Pane: Pay Period Breakdown Table
                VStack(alignment: .leading, spacing: 0) {
                    
                    HStack {
                        Text("Pay Period Breakdown")
                            .font(.headline)
                        
                        Spacer()
                        
                        Button(action: { showInstructions = true }) {
                            Label("Instructions", systemImage: "questionmark.circle")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                    }
                    .padding()
                    
                    Table(schedule, columnCustomization: $columnCustomization) {
                        Group {
                            TableColumn("Week") { (row: PaycheckDetail) in
                                Text("\(row.week)")
                            }
                            .width(min: 40)
                            .customizationID("col_week")
                            
                            TableColumn("Logic") { (row: PaycheckDetail) in
                                Text("\(row.logic)")
                            }
                            .width(min: 40)
                            .customizationID("col_logic")
                            
                            TableColumn("Earnings") { (row: PaycheckDetail) in
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.earnings).doubleValue))
                            }
                            .width(min: 70)
                            .customizationID("col_earnings")
                            
                            TableColumn("Pre-Tax %") { (row: PaycheckDetail) in
                                let pctInt = NSDecimalNumber(decimal: row.preTaxPct * 100).intValue
                                Text("\(pctInt)%")
                            }
                            .width(min: 70)
                            .customizationID("col_pretax_pct")
                            
                            TableColumn("Pre-Tax $") { (row: PaycheckDetail) in
                                let expectedAmount = row.earnings * row.preTaxPct
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.preTaxAmount).doubleValue))
                                    .foregroundColor(row.preTaxAmount < expectedAmount ? .yellow : .primary)
                            }
                            .width(min: 70)
                            .customizationID("col_pretax_amt")
                        }
                        Group {
                            TableColumn("After-Tax %") { (row: PaycheckDetail) in
                                let pctInt = NSDecimalNumber(decimal: row.afterTaxPct * 100).intValue
                                Text("\(pctInt)%")
                            }
                            .width(min: 70)
                            .customizationID("col_aftertax_pct")
                            
                            TableColumn("After-Tax $") { (row: PaycheckDetail) in
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.afterTaxAmount).doubleValue))
                                    .foregroundColor(row.afterTaxPct == 0 && row.afterTaxAmount > 0 ? .yellow : .primary)
                            }
                            .width(min: 70)
                            .customizationID("col_aftertax_amt")
                            
                            TableColumn("Total Contrib.") { (row: PaycheckDetail) in
                                let employerMatch = (Decimal(string: employerMatchPercent) ?? Default.employerMatchPercent) / 100.0
                                let lowThreshold = row.earnings * employerMatch
                                let isLow = row.totalContribution < lowThreshold
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.totalContribution).doubleValue))
                                    .foregroundColor(isLow ? .red : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_total_contrib")
                            
                            TableColumn("Cum. Pre-Tax") { (row: PaycheckDetail) in
                                let cap = Decimal(string: preTaxCap) ?? Default.preTaxCap
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.cumulativePreTax).doubleValue))
                                    .foregroundColor(row.week == 26 && row.cumulativePreTax < cap ? .orange : row.cumulativePreTax >= cap ? .green : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_cum_pretax")
                            
                            TableColumn("Cum. After-Tax") { (row: PaycheckDetail) in
                                let cap = Decimal(string: aftTaxCap) ?? Default.aftTaxCap
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.cumulativeAfterTax).doubleValue))
                                    .foregroundColor(row.week == 26 && row.cumulativeAfterTax < cap ? .orange : row.cumulativeAfterTax >= cap ? .green : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_cum_aftertax")
                            
                            TableColumn("Cum. Total") { (row: PaycheckDetail) in
                                let preCap = Decimal(string: preTaxCap) ?? Default.preTaxCap
                                let totCap = preCap + (Decimal(string: aftTaxCap) ?? Default.aftTaxCap)
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.cumulativeTotal).doubleValue))
                                    .fontWeight(.semibold)
                                    .foregroundColor(row.cumulativeTotal >= preCap ? .green : row.week == 26 && row.cumulativeTotal < totCap ? .orange : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_cum_total")
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showInstructions) {
            InstructionsView(isPresented: $showInstructions)
        }
        .alert("Save Input Profile", isPresented: $showSaveProfileAlert) {
            TextField("Profile Name", text: $newProfileName)
            Button("Save") {
                saveNewProfile(name: newProfileName)
                newProfileName = ""
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Enter a unique name to save your current inputs as a new profile.")
        }
        .alert("Invalid Action", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "")
        }
    }
    
    @ViewBuilder
    private func inputField(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            TextField("", text: text)
                .textFieldStyle(.roundedBorder)
        }
    }
    
    private func resetToDefaults() {
        selectedProfileName = ""
        regularEarnings = "0"
        preTaxCap = "\(Default.preTaxCap)"
        aftTaxCap = "\(Default.aftTaxCap)"
        employerMatchPercent = "\(Default.employerMatchPercent)"
        raisePercent = "\(Default.raisePercent)"
        raiseWeek = "\(Default.raiseWeek)"
        preTaxPercentage = "0"
        afterTaxPercentage = "0"
        ytdPreTax = "0"
        ytdAfterTax = "0"
        startingWeek = "1"
        schedule = []
    }
    
    private func handleSaveButtonTap() {
        if selectedProfileName.isEmpty {
            showSaveProfileAlert = true
        } else {
            // Update existing profile without prompting
            overwriteProfile(name: selectedProfileName)
        }
    }
    
    private func overwriteProfile(name: String) {
        var list = savedProfiles
        list.removeAll(where: { $0.name == name })
        
        let updatedProfile = SavedProfile(
            name: name,
            regularEarnings: regularEarnings,
            preTaxCap: preTaxCap,
            aftTaxCap: aftTaxCap,
            employerMatchPercent: employerMatchPercent,
            raisePercent: raisePercent,
            raiseWeek: raiseWeek,
            preTaxPercentage: preTaxPercentage,
            afterTaxPercentage: afterTaxPercentage,
            ytdPreTax: ytdPreTax,
            ytdAfterTax: ytdAfterTax,
            startingWeek: startingWeek
        )
        
        list.append(updatedProfile)
        saveProfiles(list)
        selectedProfileName = name
    }
    
    private func saveNewProfile(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        // Check for existing duplicate name
        if savedProfiles.contains(where: { $0.name.lowercased() == trimmed.lowercased() }) {
            errorMessage = "A profile named '\(trimmed)' already exists. Please enter a unique name."
            return
        }
        
        overwriteProfile(name: trimmed)
    }
    
    private func loadProfile(_ profile: SavedProfile) {
        regularEarnings = profile.regularEarnings
        preTaxCap = profile.preTaxCap
        aftTaxCap = profile.aftTaxCap
        employerMatchPercent = profile.employerMatchPercent
        raisePercent = profile.raisePercent
        raiseWeek = profile.raiseWeek
        preTaxPercentage = profile.preTaxPercentage
        afterTaxPercentage = profile.afterTaxPercentage
        ytdPreTax = profile.ytdPreTax
        ytdAfterTax = profile.ytdAfterTax
        startingWeek = profile.startingWeek
        calculateStrategy()
    }
    
    private func deleteCurrentProfile() {
        var list = savedProfiles
        list.removeAll(where: { $0.name == selectedProfileName })
        saveProfiles(list)
        selectedProfileName = ""
    }
    
    private func calculateStrategy() {
        
        let zero = Decimal(0)
        
        guard let baseEarn = Decimal(string: regularEarnings),
              let preCap = Decimal(string: preTaxCap),
              let aftCap = Decimal(string: aftTaxCap),
              let employerMatch = Decimal(string: employerMatchPercent),
              let raise = Decimal(string: raisePercent),
              let raiseWeek = Int(raiseWeek),
              let p1Input = Decimal(string: preTaxPercentage),
              let a1Input = Decimal(string: afterTaxPercentage),
              let ytdPre = Decimal(string: ytdPreTax),
              let ytdAft = Decimal(string: ytdAfterTax),
              let startWeek = Int(startingWeek) else {
            errorMessage = "Please enter valid numeric values."
            return
        }
        
        if baseEarn <= 0 || preCap <= 0 || aftCap <= 0 || employerMatch < 0 || raise < 0 || raiseWeek < 1 || p1Input <= 0 || a1Input < 0 || ytdPre < 0 || ytdAft < 0 || startWeek < 1 || startWeek > 26 {
            errorMessage = "Please enter valid numeric values."
            return
        }
        
        errorMessage = nil
        
        let basePrePct = p1Input / 100.0
        let baseAftPct = a1Input / 100.0
        let combinedPct = (p1Input + a1Input) / 100.0
        
        var earningsList = [Decimal](repeating: zero, count: 26)
        for i in 0..<26 {
            let weekNum = i + 1
            if weekNum < raiseWeek {
                earningsList[i] = baseEarn
            } else {
                earningsList[i] = baseEarn * (1.0 + (raise / 100.0))
            }
        }
        
        var simulatedSchedule: [PaycheckDetail] = []
        var runningPreTax = ytdPre
        var runningAftTax = ytdAft
        var runningTotal = runningPreTax + runningAftTax
        
        for i in startWeek - 1..<26 {
            let weekNum = i + 1
            let e = earningsList[i]
            
            let preBalance = max(0.0, preCap - runningPreTax)
            let aftBalance = max(0.0, aftCap - runningAftTax)
            
            var desiredPre = e * basePrePct
            let desiredAft = e * baseAftPct
            let desiredTotal = desiredPre + desiredAft
            
            var actualPre = zero
            var actualAft = zero
            
            var displayPrePct = zero
            var displayAftPct = zero
            
            var logic = -1
            
            if desiredPre < preBalance && desiredAft < aftBalance
                && runningTotal + desiredTotal < preCap {
                //neither cap met, default contributions
                logic = 0
                actualPre = desiredPre
                actualAft = desiredAft
                displayPrePct = basePrePct
                displayAftPct = baseAftPct
            } else if runningTotal + desiredTotal > preCap && aftBalance > zero {
                //pre cap hit but catch-up cap not
                logic = 1
                desiredPre = e * combinedPct
                actualPre = max(zero, preCap - runningTotal)
                actualAft = min((desiredPre) - actualPre, aftBalance)
                actualPre += (desiredPre) - (actualPre + actualAft)
                actualPre = min(actualPre, preBalance)
                displayPrePct = combinedPct
                displayAftPct = zero
            } else if aftBalance == zero {
                //catch-up met, change to all pre-tax contribution
                logic = 2
                actualAft = zero
                actualPre = min(preBalance, e * combinedPct)
                displayPrePct = combinedPct
                displayAftPct = zero
            } else {
                //catch-up cap hit but pre cap not
                logic = 3
                actualAft = aftBalance
                actualPre = desiredTotal - aftBalance
                displayPrePct = combinedPct
                displayAftPct = zero
            }
            
            let totAmt = actualPre + actualAft
            runningPreTax += actualPre
            runningAftTax += actualAft
            runningTotal = runningPreTax + runningAftTax
            
            simulatedSchedule.append(PaycheckDetail(
                week: weekNum,
                logic: logic,
                earnings: e,
                preTaxPct: displayPrePct,
                preTaxAmount: actualPre,
                afterTaxPct: displayAftPct,
                afterTaxAmount: actualAft,
                totalContribution: totAmt,
                cumulativePreTax: runningPreTax,
                cumulativeAfterTax: runningAftTax,
                cumulativeTotal: runningTotal
            ))
        }
        
        schedule = simulatedSchedule
    }
}

struct InstructionsView: View {
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How to Use the Calculator")
                .font(.title2)
                .bold()
            
            VStack(alignment: .leading, spacing: 10) {
                InstructionRow(title: "1. Enter Values & Calculate", detail: "Fill in your regular earnings, cap limits, employer match and raise percentages, week raise goes into effect, and target contributions in the sidebar. Click **Calculate Strategy** to view the paycheck breakdown.")
                
                InstructionRow(title: "2. Mid-Year Reassessment", detail: "Use **YTD Pre-Tax/After-Tax** and **Starting Week** if you started mid-year or already made prior contributions, allowing the app to accurately reassess remaining contributions.")
                
                InstructionRow(title: "3. Green (Cumulative Caps)", detail: "Highlighted green cumulative pre/after tax amounts indicate that an annual IRS contribution cap has been successfully reached. Cumulative total highlighted green indicates that the total combined contribution has reached the pre-tax cap, causing a system switch to Roth only contributions until the catch-up cap is met.")
                
                InstructionRow(title: "4. Red (Employer Match Warnings)", detail: "Highlighted red total contributions warn you that your contribution for that specific paycheck fell below the full employer match threshold.")
                
                InstructionRow(title: "5. Yellow (Automatic Adjustments)", detail: "Highlighted yellow contribution amounts indicate an automatic system adjustment where contributions deviated from your set percentages due to caps or catch-up rules.")
                
                InstructionRow(title: "6. Orange (Missed Caps)", detail: "Highlighted orange cumulative contribution amounts indicate missed annual IRS caps at year-end.")
            }
            
            Spacer()
            
            HStack {
                Spacer()
                Button("Close") {
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 700, height: 500)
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
