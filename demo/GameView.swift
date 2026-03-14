import SwiftUI
import Combine

// MARK: - 1. 遊戲定義
enum ActionType: String, CaseIterable {
    case study = "念書"
    case social = "與朋友出門"
    case rest = "休息"
    case cheat = "作弊"
}

enum EndingType: String, CaseIterable, Identifiable {
    case genius = "超級學霸"
    case passing = "平安度過"
    case borderline = "低空飛過"
    case failure = "來年再見"
    case loveTogether = "互助互愛"
    case failTogether = "重修路上有你有我"
    case abandon = "拋棄"
    case betray = "背叛者"
    case cheat = "作弊成功"
    case failedCheat = "無人在乎的作弊者"
    
    var id: String { self.rawValue }
    var imageName: String {
            return self.rawValue
        }
}

// MARK: - 2. 持久化儲存管理器
class EndingManager: ObservableObject {
    @Published var unlockedEndings: Set<String> = []
    private let saveKey = "UnlockedEndingsKey"
    
    init() {
        if let saved = UserDefaults.standard.stringArray(forKey: saveKey) {
            unlockedEndings = Set(saved)
        }
    }
    
    func unlock(_ ending: EndingType) {
        unlockedEndings.insert(ending.rawValue)
        UserDefaults.standard.set(Array(unlockedEndings), forKey: saveKey)
    }

    // 🌟 新增：一鍵清除所有結局
    func clearAll() {
        unlockedEndings.removeAll()
        UserDefaults.standard.removeObject(forKey: saveKey)
    }
}

// MARK: - 3. 遊戲邏輯中心 (地獄平衡版)
class GameViewModel: ObservableObject {
    @Published var day: Int = 1
    @Published var timeSlot: Int = 1
    @Published var energy: Int = 90
    @Published var grade: Int = 30
    @Published var friendBond: Int = 10
    @Published var socialCount: Int = 0
    @Published var hasCheated: Bool = false
    @Published var isGameOver: Bool = false
    @Published var hasShownWarning: Bool = false
    @Published var isWarningVisible: Bool = false // 👈 新增：控制當前警告是否「顯示中」
    
    let maxDays = 7
    let socialLimit = 9
    
    var timeSlotName: String { ["", "早上", "下午", "晚上"][timeSlot] }

    // 檢查警告邏輯
    func triggerWarningIfNeeded() {
        if socialCount >= 7 && socialCount <= 8 && !hasShownWarning {
            isWarningVisible = true
            hasShownWarning = true // 標記為已提醒過
            
            // 3秒後自動消失
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation { self.isWarningVisible = false }
            }
        }
    }

    func performAction(_ action: ActionType, unlockManager: EndingManager) {
        // 玩家進行下一個動作時，警告立即消失
        isWarningVisible = false
        
        if action == .study && energy < 20 { return }
        if action == .social && energy < 12 { return }
        
        withAnimation(.spring()) {
            switch action {
            case .study:
                let baseGain = Double.random(in: 12...15)
                let multiplier = 1.0 - (Double(grade) / 130.0)
                grade = min(100, grade + max(1, Int(baseGain * multiplier)))
                energy -= 20
                if friendBond > 60 { friendBond = min(100, friendBond + 1) }
            case .social:
                friendBond = min(100, friendBond + Int.random(in: 10...14))
                socialCount += 1
                energy -= 12
                triggerWarningIfNeeded() // 👈 每次社交後檢查是否要出警告
            case .rest:
                energy = min(100, energy + 40)
            case .cheat:
                hasCheated = true
                grade = (socialCount <= socialLimit) ? 80 : 40
                isGameOver = true
                unlockManager.unlock(getEnding())
                return
            }
            
            if timeSlot < 3 { timeSlot += 1 } else {
                if day < maxDays { day += 1; timeSlot = 1 } else {
                    isGameOver = true
                    unlockManager.unlock(getEnding())
                }
            }
        }
    }
    
    func resetGame() {
        day = 1; timeSlot = 1; energy = 90; grade = 30;
        friendBond = 10; socialCount = 0; hasCheated = false; isGameOver = false; hasShownWarning = false; isWarningVisible = false
    }

    func getEnding() -> EndingType {
        let friendPassed = (socialCount <= socialLimit)
        if hasCheated {
            return (grade < 60 && !friendPassed) ? .failedCheat : .cheat
        }
        if friendBond >= 65 {
            if grade >= 60 { return friendPassed ? .loveTogether : .betray }
            else { return friendPassed ? .abandon : .failTogether }
        } else {
            if grade >= 95 { return .genius }
            if grade >= 75 { return .passing }
            if grade >= 60 { return .borderline }
            return .failure
        }
    }
}

