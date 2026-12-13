/// 美式键盘的虚拟键码，和 Carbon 的 kVK_ 常量一致。核心库不依赖 Carbon，所以在这里抄一份要用到的。
enum VirtualKey {
    static let leftArrow: UInt16 = 0x7B
    static let rightArrow: UInt16 = 0x7C
}
