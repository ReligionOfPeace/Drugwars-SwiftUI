import SwiftUI
import Combine

// MARK: - Game Engine (TI-83 Logic)

struct Drug: Identifiable {
    let id: Int
    let name: String
}

let ALL_DRUGS: [Drug] = [
    Drug(id: 0, name: "COCAINE"),
    Drug(id: 1, name: "HEROINE"),
    Drug(id: 2, name: "ACID"),
    Drug(id: 3, name: "WEED"),
    Drug(id: 4, name: "SPEED"),
    Drug(id: 5, name: "LUDES")
]

let LOCATIONS = [
    "BRONX", "GHETTO", "CENTRAL PARK",
    "MANHATTAN", "CONEY ISLAND", "BROOKLYN"
]

enum ScreenState {
    case intro
    case eventBanner
    case mainMenu
    case prices
    case trenchcoat
    case buySelectDrug
    case buyQuantity(drugIndex: Int)
    case sellSelectDrug
    case sellQuantity(drugIndex: Int)
    case jetSelect
    case loanSharkMenu
    case loanRepay
    case loanBorrow
    case bankMenu
    case bankDeposit
    case bankWithdraw
    case eventPromptCoat
    case eventPromptGun(gunName: String)
    case policeChase(pigs: Int)
    case gameOver(died: Bool)
}

class DrugWarsEngine: ObservableObject {
    @Published var cash: Int = 2000
    @Published var debt: Int = 5500
    @Published var bank: Int = 0
    @Published var day: Int = 1
    @Published var capacity: Int = 100
    @Published var guns: Int = 0
    @Published var damage: Int = 0
    @Published var locationIndex: Int = 0
    
    @Published var inventory: [Int] = [0, 0, 0, 0, 0, 0]
    @Published var prices: [Int] = [0, 0, 0, 0, 0, 0]
    
    @Published var screen: ScreenState = .intro
    @Published var statusLines: [String] = []
    @Published var inputBuffer: String = ""
    
    var usedSpace: Int {
        inventory.reduce(0, +)
    }
    
    var freeSpace: Int {
        capacity - usedSpace
    }
    
    init() {
        resetGame()
    }
    
    func resetGame() {
        cash = 2000
        debt = 5500
        bank = 0
        day = 1
        capacity = 100
        guns = 0
        damage = 0
        locationIndex = 0
        inventory = [0, 0, 0, 0, 0, 0]
        inputBuffer = ""
        screen = .intro
    }
    
    func startGame() {
        generatePricesAndEvents(isFirstDay: true)
    }
    
    func generatePricesAndEvents(isFirstDay: Bool = false) {
        prices[0] = Int.random(in: 16000...28000)
        prices[1] = Int.random(in: 5000...12000)
        prices[2] = Int.random(in: 10...44) * 100
        prices[3] = Int.random(in: 33...75) * 10
        prices[4] = Int.random(in: 7...22) * 10
        prices[5] = Int.random(in: 1...5) * 10
        
        if isFirstDay {
            screen = .mainMenu
            return
        }
        
        let event = Int.random(in: 0...20)
        statusLines = []
        
        if event == 1 {
            prices[1] = Int.random(in: 850...2000)
            statusLines = ["PIGS ARE SELLING", "CHEAP HEROINE!"]
            screen = .eventBanner
        } else if event == 2 {
            prices[1] = Int.random(in: 18000...43000)
            statusLines = ["ADDICTS BUYING", "HEROINE AT HIGH", "PRICES!"]
            screen = .eventBanner
        } else if event == 3 {
            prices[0] = Int.random(in: 80000...140000)
            statusLines = ["BIG COKE BUST!", "PRICES ARE", "OUTRAGEOUS!"]
            screen = .eventBanner
        } else if event == 4 {
            cash = (cash / 3) * 2
            statusLines = ["MUGGED IN SUBWAY!", "LOST 1/3 OF YOUR", "CASH!"]
            screen = .eventBanner
        } else if event == 5 && cash >= 300 {
            screen = .eventPromptCoat
        } else if event == 6 && cash >= 500 {
            let gun = Bool.random() ? "BARRETTA" : "SAT. NIGHT SPEC."
            screen = .eventPromptGun(gunName: gun)
        } else if event == 7 {
            let foundAmt = Int.random(in: 1...7)
            let idx = Int.random(in: 0...5)
            if freeSpace >= foundAmt {
                inventory[idx] += foundAmt
                statusLines = ["FOUND \(foundAmt) \(ALL_DRUGS[idx].name)", "ON A DEAD DUDE", "IN THE SUBWAY!"]
                screen = .eventBanner
            } else {
                screen = .mainMenu
            }
        } else if event >= 8 && event <= 10 && usedSpace >= 50 {
            let pigs = Int.random(in: 2...5)
            statusLines = ["OFFICER HARDASS", "& \(pigs) PIGS CHASING!"]
            screen = .policeChase(pigs: pigs)
        } else {
            screen = .mainMenu
        }
    }
    