// MARK: - 4. 核心導航與頁面
struct MainEntryView: View {
    @State private var currentViewState: AppState = .home
    @StateObject var endingManager = EndingManager()
    
    enum AppState { case home, playing, gallery, intro }
    
    var body: some View {
        ZStack {
            Color(hex: "F8F9FA").ignoresSafeArea()
            switch currentViewState {
            case .home: HomeView(state: $currentViewState)
            case .playing: GameView(state: $currentViewState, endingManager: endingManager)
            case .gallery: GalleryView(state: $currentViewState, endingManager: endingManager)
            case .intro: IntroView(state: $currentViewState)
            }
        }
    }
}

// --- 主首頁 ---
struct HomeView: View {
    @Binding var state: MainEntryView.AppState
    @State private var appear = false // 用於開場動畫
    
    var body: some View {
        ZStack {
            DormNightBackground()
            
            VStack(spacing: 60) {
                Spacer()
                
                // --- 標題區域 ---
                VStack(spacing: 30) {
                    // 1. 取代 Emoji：改用極簡線條符號 + 圓環裝飾
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                            .frame(width: 100, height: 100)
                        
                        // 這裡使用 SF Symbol，看起來比 Emoji 專業很多
                        Image(systemName: "doc.text") // 象徵考卷
                            .font(.system(size: 40, weight: .ultraLight))
                            .foregroundColor(.white.opacity(0.8))
                            .shadow(color: .orange.opacity(0.3), radius: 10) // 淡淡的檯燈餘光
                    }
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : -20)
                    
                    // 2. 主標題排版優化
                    VStack(spacing: 15) {
                        Text("期末衝刺大作戰")
                            .font(.system(size: 38, weight: .thin)) // 使用更細的字體
                            .foregroundColor(.white)
                            .tracking(8) // 增加字距，提升呼吸感
                        
                        // 裝飾用小細線
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, .white.opacity(0.3), .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(width: 150, height: 0.5)
                        
                        Text("你能臨急抱佛腳，通過期末考嗎？")
                            .font(.system(size: 14, weight: .light))
                            .foregroundColor(.white.opacity(0.5))
                            .tracking(2)
                    }
                    .opacity(appear ? 1 : 0)
                }
                
                // --- 按鈕區域 ---
                VStack(spacing: 20) {
                    GlassMenuButton(title: "開始遊戲") { state = .playing }
                    GlassMenuButton(title: "遊戲簡介") { state = .intro }
                    GlassMenuButton(title: "結局解鎖") { state = .gallery }
                }
                .padding(.horizontal, 60)
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 20)
                
                Spacer()
            }
        }
        .onAppear {
            // 開場淡入動畫，增加高級感
            withAnimation(.easeOut(duration: 1.2)) {
                appear = true
            }
        }
    }
}

// --- 遊戲簡介 ---
struct IntroView: View {
    @Binding var state: MainEntryView.AppState
    var body: some View {
        ZStack {
            DormNightBackground()
            
            VStack(spacing: 25) {
                Text("遊戲簡介")
                    .font(.system(size: 22, weight: .light)).tracking(5)
                    .foregroundColor(.white)
                    .padding(.top, 60)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // 你的原有文本內容
                        Text("""
                        作為一個大學生，當然要盡情享樂啊⋯⋯
                        讀書什麼的，明天再說吧！
                        等等？你說什麼？還有一周就期末考了？
                        
                        這是一場為期 7 天、共 21 個時段的期末生存戰。
                        
                        你必須在「學業」與「友誼」之間取得平衡：
                        是要認真讀書呢？還是依舊要和朋友出去玩呢？
                        是要創造奇蹟衝到最高分？還是及格就好？
                        還是說⋯⋯還有除了讀書之外的方法？！
                        
                        努力解鎖 8 種結局吧和 2 種隱藏結局吧！
                        """)
                        .font(.system(size: 17))
                        .lineSpacing(10)
                        .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(30)
                }
                .background(.ultraThinMaterial)
                .cornerRadius(20)
                .padding(.horizontal, 30)
                
                GlassMenuButton(title: "我了解了") { state = .home }
                    .padding(.horizontal, 60)
                    .padding(.bottom, 40)
            }
        }
    }
}

