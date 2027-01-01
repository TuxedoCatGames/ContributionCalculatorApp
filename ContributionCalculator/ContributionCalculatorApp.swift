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
        
        Window("About \(AppInfo.displayName)", id: "about") {
            AboutView()
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About \(AppInfo.displayName)") {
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
    let weekDate: Date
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
    let isDateShift: Bool
}

struct Default {
    static let regularEarnings: Decimal = 5000.00
    static let preTaxCap: Decimal = 24500.00
    static let aftTaxCap: Decimal = 8000.00
    static let employerMatchPercent: Decimal = 6
    static let raisePercent: Decimal = 2.0
    
    private static var currentYear: Int {
        Calendar.current.component(.year, from: Date())
    }
    
    static var raiseEffectiveDate: Date {
        var comps = DateComponents()
        comps.year = currentYear
        comps.month = 4
        comps.day = 1
        return Calendar.current.date(from: comps) ?? Date()
    }
    static let preTaxPercentage: Int = 15
    static let afterTaxPercentage: Int = 6
    static let finalPercentage: Int = 21
    static let ytdPreTax: Decimal = 0.0
    static let ytdAfterTax: Decimal = 0.0
    
    static var firstPayDate: Date {
        let cal = Calendar.current
        let jan1 = cal.date(from: DateComponents(year: currentYear, month: 1, day: 1)) ?? Date()
        if cal.component(.weekday, from: jan1) == 6 { // Friday
            return jan1
        }
        let friday = DateComponents(weekday: 6)
        return cal.nextDate(after: jan1, matching: friday, matchingPolicy: .nextTime) ?? jan1
    }
}

struct SavedProfile: Codable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let regularEarnings: String
    let preTaxCap: String
    let aftTaxCap: String
    let employerMatchPercent: String
    let raisePercent: String
    let raiseEffectiveDate: Date
    let preTaxPercentage: String
    let afterTaxPercentage: String
    let finalPercentage: String
    let ytdPreTax: String
    let ytdAfterTax: String
    let firstPayDate: Date
}

struct ContentView: View {
    // Inputs (Initialized to zeros/empty on fresh launch instead of restoring previous values)
    @State private var regularEarnings: String = "0"
    @State private var preTaxCap: String = "\(Default.preTaxCap)"
    @State private var aftTaxCap: String = "\(Default.aftTaxCap)"
    @State private var employerMatchPercent: String = "\(Default.employerMatchPercent)"
    @State private var raisePercent: String = "\(Default.raisePercent)"
    @State private var raiseEffectiveDate: Date = Default.raiseEffectiveDate
    @State private var preTaxPercentage: String = "0"
    @State private var afterTaxPercentage: String = "0"
    @State private var finalPercentage: String = "0"
    @State private var ytdPreTax: String = "0"
    @State private var ytdAfterTax: String = "0"
    @State private var firstPayDate: Date = Default.firstPayDate
    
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
    @State private var totalWeeks: Int = 26
    @State private var errorMessage: String? = nil
    
    //calculation logic explanation display
    @State private var selectedRowID: PaycheckDetail.ID? = nil
    @State private var showLogicModal = false
    
    private var selectedRow: PaycheckDetail? {
        guard let selectedRowID else { return nil }
        return schedule.first { $0.id == selectedRowID }
    }
    
    private var zero: Decimal = 0
    private var hundred: Decimal = 100
    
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
    