    // MARK: - Keypad Input Handling
    
    func pressDigit(_ digit: Int) {
        switch screen {
        case .mainMenu:
            handleMainMenu(digit)
        case .buySelectDrug:
            if digit >= 1 && digit <= 6 {
                inputBuffer = ""
                screen = .buyQuantity(drugIndex: digit - 1)
            } else if digit == 0 {
                screen = .mainMenu
            }
        case .sellSelectDrug:
            if digit >= 1 && digit <= 6 {
                let idx = digit - 1
                if inventory[idx] > 0 {
                    inputBuffer = ""
                    screen = .sellQuantity(drugIndex: idx)
                } else {
                    statusLines = ["YOU HAVE NO", "\(ALL_DRUGS[idx].name)!"]
                    screen = .eventBanner
                }
            } else if digit == 0 {
                screen = .mainMenu
            }
        case .jetSelect:
            if digit >= 1 && digit <= 6 {
                travelTo(digit - 1)
            } else if digit == 0 {
                screen = .mainMenu
            }
        case .loanSharkMenu:
            if digit == 1 { inputBuffer = ""; screen = .loanRepay }
            else if digit == 2 { inputBuffer = ""; screen = .loanBorrow }
            else if digit == 0 { screen = .mainMenu }
        case .bankMenu:
            if digit == 1 { inputBuffer = ""; screen = .bankDeposit }
            else if digit == 2 { inputBuffer = ""; screen = .bankWithdraw }
            else if digit == 0 { screen = .mainMenu }
        case .eventPromptCoat:
            if digit == 1 {
                capacity += 10
                cash -= 200
                statusLines = ["COAT EXPANDED TO", "\(capacity) UNITS!"]
                screen = .eventBanner
            } else if digit == 2 {
                screen = .mainMenu
            }
        case .eventPromptGun(let gunName):
            if digit == 1 {
                guns += 1
                cash -= 400
                capacity -= 5
                statusLines = ["BOUGHT \(gunName)", "(-5 COAT SPACE)"]
                screen = .eventBanner
            } else if digit == 2 {
                screen = .mainMenu
            }
        case .policeChase(let pigs):
            handlePoliceChase(choice: digit, pigs: pigs)
        case .buyQuantity, .sellQuantity, .loanRepay, .loanBorrow, .bankDeposit, .bankWithdraw:
            if inputBuffer.count < 8 {
                inputBuffer.append("\(digit)")
            }
        default:
            break
        }
    }
    
    func pressEnter() {
        switch screen {
        case .intro:
            startGame()
        case .eventBanner, .prices, .trenchcoat:
            screen = .mainMenu
        case .buyQuantity(let idx):
            let amt = Int(inputBuffer) ?? 0
            let maxAfford = prices[idx] > 0 ? cash / prices[idx] : 0
            let maxBuy = min(maxAfford, freeSpace)
            if amt > 0 && amt <= maxBuy {
                cash -= amt * prices[idx]
                inventory[idx] += amt
            }
            inputBuffer = ""
            screen = .mainMenu
        case .sellQuantity(let idx):
            let amt = Int(inputBuffer) ?? 0
            if amt > 0 && amt <= inventory[idx] {
                inventory[idx] -= amt
                cash += amt * prices[idx]
            }
            inputBuffer = ""
            screen = .mainMenu
        case .loanRepay:
            let amt = Int(inputBuffer) ?? 0
            if amt > 0 && amt <= cash && amt <= debt {
                cash -= amt
                debt -= amt
            }
            inputBuffer = ""
            screen = .mainMenu
        case .loanBorrow:
            let amt = Int(inputBuffer) ?? 0
            if amt > 0 && amt <= 5000 {
                cash += amt
                debt += amt
            }
            inputBuffer = ""
            screen = .mainMenu
        case .bankDeposit:
            let amt = Int(inputBuffer) ?? 0
            if amt > 0 && amt <= cash {
                cash -= amt
                bank += amt
            }
            inputBuffer = ""
            screen = .mainMenu
        case .bankWithdraw:
            let amt = Int(inputBuffer) ?? 0
            if amt > 0 && amt <= bank {
                bank -= amt
                cash += amt
            }
            inputBuffer = ""
            screen = .mainMenu
        case .gameOver:
            resetGame()
        default:
            break
        }
    }
    