// --- 修正後的結局圖鑑 ---
struct GalleryView: View {
    @Binding var state: MainEntryView.AppState
    @ObservedObject var endingManager: EndingManager
    @State private var showConfirmDelete = false
    
    var body: some View {
        ZStack {
            // 1. 底層動態背景
            DormNightBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 2. 修正後的 Header (固定高度，內容精確居中)
                ZStack {
                    Color.black.opacity(0.2)
                        .background(.ultraThinMaterial)
                        .ignoresSafeArea(edges: .top)
                    
                    // 動態計算總數，避免出現 11/10
                    Text("結局圖鑑 (\(endingManager.unlockedEndings.count)/\(EndingType.allCases.count))")
                        .font(.system(size: 17, weight: .light)).tracking(2)
                        .foregroundColor(.white)
                    
                    HStack {
                        Button(action: { state = .home }) {
                            Image(systemName: "chevron.left")
                                .foregroundColor(.white)
                                .padding()
                        }
                        Spacer()
                        // 清除按鈕
                        Button(action: { showConfirmDelete = true }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red.opacity(0.7))
                                .padding()
                        }
                    }
                }
                .frame(height: 60) // 👈 強制 Header 高度固定
                
                // 3. 🌟 使用 ScrollView 取代 List，保證內容絕對看得到
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(EndingType.allCases) { ending in
                            let isUnlocked = endingManager.unlockedEndings.contains(ending.rawValue)
                            
                            // 結局列組件
                            HStack(spacing: 15) {
                                if isUnlocked {
                                    Image(ending.imageName)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 80, height: 50)
                                        .cornerRadius(6)
                                        .clipped()
                                } else {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.white.opacity(0.05))
                                        .frame(width: 80, height: 50)
                                        .overlay(
                                            Image(systemName: "lock.fill")
                                                .font(.caption2)
                                                .foregroundColor(.white.opacity(0.2))
                                        )
                                }
                                
                                Text(isUnlocked ? ending.rawValue : "未知結局")
                                    .font(.system(size: 16, weight: .light))
                                    .foregroundColor(isUnlocked ? .white : .white.opacity(0.3))
                                
                                Spacer()
                            }
                            .padding(12)
                            .background(
                                Color.white.opacity(0.05)
                                    .background(.ultraThinMaterial)
                            )
                            .cornerRadius(10)
                        }
                    }
                    .padding(20)
                }
            }
        }
        .confirmationDialog("確定要清除所有紀錄嗎？", isPresented: $showConfirmDelete, titleVisibility: .visible) {
            Button("全部刪除", role: .destructive) { endingManager.clearAll() }
            Button("取消", role: .cancel) {}
        }
    }
}

// --- 遊戲視圖 ---
struct GameView: View {
    @Binding var state: MainEntryView.AppState
    @ObservedObject var endingManager: EndingManager
    @StateObject private var vm = GameViewModel()
    
    var body: some View {
        ZStack {
            if !vm.isGameOver {
                GeometryReader { geometry in
                    ZStack {
                        // 1. 背景圖
                        Image("遊戲背景")
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .blur(radius: 2)
                            .scaleEffect(1.05)
                            .clipped()
                            .ignoresSafeArea()

                        // 2. 休息 (座標微調)
                        ActionHotspot(title: "休息", icon: "bed.double.fill", vm: vm, action: .rest, unlockManager: endingManager)
                            .position(x: geometry.size.width * 0.6, y: geometry.size.height * 0.12)

                        // 3. 念書 (座標微調)
                        ActionHotspot(title: "念書", icon: "book.fill", vm: vm, action: .study, unlockManager: endingManager)
                            .position(x: geometry.size.width * 0.5, y: geometry.size.height * 0.45)

                        // 4. 與朋友出門 + 🌟 成績警告
                        ActionHotspot(title: "與朋友出門", icon: "figure.walk", vm: vm, action: .social, unlockManager: endingManager)
                            .position(x: geometry.size.width * 0.25, y: geometry.size.height * 0.72)
                            .overlay {
                                // 修正警告顯示邏輯，確保它在按鈕相對位置正確
                                if vm.isWarningVisible {
                                    Text("朋友成績岌岌可危")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(8)
                                        .background(Color.red.opacity(0.8))
                                        .cornerRadius(8)
                                        // 使用 offset 而非 position，避免干擾按鈕座標
                                        .offset(x: 40, y: 180)
                                        .transition(.opacity)
                                }
                            }

                        // 5. 🌟 重新加入：作弊按鈕 (當好感度 >= 80 時才出現在抽屜位置)
                        if vm.friendBond >= 80 {
                            ActionHotspot(title: "作弊", icon: "eye.trianglebadge.exclamationmark.fill", vm: vm, action: .cheat, unlockManager: endingManager)
                                .position(x: geometry.size.width * 0.75, y: geometry.size.height * 0.6)
                                .transition(.scale.combined(with: .opacity))
                        }

                        // 6. 底部狀態資訊欄
                        VStack {
                            Spacer()
                            BottomStatusBar(vm: vm, state: $state)
                        }
                    }
                }
                .ignoresSafeArea()
            } else {
                // 結局頁面
                ResultView(vm: vm, state: $state)
                    .ignoresSafeArea()
            }
        }
    }
}

