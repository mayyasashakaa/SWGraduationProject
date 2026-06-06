import SwiftUI

// MARK: - Finesse Brand Colors (matches home_screen.dart exactly)

extension Color {
    static let finesseAccent     = Color(hex: "#7C6EFA")
    static let finesseAccentEnd  = Color(hex: "#9B6EFA")
    static let finesseBg         = Color(hex: "#0F0F14")
    static let finesseCard       = Color(hex: "#1E1E2E")
    static let finesseIconBg     = Color(hex: "#252535")
    static let finesseTeal       = Color(hex: "#14B8A6")
    static let finesseBlue       = Color(hex: "#38BDF8")
    static let finesseAmber      = Color(hex: "#F59E0B")
    static let finesseGreen      = Color(hex: "#4ADE80")
    static let finessePink       = Color(hex: "#EC4899")
    static let finesseTextPrim   = Color.white.opacity(0.87)
    static let finesseTextSec    = Color.white.opacity(0.60)
    static let finesseTextHint   = Color.white.opacity(0.33)
    static let finesseDivider    = Color.white.opacity(0.06)

    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Main Tab View

struct MainTabView: View {
    @StateObject private var api = FinesseAPI()

    var body: some View {
        TabView {
            DashboardView()
            StepsView()
            WaterView()
            CaloriesView()
            CoachView()
        }
        .tabViewStyle(PageTabViewStyle())
        .environmentObject(api)
        .background(Color.finesseBg)
        .onAppear {
            api.fetchDashboard()
            api.fetchCoachTip()
        }
    }
}

// MARK: - Screen 1: Dashboard

struct DashboardView: View {
    @EnvironmentObject var api: FinesseAPI

    var body: some View {
        ZStack {
            Color.finesseBg.ignoresSafeArea()
            VStack(spacing: 5) {
                if api.isLoading {
                    ProgressView().tint(.finesseAccent)
                } else if let d = api.dashboard {

                    // Logo row
                    HStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .fill(Color.finesseAccent)
                                .frame(width: 18, height: 18)
                            Image(systemName: "dumbbell.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                        }
                        Text("Finesse")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(.finesseAccent)
                    }

                    Text("Hey, \(d.userName)")
                        .font(.system(size: 9))
                        .foregroundColor(.finesseTextHint)

                    if let err = api.errorMessage {
                        Text(err)
                            .font(.system(size: 8))
                            .foregroundColor(.finessePink)
                            .multilineTextAlignment(.center)
                    }

                    Divider()
                        .background(Color.finesseDivider)
                        .padding(.vertical, 3)

                    // Mini stat cards
                    HStack(spacing: 5) {
                        MiniStatCard(
                            icon: "figure.walk",
                            value: formatSteps(d.stepsToday),
                            label: "steps",
                            color: .finesseAmber
                        )
                        MiniStatCard(
                            icon: "drop.fill",
                            value: "\(d.waterMl/250)/\(d.waterGoal/250)",
                            label: "cups",
                            color: .finesseBlue
                        )
                        MiniStatCard(
                            icon: "flame.fill",
                            value: "\(d.loggedCaloriesToday)",
                            label: "kcal",
                            color: .finesseTeal
                        )
                    }

                    // Streak pill
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.finesseAmber)
                        Text("\(d.streakDays) day streak")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.finesseAccent)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.finesseAccent.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.finesseAccent.opacity(0.25), lineWidth: 0.5)
                    )
                    .cornerRadius(8)
                }
            }
            .padding(10)
        }
    }

    func formatSteps(_ s: Int) -> String {
        s >= 1000 ? "\(s/1000).\((s%1000)/100)k" : "\(s)"
    }
}

// MARK: - Screen 2: Steps

struct StepsView: View {
    @EnvironmentObject var api: FinesseAPI

    var body: some View {
        ZStack {
            Color.finesseBg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 5) {
                FinesseScreenHeader(icon: "figure.walk", title: "Steps", color: .finesseAmber)

                if let d = api.dashboard {
                    Text("\(d.stepsToday)")
                        .font(.system(size: 30, weight: .ultraLight))
                        .foregroundColor(.finesseTextPrim)

                    Text("of \(d.stepsGoal) goal")
                        .font(.system(size: 8))
                        .foregroundColor(.finesseTextHint)

                    FinesseProgressBar(value: Double(d.stepsToday), max: Double(d.stepsGoal), color: .finesseAmber)

                    Text("\(Int(Double(d.stepsToday) / Double(d.stepsGoal) * 100))%")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.finesseAmber)

                    // Extra stats
                    HStack(spacing: 5) {
                        SmallBadge(label: "Cal", value: "\(d.stepsBadges?.cal ?? 0)", color: .finesseTeal)
                        SmallBadge(label: "Km",  value: "\(d.stepsBadges?.km ?? "0.0")", color: .finesseTextSec)
                        SmallBadge(label: "Min", value: "\(d.stepsBadges?.min ?? 0)",  color: .finesseGreen)
                    }
                    .padding(.top, 3)
                }
            }
            .padding(11)
        }
    }
}

// MARK: - Screen 3: Water