    func pressClear() {
        switch screen {
        case .buyQuantity, .sellQuantity, .loanRepay, .loanBorrow, .bankDeposit, .bankWithdraw:
            if !inputBuffer.isEmpty {
                inputBuffer.removeLast()
            } else {
                screen = .mainMenu
            }
        case .prices, .trenchcoat, .buySelectDrug, .sellSelectDrug, .jetSelect, .loanSharkMenu, .bankMenu:
            screen = .mainMenu
        default:
            break
        }
    }
    
    func fillMax() {
        switch screen {
        case .buyQuantity(let idx):
            let maxAfford = prices[idx] > 0 ? cash / prices[idx] : 0
            inputBuffer = "\(min(maxAfford, freeSpace))"
        case .sellQuantity(let idx):
            inputBuffer = "\(inventory[idx])"
        case .loanRepay:
            inputBuffer = "\(min(cash, debt))"
        case .loanBorrow:
            inputBuffer = "5000"
        case .bankDeposit:
            inputBuffer = "\(cash)"
        case .bankWithdraw:
            inputBuffer = "\(bank)"
        default:
            break
        }
    }
    
    private func handleMainMenu(_ choice: Int) {
        switch choice {
        case 1: screen = .prices
        case 2: screen = .trenchcoat
        case 3: screen = .buySelectDrug
        case 4: screen = .sellSelectDrug
        case 5: screen = .jetSelect
        case 6: screen = .loanSharkMenu
        case 7: screen = .bankMenu
        case 8: screen = .gameOver(died: false)
        default: break
        }
    }
    
    private func travelTo(_ dest: Int) {
        locationIndex = dest
        day += 1
        debt = Int(Double(debt) * 1.10)
        bank = Int(Double(bank) * 1.06)
        
        if day > 30 {
            screen = .gameOver(died: false)
        } else {
            generatePricesAndEvents()
        }
    }
    
    private func handlePoliceChase(choice: Int, pigs: Int) {
        var remainingPigs = pigs
        if choice == 1 { // RUN
            if Bool.random() {
                statusLines = ["YOU GOT AWAY!"]
                screen = .eventBanner
                return
            } else {
                var lines = ["CAN'T SHAKE THEM!"]
                if Int.random(in: 0...2) == 0 {
                    damage += 1
                    lines.append("YOU GOT HIT!")
                }
                if damage >= 10 {
                    screen = .gameOver(died: true)
                    return
                }
                statusLines = lines
                screen = .policeChase(pigs: remainingPigs)
            }
        } else if choice == 2 { // FIGHT
            if guns == 0 {
                statusLines = ["NO GUNS! MUST RUN!"]
                screen = .policeChase(pigs: remainingPigs)
                return
            }
            var lines: [String] = []
            if Bool.random() {
                remainingPigs -= 1
                lines.append("KILLED ONE! \(remainingPigs) LEFT")
            } else {
                lines.append("YOU MISSED!")
            }
            
            if remainingPigs <= 0 {
                let loot = Int.random(in: 750...2000)
                cash += loot
                statusLines = ["KILLED ALL PIGS!", "FOUND $\(loot)!"]
                screen = .eventBanner
                return
            }
            
            if Int.random(in: 0...2) == 0 {
                damage += 1
                lines.append("THEY SHOT YOU!")
            }
            if damage >= 10 {
                screen = .gameOver(died: true)
                return
            }
            statusLines = lines
            screen = .policeChase(pigs: remainingPigs)
        }
    }
}

// MARK: - TI-83 Calculator UI

struct ContentView: View {
    @StateObject private var game = DrugWarsEngine()
    
    // Classic TI-83 LCD Colors
    let lcdBackground = Color(red: 0.61, green: 0.67, blue: 0.55)
    let lcdPixel = Color(red: 0.11, green: 0.14, blue: 0.10)
    let bezelColor = Color(red: 0.22, green: 0.23, blue: 0.25)
    
    var body: some View {
        VStack(spacing: 16) {
            // Header Branding
            HStack {
                Text("TEXAS INSTRUMENTS")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.gray)
                Spacer()
                Text("TI-83")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 8)
            
            // LCD Screen Container
            VStack(alignment: .leading, spacing: 4) {
                // Top Status Bar
                HStack {
                    Text("DAY \(min(game.day, 30))/30")
                    Spacer()
                    Text(LOCATIONS[game.locationIndex])
                }
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .padding(.bottom, 2)
                
                Divider().background(lcdPixel)
                
                // Main LCD Content Area
                ScrollView {
                    VStack(alignment: .leading, spacing: 5) {
                        lcdScreenContent
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 190)
                
                Divider().background(lcdPixel)
                
                // Bottom Financial Bar
                HStack {
                    Text("CASH:$\(game.cash)")
                    Spacer()
                    Text("DEBT:$\(game.debt)")
                }
                .font(.system(size: 11, weight: .bold, design: .monospaced))
            }
            .padding(12)
            .background(lcdBackground)
            .foregroundColor(lcdPixel)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.black, lineWidth: 3)
            )
            