struct ActionHotspot: View {
    let title: String
    let icon: String
    @ObservedObject var vm: GameViewModel
    let action: ActionType
    let unlockManager: EndingManager
    
    var body: some View {
        Button(action: {
            vm.performAction(action, unlockManager: unlockManager)
        }) {
            VStack(spacing: 10) {
                // --- 放大後的圖示圓圈 ---
                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.6)) // 👈 增加深色背景透明度 (更紮實)
                        .background(
                            Circle()
                                .stroke(Color.white.opacity(0.8), lineWidth: 2) // 👈 加強白色邊框
                        )
                        .frame(width: 65, height: 65) // 👈 從 50 放大到 65
                    
                    Image(systemName: icon)
                        .font(.system(size: 28, weight: .medium)) // 👈 圖示放大
                        .foregroundColor(.white)
                }
                
                // --- 放大後的文字標籤 ---
                Text(title)
                    .font(.system(size: 16, weight: .medium)) // 👈 字體放大
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        Color.black.opacity(0.7) // 👈 文字背板更黑、更不透明，保證看清楚
                            .cornerRadius(8)
                    )
            }
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.3 : 1.0)
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5) // 👈 增加投影
    }
    
    var isDisabled: Bool {
        if action == .study && vm.energy < 20 { return true }
        if action == .social && vm.energy < 12 { return true }
        return false
    }
}

struct BottomStatusBar: View {
    @ObservedObject var vm: GameViewModel
    @Binding var state: MainEntryView.AppState
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("第 \(vm.day) 天").font(.system(size: 20, weight: .light))
                Text(vm.timeSlotName).font(.system(size: 20, weight: .medium))
                Spacer()
            }
            .foregroundColor(.white)
            
            // 平均分佈各項數值
            HStack(spacing: 0) {
                StatColumn(label: "成績", value: vm.grade)
                StatColumn(label: "好感", value: vm.friendBond)
                StatColumn(label: "體力", value: vm.energy)
            }
        }
        .padding(35)
        .background(
            Color.black.opacity(0.6)
                .background(.ultraThinMaterial)
                .cornerRadius(30, corners: [.topLeft, .topRight])
        )
    }
}

// 抽取出來的子視圖，方便平均分佈
struct StatColumn: View {
    let label: String
    let value: Int
    var body: some View {
        VStack(alignment: .center, spacing: 5) {
            Text(label).font(.caption).foregroundColor(.white.opacity(0.6))
            Text("\(value)").font(.system(size: 28, weight: .thin, design: .serif)).foregroundColor(.white)
        }
        .frame(maxWidth: .infinity) // 👈 關鍵：讓每個 Column 佔據相等寬度
    }
}

struct CompactStatView: View {
    let label: String; let value: Int; let max: Int; let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.system(size: 10)).foregroundColor(.white.opacity(0.6))
                Spacer()
                Text("\(value)").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
            }
            ProgressView(value: Double(value), total: Double(max))
                .tint(color)
                .scaleEffect(x: 1, y: 0.5, anchor: .center)
        }
        .frame(maxWidth: .infinity)
    }
}

// --- 漂亮的結局結算頁面 (保留漂亮數值框與完整描述) ---
struct ResultView: View {
    @ObservedObject var vm: GameViewModel
    @Binding var state: MainEntryView.AppState
    
    // 0: 開場白, 1: 結局感言, 2: 數據結算, 3: 最終結局名稱
    @State private var resultDisplayStage: Int = 0
    