    private static let mmddyyyy: DateFormatter = {
        let df = DateFormatter()
        df.calendar = .current
        df.timeZone = .current
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "MM/dd/yyyy"
        return df
    }()
    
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
                            inputField(title: "YTD Roth ($)", text: $ytdAfterTax)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("First Pay Date")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                DatePicker(
                                    "",
                                    selection: $firstPayDate,
                                    displayedComponents: .date
                                )
                                .labelsHidden()
                            }
                            
                            inputField(title: "Pre-Tax Cap ($)", text: $preTaxCap)
                            inputField(title: "Catch-up Roth Cap ($)", text: $aftTaxCap)
                            inputField(title: "Full Employer Match (%)", text: $employerMatchPercent)
                            inputField(title: "Raise Percent (%)", text: $raisePercent)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Raise Effective Date")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                DatePicker("", selection: $raiseEffectiveDate, displayedComponents: .date)
                                    .labelsHidden()
                            }
                            
                            inputField(title: "Pre-Tax Percentage (%)", text: $preTaxPercentage)
                            inputField(title: "Roth Percentage (%)", text: $afterTaxPercentage)
                            inputField(title: "Final Pre-Tax Percentage (%)", text: $finalPercentage)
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
                    
                    Table(schedule, selection: $selectedRowID, columnCustomization: $columnCustomization) {
                        Group {
//                            TableColumn("Week") { (row: PaycheckDetail) in
//                                Text("\(row.week)")
//                            }
//                            .width(min: 40)
//                            .customizationID("col_week")
                            
                            TableColumn("Week") { (row: PaycheckDetail) in
                                Text(Self.mmddyyyy.string(from: row.weekDate))
                                    .foregroundColor(row.isDateShift ? .yellow : .primary)
                            }
                            .width(min: 85)
                            .customizationID("col_week_date")
                            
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
                                let pctInt = NSDecimalNumber(decimal: row.preTaxPct * hundred).intValue
                                Text("\(pctInt)%")
                            }
                            .width(min: 70)
                            .customizationID("col_pretax_pct")
                            
                            TableColumn("Pre-Tax $") { (row: PaycheckDetail) in
                                let expectedAmount = (row.earnings * row.preTaxPct).roundedToTwoDecimals()
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.preTaxAmount).doubleValue))
                                    .foregroundColor(row.preTaxAmount < expectedAmount ? .yellow : .primary)
                            }
                            .width(min: 70)
                            .customizationID("col_pretax_amt")
                        }
                        Group {
                            TableColumn("Roth %") { (row: PaycheckDetail) in
                                let pctInt = NSDecimalNumber(decimal: row.afterTaxPct * hundred).intValue
                                Text("\(pctInt)%")
                            }
                            .width(min: 70)
                            .customizationID("col_aftertax_pct")
                            
                            TableColumn("Roth $") { (row: PaycheckDetail) in
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.afterTaxAmount).doubleValue))
                                    .foregroundColor(row.afterTaxPct == zero && row.afterTaxAmount > zero ? .yellow : .primary)
                            }
                            .width(min: 70)
                            .customizationID("col_aftertax_amt")
                            
                            TableColumn("Total Contrib.") { (row: PaycheckDetail) in
                                let employerMatch = (Decimal(string: employerMatchPercent) ?? Default.employerMatchPercent) / hundred
                                let lowThreshold = (row.earnings * employerMatch).roundedToTwoDecimals()
                                let isLow = row.totalContribution < lowThreshold
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.totalContribution).doubleValue))
                                    .foregroundColor(isLow ? .red : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_total_contrib")
                            
                            TableColumn("Cum. Pre-Tax") { (row: PaycheckDetail) in
                                let cap = Decimal(string: preTaxCap) ?? Default.preTaxCap
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.cumulativePreTax).doubleValue))
                                    .foregroundColor(row.week == totalWeeks && row.cumulativePreTax < cap ? .orange : row.cumulativePreTax >= cap ? .green : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_cum_pretax")
                            
                            TableColumn("Cum. Roth") { (row: PaycheckDetail) in
                                let cap = Decimal(string: aftTaxCap) ?? Default.aftTaxCap
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.cumulativeAfterTax).doubleValue))
                                    .foregroundColor(row.week == totalWeeks && row.cumulativeAfterTax < cap ? .orange : row.cumulativeAfterTax >= cap ? .green : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_cum_aftertax")
                            
                            TableColumn("Cum. Total") { (row: PaycheckDetail) in
                                let preCap = Decimal(string: preTaxCap) ?? Default.preTaxCap
                                let totCap = preCap + (Decimal(string: aftTaxCap) ?? Default.aftTaxCap)
                                Text(String(format: "$%.2f", NSDecimalNumber(decimal: row.cumulativeTotal).doubleValue))
                                    .fontWeight(.semibold)
                                    .foregroundColor(row.cumulativeTotal >= preCap ? .green : row.week == totalWeeks && row.cumulativeTotal < totCap ? .orange : .primary)
                            }
                            .width(min: 80)
                            .customizationID("col_cum_total")
                        }
                    }
                    .onChange(of: selectedRowID) { _, newID in
                        if newID != nil {
                            showLogicModal = true
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showInstructions) {
            InstructionsView(isPresented: $showInstructions)
        }
        .sheet(item: Binding(
            get: { showLogicModal ? selectedRow : nil },
            set: { newValue in
                if newValue == nil {
                    showLogicModal = false
                    selectedRowID = nil
                }
            }
        )) { row in
            LogicExplanationView(
                row: row,
                preTaxCap: Decimal(string: preTaxCap) ?? Default.preTaxCap,
                afterTaxCap: Decimal(string: aftTaxCap) ?? Default.aftTaxCap
            )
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
        raiseEffectiveDate = Default.raiseEffectiveDate
        preTaxPercentage = "0"
        afterTaxPercentage = "0"
        finalPercentage = "0"
        ytdPreTax = "0"
        ytdAfterTax = "0"
        firstPayDate = Default.firstPayDate
        totalWeeks = 26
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
            raiseEffectiveDate: raiseEffectiveDate,
            preTaxPercentage: preTaxPercentage,
            afterTaxPercentage: afterTaxPercentage,
            finalPercentage: finalPercentage,
            ytdPreTax: ytdPreTax,
            ytdAfterTax: ytdAfterTax,
            firstPayDate: firstPayDate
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
        raiseEffectiveDate = profile.raiseEffectiveDate
        preTaxPercentage = profile.preTaxPercentage
        afterTaxPercentage = profile.afterTaxPercentage
        finalPercentage = profile.finalPercentage
        ytdPreTax = profile.ytdPreTax
        ytdAfterTax = profile.ytdAfterTax
        firstPayDate = profile.firstPayDate
        calculateStrategy()
    }
    
    private func deleteCurrentProfile() {
        var list = savedProfiles
        list.removeAll(where: { $0.name == selectedProfileName })
        saveProfiles(list)
        selectedProfileName = ""
    }
    
    private func earningsForPaycheck(
        payDate: Date,
        baseEarn: Decimal,
        raisePercent: Decimal,
        raiseEffectiveDate: Date,
        calendar: Calendar = .current
    ) -> Decimal {
        let raisedEarn = (baseEarn * (Decimal(1) + raisePercent / Decimal(100))).roundedToTwoDecimals()
        
        // Pay period ends 7 days before Advice Date (e.g., 04/10 check covers 03/21–04/03)
        let periodEnd = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: payDate))!
        let periodStart = calendar.date(byAdding: .day, value: -13, to: periodEnd)!
        let raiseDay = calendar.startOfDay(for: raiseEffectiveDate)
        
        if raiseDay > periodEnd { return baseEarn }
        if raiseDay <= periodStart { return raisedEarn }
        
        // Count weekdays (Mon–Fri) before vs. on/after raiseEffectiveDate
        var oldDays = 0
        var newDays = 0
        var cursor = periodStart
        while cursor <= periodEnd {
            if !calendar.isDateInWeekend(cursor) {
                if cursor < raiseDay {
                    oldDays += 1
                } else {
                    newDays += 1
                }
            }
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
        }
        
        let totalWorkdays = oldDays + newDays
        guard totalWorkdays > 0 else { return baseEarn }
        
        let oldPortion = baseEarn * Decimal(oldDays) / Decimal(totalWorkdays)
        let newPortion = raisedEarn * Decimal(newDays) / Decimal(totalWorkdays)
        return (oldPortion + newPortion).roundedToTwoDecimals()
    }
    
    private func calculateStrategy() {
        
        selectedRowID = nil
        
        guard let baseEarn = Decimal(string: regularEarnings),
              let preCap = Decimal(string: preTaxCap),
              let aftCap = Decimal(string: aftTaxCap),
              let employerMatch = Decimal(string: employerMatchPercent),
              let raise = Decimal(string: raisePercent),
              let p1Input = Decimal(string: preTaxPercentage),
              let a1Input = Decimal(string: afterTaxPercentage),
              let finalInput = Decimal(string: finalPercentage),
              let ytdPre = Decimal(string: ytdPreTax),
              let ytdAft = Decimal(string: ytdAfterTax) else {
            errorMessage = "Please enter valid numeric values."
            return
        }
        
        if baseEarn <= zero || preCap <= zero || aftCap < zero || employerMatch < zero || employerMatch > 100 || raise < zero || raise > 100 || p1Input < zero || p1Input > 50 || a1Input < zero || a1Input > 50 || ytdPre < zero || ytdAft < zero || finalInput < zero || finalInput > 50 {
            errorMessage = "Please enter valid numeric values."
            return
        }
        
        var isFirstWeekSkipped = false
        var isLastWeekAdded = false
        
        let calendar = Calendar.current
        var firstDate = firstPayDate
        var start = calendar.startOfDay(for: firstPayDate)
        var startComps = calendar.dateComponents([.year, .month, .day], from: start)
        
        //move first date up two weeks if it's Jan 1
        if startComps.month == 1 && startComps.day == 1 {
            firstDate = calendar.date(byAdding: .day, value: 14, to: firstPayDate)!
            isFirstWeekSkipped = true
        }
        
        //calculate total number of pay weeks
        start = calendar.startOfDay(for: firstDate)
        startComps = calendar.dateComponents([.year, .month, .day], from: start)
        let targetYear = startComps.year
        
        var weeksCount = 0
        
        // Step every 14 days until we pass the end of targetYear; add a week if that check lands on Jan 1
        var current = start
        while calendar.component(.year, from: current) == targetYear {
            guard let next = calendar.date(byAdding: .day, value: -14, to: current) else { break }
            current = next
            if calendar.component(.year, from: current) == targetYear {
                weeksCount += 1
            }
        }
        
        let startWeek = weeksCount
        
        // Step every 14 days until we pass the end of targetYear; add a week if that check lands on Jan 1
        current = start
        while calendar.component(.year, from: current) == targetYear {
            guard let next = calendar.date(byAdding: .day, value: 14, to: current) else { break }
            current = next
            weeksCount += 1
        }
        
        let nextComps = calendar.dateComponents([.month, .day], from: current)
        if nextComps.month == 1 && nextComps.day == 1 {
            weeksCount += 1
            isLastWeekAdded = true
        }
        
        let raiseYear = calendar.component(.year, from: raiseEffectiveDate)
        if raise > zero && raiseYear != targetYear {
            errorMessage = "Raise effective date must be in the same year as the first pay date (\(targetYear!)) when raise percent is greater than 0%."
            return
        }
        
        errorMessage = nil
        totalWeeks = weeksCount
        
        let basePrePct = p1Input / hundred
        let baseAftPct = a1Input / hundred
        let combinedPct = finalInput / hundred
        
        var earningsList = [Decimal](repeating: zero, count: weeksCount)
        var index = 0
        
        for i in startWeek..<weeksCount {

            let weekDate = calendar.date(byAdding: .day, value: 14 * index, to: firstDate)!
            earningsList[i] = earningsForPaycheck(payDate: weekDate, baseEarn: baseEarn, raisePercent: raise, raiseEffectiveDate: raiseEffectiveDate)
            index += 1
        }
        
        var simulatedSchedule: [PaycheckDetail] = []
        var runningPreTax = ytdPre
        var runningAftTax = ytdAft
        var runningTotal = runningPreTax + runningAftTax
        index = 0
        
        for i in startWeek..<weeksCount {
            let weekNum = i + 1
            let e = earningsList[i]
            
            let preBalance = max(zero, preCap - runningPreTax)
            let aftBalance = max(zero, aftCap - runningAftTax)
            
            var desiredPre = (e * basePrePct).roundedToTwoDecimals()
            let desiredAft = (e * baseAftPct).roundedToTwoDecimals()
            let desiredTotal = desiredPre + desiredAft
            
            var actualPre = zero
            var actualAft = zero
            
            var displayPrePct = zero
            var displayAftPct = zero
            
            var logic = -1
            
            if (desiredPre < preBalance && desiredAft < aftBalance
                && runningTotal + desiredPre < preCap) {
                //neither cap met and desired pre-tax doesn't go over pre cap
                //default contributions
                logic = 0
                actualPre = desiredPre
                actualAft = desiredAft
                displayPrePct = basePrePct
                displayAftPct = baseAftPct
            } else if runningTotal + desiredTotal > preCap && aftBalance > zero {
                //pre cap hit but catch-up cap not
                logic = 1
                desiredPre = (e * combinedPct).roundedToTwoDecimals()
                actualPre = max(zero, min(preCap - runningTotal, desiredPre))
                actualAft = max(zero, min(desiredPre - actualPre, aftBalance))
                actualPre += max(zero, desiredPre - (actualPre + actualAft))
                displayPrePct = combinedPct
                displayAftPct = zero
            } else if aftBalance == zero {
                //catch-up met, change to all pre-tax contribution
                logic = 2
                desiredPre = (e * combinedPct).roundedToTwoDecimals()
                actualAft = zero
                actualPre = min(preBalance, desiredPre)
                displayPrePct = combinedPct
                displayAftPct = zero
            } else {
                //catch-up cap hit but pre cap not
                logic = 3
                desiredPre = (e * combinedPct).roundedToTwoDecimals()
                actualPre = min(preBalance, desiredPre)
                actualAft = max(zero, desiredPre - actualPre)
                
                displayPrePct = combinedPct
                displayAftPct = zero
            }
            
            let totAmt = actualPre + actualAft
            runningPreTax += actualPre
            runningAftTax += actualAft
            runningTotal = runningPreTax + runningAftTax
            
            simulatedSchedule.append(PaycheckDetail(
                week: weekNum,
                weekDate: calendar.date(byAdding: .day, value: 14 * index, to: firstDate)!,
                logic: logic,
                earnings: e,
                preTaxPct: displayPrePct,
                preTaxAmount: actualPre,
                afterTaxPct: displayAftPct,
                afterTaxAmount: actualAft,
                totalContribution: totAmt,
                cumulativePreTax: runningPreTax,
                cumulativeAfterTax: runningAftTax,
                cumulativeTotal: runningTotal,
                isDateShift: (isFirstWeekSkipped && weekNum == startWeek + 1) || isLastWeekAdded && weekNum == weeksCount
            ))
            
            index += 1
        }
        
        schedule = simulatedSchedule
    }
}
