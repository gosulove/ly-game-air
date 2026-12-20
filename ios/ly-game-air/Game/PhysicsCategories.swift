import Foundation
import CoreGraphics

struct PhysicsCategory {
    static let none: UInt32          = 0
    static let player: UInt32        = 1 << 0
    static let playerBullet: UInt32  = 1 << 1
    static let enemy: UInt32         = 1 << 2
    static let enemyBullet: UInt32   = 1 << 3
    static let boss: UInt32          = 1 << 4
    static let bossLaser: UInt32     = 1 << 5
    static let coastalTarget: UInt32 = 1 << 6
}

struct ZLayer {
    static let sea: CGFloat           = 0
    static let island: CGFloat        = 10
    static let boat: CGFloat          = 15
    static let coastalTarget: CGFloat = 20
    static let shadow: CGFloat        = 30
    static let pickup: CGFloat        = 40
    static let enemy: CGFloat         = 50
    static let boss: CGFloat          = 55
    static let player: CGFloat        = 60
    static let projectile: CGFloat    = 70
    static let bossLaser: CGFloat     = 75
    static let cloud: CGFloat         = 80
    static let vfx: CGFloat           = 90
    static let popup: CGFloat         = 100
}