    var body: some View {
        let ending = vm.getEnding()
        
        GeometryReader { geometry in
            ZStack {
                // 1. 底色
                Color.black.ignoresSafeArea()

                // 2. CG 圖片
                Image(ending.imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    // 在第一句開場白時，模糊度調高一點 (10)，增加朦朧感
                    .blur(radius: resultDisplayStage == 0 ? 4 : 2)
                    .scaleEffect(1.05)
                    .clipped()
                
                // 3. 深色電影感遮罩
                LinearGradient(
                    gradient: Gradient(colors: [.clear, .black.opacity(0.8)]),
                    startPoint: .top,
                    endPoint: .bottom
                )

                // 4. 文遊風格對話區域
                VStack(spacing: 0) {
                    Spacer()
                    
                    VStack(alignment: .leading, spacing: 15) {
                        // --- 頂部階段標籤 ---
                        Text(stageLabel)
                            .font(.system(size: 12, weight: .light)).tracking(3)
                            .foregroundColor(.white.opacity(0.4))
                        
                        // --- 動態內容區域 ---
                        ZStack(alignment: .leading) {
                            if resultDisplayStage == 0 {
                                // 🌟 新增：開場白階段
                                Text("期末考結束了。")
                                    .font(.system(size: 17, weight: .light))
                                    .foregroundColor(.white)
                                    .transition(.opacity)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                
                            } else if resultDisplayStage == 1 {
                                // 階段 1：顯示結局感言
                                Text(getDesc(ending))
                                    .font(.system(size: 17))
                                    .lineSpacing(8)
                                    .foregroundColor(.white.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .transition(.opacity)
                                
                            } else if resultDisplayStage == 2 {
                                // 階段 2：顯示成績與好感度
                                HStack(spacing: 50) {
                                    ResultStatBox(label: "期末成績", value: "\(vm.grade)")
                                    ResultStatBox(label: "友人好感", value: "\(vm.friendBond)")
                                }
                                .transition(.asymmetric(insertion: .opacity, removal: .opacity))
                                
                            } else if resultDisplayStage == 3 {
                                // 階段 3：宣佈結局名稱
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("達成結局")
                                        .font(.system(size: 22, weight: .light))
                                        .foregroundColor(.white.opacity(0.6))
                                    Text(ending.rawValue)
                                        .font(.system(size: 22))
                                        .foregroundColor(.white)
                                }
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        .frame(minHeight: 100) // 稍微加高，確保文字切換時穩定
                        
                        // --- 底部提示 ---
                        HStack {
                            Spacer()
                            Text(resultDisplayStage == 3 ? "點擊回到主頁" : "點擊繼續 ▶")
                                .font(.system(size: 12, weight: .thin))
                                .foregroundColor(.white.opacity(0.3))
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.vertical, 20)
                    .frame(width: geometry.size.width)
                    .background(
                        Color.black.opacity(0.4)
                            .background(.ultraThinMaterial)
                            .cornerRadius(25, corners: [.topLeft, .topRight])
                    )
                }
            }
        }
        .ignoresSafeArea()
        .onTapGesture {
            handleTap()
        }
    }
    
    // 階段標籤翻譯
    var stageLabel: String {
        switch resultDisplayStage {
        case 0: return "狀態記錄"
        case 1: return "結局感言"
        case 2: return "數據結算"
        default: return "最終結局"
        }
    }
    
    private func handleTap() {
        withAnimation(.easeInOut(duration: 0.8)) { // 增加一點點動畫時長，讓氛圍更沉穩
            if resultDisplayStage < 3 {
                resultDisplayStage += 1
            } else {
                state = .home
            }
        }
    }

    // 注意：請確保 getDesc 和 ResultStatBox 仍然定義在 ResultView 內部或可存取範圍內
}

    


// 輔助組件：極簡風格數據顯示
struct ResultStatBox: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white.opacity(0.5))
            Text(value)
                .font(.system(size: 26, weight: .thin, design: .serif))
                .foregroundColor(.white)
        }
    }
}
    
    func getDesc(_ type: EndingType) -> String {
            switch type {
            case .genius: return "你獲得95 分以上的極致表現！這週你幾乎捨棄了所有社交，專心為了成績衝刺。"
            case .passing: return "你的成績優良。在繁重的學業壓力下，你依然保持了高水準。"
            case .borderline: return "60 分萬歲！雖然過程極度驚險，但你守住了學分。"
            case .failure: return "你的成績不及格...看來這週玩得太兇，明年教室再見了。"
            case .failedCheat: return "你冒著風險作弊，結果抄到了一份同樣不及格的答案。連教授都懶得抓你，這就是徹頭徹尾的失敗..."
            case .cheat: return "你靠著朋友的強力助攻拿到了高分，但這份成績單讓你感到一絲心虛。"
            case .loveTogether: return "你達成了完美的平衡！兩人成績與友誼雙豐收。"
            case .betray: return "你自己及格了，但朋友因為陪你玩被當了，多少有點心虛和愧疚。"
            case .failTogether: return "你們兩個人都玩瘋了，至少有個重修的伴？"
            case .abandon: return "朋友及格了，而你可憐地看著對方，但他現在也愛莫能助了。"
            }
        }