            // Calculator Keypad
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    calcButton("7", bg: .white, fg: .black) { game.pressDigit(7) }
                    calcButton("8", bg: .white, fg: .black) { game.pressDigit(8) }
                    calcButton("9", bg: .white, fg: .black) { game.pressDigit(9) }
                    calcButton("CLEAR", bg: Color(red: 0.15, green: 0.15, blue: 0.17), fg: .white) { game.pressClear() }
                }
                HStack(spacing: 8) {
                    calcButton("4", bg: .white, fg: .black) { game.pressDigit(4) }
                    calcButton("5", bg: .white, fg: .black) { game.pressDigit(5) }
                    calcButton("6", bg: .white, fg: .black) { game.pressDigit(6) }
                    calcButton("MAX", bg: Color(red: 0.25, green: 0.35, blue: 0.55), fg: .white) { game.fillMax() }
                }
                HStack(spacing: 8) {
                    calcButton("1", bg: .white, fg: .black) { game.pressDigit(1) }
                    calcButton("2", bg: .white, fg: .black) { game.pressDigit(2) }
                    calcButton("3", bg: .white, fg: .black) { game.pressDigit(3) }
                    calcButton("MENU", bg: Color(red: 0.15, green: 0.15, blue: 0.17), fg: .white) { game.screen = .mainMenu }
                }
                HStack(spacing: 8) {
                    calcButton("0", bg: .white, fg: .black) { game.pressDigit(0) }
                    calcButton("ENTER", bg: Color(red: 0.20, green: 0.45, blue: 0.65), fg: .white, wide: true) { game.pressEnter() }
                }
            }
        }
        .padding(20)
        .frame(width: 340, height: 500)
        .background(bezelColor)
        .onAppear {
            // Enable physical Mac keyboard input
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                if let chars = event.characters {
                    if let digit = Int(chars), digit >= 0 && digit <= 9 {
                        game.pressDigit(digit)
                        return nil
                    } else if event.keyCode == 36 || event.keyCode == 76 { // Return / Enter
                        game.pressEnter()
                        return nil
                    } else if event.keyCode == 51 || event.keyCode == 53 { // Delete / Esc
                        game.pressClear()
                        return nil
                    }
                }
                return event
            }
        }
    }
    
    @ViewBuilder
    var lcdScreenContent: some View {
        Group {
            switch game.screen {
            case .intro:
                Text("   * DRUGWARS *")
                    .fontWeight(.heavy)
                Text("PAY OFF YOUR $5500")
                Text("DEBT & MAKE AS MUCH")
                Text("CASH AS POSSIBLE IN")
                Text("30 DAYS.")
                Spacer().frame(height: 10)
                Text("PRESS [ENTER]...")
                
            case .eventBanner:
                ForEach(game.statusLines, id: \.self) { line in
                    Text(line).fontWeight(.bold)
                }
                Spacer().frame(height: 10)
                Text("PRESS [ENTER]...")
                
            case .mainMenu:
                Text("1:SEE PRICES")
                Text("2:TRENCHCOAT (\(game.usedSpace)/\(game.capacity))")
                Text("3:BUY")
                Text("4:SELL")
                Text("5:JET (NEXT DAY)")
                Text("6:LOAN SHARK")
                Text("7:BANK ($\(game.bank))")
                Text("8:QUIT")
                
            case .prices:
                Text("-- STREET PRICES --").fontWeight(.bold)
                ForEach(ALL_DRUGS) { drug in
                    HStack {
                        Text(drug.name)
                        Spacer()
                        Text("$\(game.prices[drug.id])")
                    }
                }
                Text("[ENTER] TO RETURN")
                
            case .trenchcoat:
                Text("-- TRENCHCOAT --").fontWeight(.bold)
                ForEach(ALL_DRUGS) { drug in
                    HStack {
                        Text(drug.name)
                        Spacer()
                        Text("\(game.inventory[drug.id])")
                    }
                }
                Text("GUNS: \(game.guns) | FREE: \(game.freeSpace)")
                
            case .buySelectDrug:
                Text("BUY WHICH DRUG?").fontWeight(.bold)
                ForEach(ALL_DRUGS) { drug in
                    Text("\(drug.id + 1):\(drug.name) ($\(game.prices[drug.id]))")
                }
                Text("0:CANCEL")
                
            case .buyQuantity(let idx):
                let maxAfford = game.prices[idx] > 0 ? game.cash / game.prices[idx] : 0
                let maxBuy = min(maxAfford, game.freeSpace)
                Text("BUY \(ALL_DRUGS[idx].name)").fontWeight(.bold)
                Text("PRICE: $\(game.prices[idx])")
                Text("CAN BUY MAX: \(maxBuy)")
                Text("AMOUNT: \(game.inputBuffer)_")
                Text("[MAX] OR [ENTER]")
                
            case .sellSelectDrug:
                Text("SELL WHICH DRUG?").fontWeight(.bold)
                ForEach(ALL_DRUGS) { drug in
                    Text("\(drug.id + 1):\(drug.name) (HAVE:\(game.inventory[drug.id]))")
                }
                Text("0:CANCEL")
                
            case .sellQuantity(let idx):
                Text("SELL \(ALL_DRUGS[idx].name)").fontWeight(.bold)
                Text("PRICE: $\(game.prices[idx])")
                Text("YOU HAVE: \(game.inventory[idx])")
                Text("AMOUNT: \(game.inputBuffer)_")
                Text("[MAX] OR [ENTER]")
                
            case .jetSelect:
                Text("JET WHERE?").fontWeight(.bold)
                ForEach(0..<LOCATIONS.count, id: \.self) { i in
                    Text("\(i + 1):\(LOCATIONS[i])")
                }
                Text("0:CANCEL")
                
            case .loanSharkMenu:
                Text("-- LOAN SHARK --").fontWeight(.bold)
                Text("DEBT: $\(game.debt)")
                Text("1:REPAY DEBT")
                Text("2:BORROW (MAX $5000)")
                Text("0:LEAVE")
                
            case .loanRepay:
                Text("REPAY HOW MUCH?").fontWeight(.bold)
                Text("MAX: $\(min(game.cash, game.debt))")
                Text("AMOUNT: $\(game.inputBuffer)_")
                
            case .loanBorrow:
                Text("BORROW HOW MUCH?").fontWeight(.bold)
                Text("MAX: $5000")
                Text("AMOUNT: $\(game.inputBuffer)_")
                
            case .bankMenu:
                Text("-- BANK (6%/DAY) --").fontWeight(.bold)
                Text("BALANCE: $\(game.bank)")
                Text("1:DEPOSIT")
                Text("2:WITHDRAW")
                Text("0:LEAVE")
                
            case .bankDeposit:
                Text("DEPOSIT HOW MUCH?").fontWeight(.bold)
                Text("CASH: $\(game.cash)")
                Text("AMOUNT: $\(game.inputBuffer)_")
                
            case .bankWithdraw:
                Text("WITHDRAW HOW MUCH?").fontWeight(.bold)
                Text("BANK: $\(game.bank)")
                Text("AMOUNT: $\(game.inputBuffer)_")
                
            case .eventPromptCoat:
                Text("BUY BIGGER COAT").fontWeight(.bold)
                Text("FOR $200 (+10 CAP)?")
                Text("1:YES   2:NO")
                
            case .eventPromptGun(let gunName):
                Text("BUY \(gunName)").fontWeight(.bold)
                Text("FOR $400?")
                Text("1:YES   2:NO")
                
            case .policeChase(let pigs):
                ForEach(game.statusLines, id: \.self) { line in
                    Text(line).fontWeight(.bold)
                }
                Text("PIGS:\(pigs) GUNS:\(game.guns) HP:\(10 - game.damage)")
                Text("1:RUN   2:FIGHT")
                
            case .gameOver(let died):
                if died {
                    Text("YOU DIED IN A").fontWeight(.heavy)
                    Text("SHOOTOUT WITH PIGS!").fontWeight(.heavy)
                } else {
                    Text("30 DAYS ARE UP!").fontWeight(.heavy)
                }
                let netWorth = game.cash + game.bank - game.debt
                Text("CASH: $\(game.cash)")
                Text("BANK: $\(game.bank)")
                Text("DEBT: $\(game.debt)")
                Text("NET WORTH: $\(netWorth)").fontWeight(.bold)
                Text("PRESS [ENTER] TO REPLAY")
            }
        }
        .font(.system(size: 13, weight: .semibold, design: .monospaced))
    }
    
    func calcButton(_ label: String, bg: Color, fg: Color, wide: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(bg)
                .foregroundColor(fg)
                .cornerRadius(6)
                .shadow(color: .black.opacity(0.4), radius: 1, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}
