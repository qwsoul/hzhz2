import SwiftUI
import UIKit

@main
struct NeonDashApp: App {
    var body: some Scene {
        WindowGroup {
            DashGameView()
                .preferredColorScheme(.dark)
        }
    }
}

struct Spike: Identifiable {
    let id = UUID()
    var x: CGFloat
    var count: Int
    var isBlock: Bool
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct DashGameView: View {
    @State private var playerY: CGFloat = 0
    @State private var velocityY: CGFloat = 0
    @State private var rotation: Double = 0
    @State private var isGrounded = true
    @State private var obstacles: [Spike] = []
    @State private var score = 0
    @State private var best = 0
    @State private var play = false
    @State private var dead = false
    @State private var tick = 0
    @State private var bgHue: Double = 0.55
    
    let cubeSize: CGFloat = 34
    
    var body: some View {
        GeometryReader { g in
            let groundY = g.size.height * 0.78
            
            TimelineView(.periodic(from: .now, by: 0.016)) { tl in
                ZStack {
                    // фон
                    LinearGradient(
                        colors: [Color(hue: bgHue, saturation: 0.85, brightness: 0.25), .black],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea()
                    
                    // пол
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: g.size.height - groundY)
                        .position(x: g.size.width / 2, y: groundY + (g.size.height - groundY) / 2)
                    
                    Rectangle()
                        .fill(Color(hue: bgHue, saturation: 1, brightness: 1))
                        .frame(height: 3)
                        .shadow(color: Color(hue: bgHue, saturation: 1, brightness: 1), radius: 8)
                        .position(x: g.size.width / 2, y: groundY)
                    
                    // шипы
                    ForEach(obstacles) { obs in
                        if obs.isBlock {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.cyan.opacity(0.3))
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.cyan, lineWidth: 2))
                                .frame(width: cubeSize * CGFloat(obs.count), height: cubeSize)
                                .position(x: obs.x, y: groundY - cubeSize / 2)
                        } else {
                            HStack(spacing: 0) {
                                ForEach(0..<obs.count, id: \.self) { _ in
                                    Triangle()
                                        .fill(Color.pink)
                                        .overlay(Triangle().stroke(Color.white, lineWidth: 1.5))
                                        .frame(width: 28, height: 32)
                                }
                            }
                            .position(x: obs.x, y: groundY - 16)
                        }
                    }
                    // кубик
                    ZStack {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.green)
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.white, lineWidth: 2)
                        HStack(spacing: 6) {
                            Rectangle().fill(Color.black).frame(width: 6, height: 6)
                            Rectangle().fill(Color.black).frame(width: 6, height: 6)
                        }
                        .offset(x: 3, y: -4)
                    }
                    .frame(width: cubeSize, height: cubeSize)
                    .shadow(color: .green, radius: 8)
                    .rotationEffect(.degrees(rotation))
                    .position(x: g.size.width * 0.22, y: groundY - cubeSize / 2 - playerY)
                    
                    // счет
                    VStack {
                        HStack {
                            Text("SCORE: \(score)")
                            Spacer()
                            Text("BEST: \(best)")
                        }
                        .font(.system(.headline, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 40)
                        .padding(.top, 20)
                        Spacer()
                    }
                    
                    // меню
                    if !play {
                        VStack(spacing: 14) {
                            Text(dead ? "💥 CRASHED" : "🟨 NEON DASH")
                                .font(.system(.title, design: .monospaced))
                                .bold()
                                .foregroundColor(dead ? .pink : .green)
                            
                            if dead {
                                Text("Пройдено: \(score)")
                                    .font(.system(.headline, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            
                            Button(dead ? "ЕЩЁ РАЗ" : "ИГРАТЬ") {
                                startGame(width: g.size.width)
                            }
                            .font(.system(.headline, design: .monospaced))
                            .bold()
                            .foregroundColor(.black)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .cornerRadius(12)
                        }
                        .padding(24)
                        .background(Color.black.opacity(0.8))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.green, lineWidth: 2))
                        .cornerRadius(16)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    if play {
                        jump()
                    } else {
                        startGame(width: g.size.width)
                    }
                }
                .onChange(of: tl.date) { _, _ in
                    if play {
                        updatePhysics(width: g.size.width)
                    }
                }
            }
        }
    }
    
    func startGame(width: CGFloat) {
        playerY = 0
        velocityY = 0
        rotation = 0
        isGrounded = true
        obstacles.removeAll()
        score = 0
        bgHue = 0.55
        dead = false
        play = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    
        func jump() {
        if isGrounded {
            velocityY = 11.2
            isGrounded = false
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
    
    func updatePhysics(width: CGFloat) {
        tick += 1
        
        // Плавная гравитация под 120 Гц экран
        playerY += velocityY
        if !isGrounded {
            velocityY -= 0.48
            rotation += 4.2
        }
        
        if playerY <= 0 {
            playerY = 0
            velocityY = 0
            isGrounded = true
            rotation = (rotation / 90).rounded() * 90
        }
        
        // скорость движения
        let speed: CGFloat = 3.8 + min(3.5, CGFloat(score) * 0.05)
        
        // генерация шипов и блоков с нормальной дистанцией
        let spawnInterval = max(65, 115 - score / 2)
        if tick % spawnInterval == 0 {
            let isBlock = Bool.random() && score > 2
            let count = isBlock ? Int.random(in: 1...3) : (score > 12 ? Int.random(in: 1...3) : Int.random(in: 1...2))
            obstacles.append(Spike(x: width + 60, count: count, isBlock: isBlock))
        }
        
        let playerX = width * 0.22
        var onAnyBlock = false
        
        for i in obstacles.indices {
            let oldX = obstacles[i].x
            obstacles[i].x -= speed
            
            if oldX >= playerX && obstacles[i].x < playerX {
                score += 1
                if score > best { best = score }
                bgHue = (bgHue + 0.03).truncatingRemainder(dividingBy: 1.0)
            }
            
            let obsHalfW = (obstacles[i].isBlock ? cubeSize : 24) * CGFloat(obstacles[i].count) * 0.42
            if abs(obstacles[i].x - playerX) < (cubeSize * 0.4 + obsHalfW) {
                if obstacles[i].isBlock {
                    if playerY >= cubeSize - 8 && velocityY <= 0 {
                        playerY = cubeSize
                        velocityY = 0
                        isGrounded = true
                        onAnyBlock = true
                        rotation = (rotation / 90).rounded() * 90
                    } else if playerY < cubeSize - 8 {
                        crash()
                        return
                    }
                } else if playerY < 24 {
                    crash()
                    return
                }
            }
        }
        
        // если съехали с блока — начинаем падать вниз
        if playerY > 0 && !onAnyBlock && velocityY == 0 {
            isGrounded = false
        }
        
        obstacles.removeAll { $0.x < -120 }
    }
    
    func crash() {
        play = false
        dead = true
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