// MARK: - 5. 基礎組件
struct StatusCard: View {
    let title: String; let value: Int; let icon: String; let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).font(.system(size: 14)).foregroundColor(color)
            Text("\(value)").font(.system(size: 24, weight: .bold, design: .rounded))
            Text(title).font(.system(size: 10)).foregroundColor(.secondary)
        }
        .padding(12).frame(maxWidth: .infinity).background(Color.white).cornerRadius(15).shadow(color: .black.opacity(0.03), radius: 5)
    }
}

struct ResultValue: View {
    let label: String; let value: String; let color: Color
    var body: some View {
        VStack {
            Text(label).font(.caption).foregroundColor(.secondary)
            Text(value).font(.system(size: 40, weight: .bold)).foregroundColor(color)
        }
    }
}

struct MenuButton: View {
    let title: String; let color: Color; let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).bold().frame(maxWidth: .infinity).padding().background(color).foregroundColor(.white).cornerRadius(15)
        }
    }
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

// 1. 自定義形狀，支援選擇特定角落
struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

// 2. 擴充 View，讓你可以直接呼叫 .cornerRadius(radius, corners: [...])
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

// MARK: - 高質感通用組件 (解決 Scope 報錯)

// 1. 深夜宿舍氛圍背景 (檯燈暖色調)
struct DormNightBackground: View {
    // 1. 定義光點的隨機位置狀態
    @State private var orangePos = CGPoint(x: 0, y: 0)
    @State private var bluePos = CGPoint(x: 0, y: 0)
    
    // 2. 設定計時器，每 4-6 秒隨機變換一次方向
    let timer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(hex: "121214").ignoresSafeArea()
                
                // 暖橘色不規則光點
                Circle()
                    .fill(Color.orange.opacity(0.35))
                    .frame(width: 360, height: 360)
                    .blur(radius: 70)
                    .offset(x: orangePos.x, y: orangePos.y)
                    .animation(.easeInOut(duration: 15), value: orangePos) // 👈 平滑滑向隨機點
                
                // 幽藍色不規則光點
                Circle()
                    .fill(Color.blue.opacity(0.25))
                    .frame(width: 150, height: 150)
                    .blur(radius: 70)
                    .offset(x: bluePos.x, y: bluePos.y)
                    .animation(.easeInOut(duration: 10), value: bluePos) // 👈 給予不同的速度更有層次
            }
            .onAppear { updatePositions(in: geometry.size) }
            .onReceive(timer) { _ in
                updatePositions(in: geometry.size)
            }
        }
        .ignoresSafeArea()
    }
    
    // 3. 隨機座標產生邏輯
    private func updatePositions(in size: CGSize) {
        let width = size.width / 2
        let height = size.height / 2
        
        // 在螢幕範圍內隨機取值
        orangePos = CGPoint(
            x: CGFloat.random(in: -width...width),
            y: CGFloat.random(in: -height...height)
        )
        bluePos = CGPoint(
            x: CGFloat.random(in: -width...width),
            y: CGFloat.random(in: -height...height)
        )
    }
}

// 2. 磨砂玻璃選單按鈕
struct GlassMenuButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 18, weight: .light))
                .tracking(2)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                // 1. 降低底色白度，讓 Material 的模糊感直接呈現
                .background(
                    Color.white.opacity(0.01)
                        .background(.ultraThinMaterial)
                )
                .cornerRadius(15)
                // 2. 降低邊框亮度，讓它看起來像玻璃的物理邊緣而非白線
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                )
        }
        // 3. 增加一點點非常淡的陰影，讓透明按鈕在動態背景上仍有層次
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}