struct WaterView: View {
    @EnvironmentObject var api: FinesseAPI

    var body: some View {
        ZStack {
            Color.finesseBg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 5) {
                FinesseScreenHeader(icon: "drop.fill", title: "Water", color: .finesseBlue)

                if let d = api.dashboard {
                    Text(String(format: "%.1f L", Double(d.waterMl) / 1000))
                        .font(.system(size: 28, weight: .ultraLight))
                        .foregroundColor(.finesseBlue)

                    Text("of \(String(format: "%.1f", Double(d.waterGoal)/1000)) L goal")
                        .font(.system(size: 8))
                        .foregroundColor(.finesseTextHint)

                    FinesseProgressBar(value: Double(d.waterMl), max: Double(d.waterGoal), color: .finesseBlue)

                    Text("\(Int(Double(d.waterMl) / Double(d.waterGoal) * 100))%")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.finesseBlue)

                    // Add glass button
                    Button(action: { api.addWater() }) {
                        Text("+ Add glass")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.finesseBlue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(Color.finesseBlue.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.finesseBlue.opacity(0.25), lineWidth: 0.5)
                            )
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.top, 3)

                    Text("250ml per cup")
                        .font(.system(size: 8))
                        .foregroundColor(.finesseTextHint)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .padding(11)
        }
    }
}

// MARK: - Screen 4: Calories

struct CaloriesView: View {
    @EnvironmentObject var api: FinesseAPI

    var body: some View {
        ZStack {
            Color.finesseBg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 5) {
                FinesseScreenHeader(icon: "checkmark.circle", title: "Calories", color: .finesseTeal)

                if let d = api.dashboard {
                    Text("\(d.loggedCaloriesToday)")
                        .font(.system(size: 28, weight: .ultraLight))
                        .foregroundColor(.finesseTeal)

                    Text("of \(d.caloriesGoal) kcal")
                        .font(.system(size: 8))
                        .foregroundColor(.finesseTextHint)

                    FinesseProgressBar(value: Double(d.loggedCaloriesToday), max: Double(d.caloriesGoal), color: .finesseTeal)

                    let remaining = d.caloriesGoal - d.loggedCaloriesToday
                    Text("\(remaining) kcal remaining")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(remaining > 0 ? .finesseGreen : .pink)

                    // Macros row
                    HStack(spacing: 5) {
                        SmallBadge(label: "P", value: "\(d.macros?.protein ?? 0)g",  color: .finesseBlue)
                        SmallBadge(label: "C", value: "\(d.macros?.carbs ?? 0)g", color: .finesseAmber)
                        SmallBadge(label: "F", value: "\(d.macros?.fats ?? 0)g",  color: .finessePink)
                    }
                    .padding(.top, 3)
                }
            }
            .padding(11)
        }
    }
}

// MARK: - Screen 5: AI Coach

struct CoachView: View {
    @EnvironmentObject var api: FinesseAPI

    var body: some View {
        ZStack {
            Color.finesseBg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 5) {
                FinesseScreenHeader(icon: "brain.head.profile", title: "AI Coach", color: .finesseAccent)

                Divider().background(Color.finesseDivider)

                // Tip card
                Text(api.coachTip)
                    .font(.system(size: 10))
                    .foregroundColor(.finesseTextSec)
                    .lineLimit(4)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.finesseCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.finesseAccent.opacity(0.20), lineWidth: 0.5)
                    )
                    .cornerRadius(8)

                Button(action: { api.fetchCoachTip() }) {
                    Label("Refresh tip", systemImage: "arrow.clockwise")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.finesseAccent)
                }
                .buttonStyle(PlainButtonStyle())

                // XP badge
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.finesseAmber)
                    
                    let level = api.dashboard?.gamification?.level ?? 1
                    let xp = api.dashboard?.gamification?.xpTotal ?? 0
                    
                    Text("Level \(level) · \(xp) XP")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.finesseAccentEnd)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(Color.finesseAccent.opacity(0.10))
                .cornerRadius(7)
            }
            .padding(11)
        }
    }
}

// MARK: - Reusable Components

struct FinesseScreenHeader: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(color.opacity(0.15))
                    .frame(width: 22, height: 22)
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(color)
            }
            Text(title)
                .font(.system(size: 11, weight: .black))
                .foregroundColor(color)
        }
    }
}

struct MiniStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.finesseTextPrim)
            Text(label)
                .font(.system(size: 7))
                .foregroundColor(.finesseTextHint)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(Color.finesseCard)
        .cornerRadius(8)
    }
}

struct SmallBadge: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 7))
                .foregroundColor(.finesseTextHint)
            Text(value)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(Color.finesseCard)
        .cornerRadius(7)
    }
}

struct FinesseProgressBar: View {
    let value: Double
    let max: Double
    let color: Color

    var progress: Double { min(value / max, 1.0) }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.finesseCard)
                    .frame(height: 4)
                RoundedRectangle(cornerRadius: 3)
                    .fill(color)
                    .frame(width: geo.size.width * progress, height: 4)
            }
        }
        .frame(height: 4)
    }
}