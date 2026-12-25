import SwiftUI

extension Color {
    /// はんこと、子どもに見せる画面の朱色。
    static let seal = Color(red: 0.769, green: 0.165, blue: 0.110)
    static let sealShadow = Color(red: 0.498, green: 0.082, blue: 0.043)
    /// 預かり証の紙。
    static let paper = Color(red: 0.992, green: 0.918, blue: 0.886)
    static let ink = Color(red: 0.169, green: 0.082, blue: 0.071)
    /// 親が押すボタン。
    static let parent = Color(red: 0.114, green: 0.247, blue: 0.604)
    /// 選択の印など。暗い背景では明るくする。
    static let parentAccent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.765, green: 0.831, blue: 1, alpha: 1)
            : UIColor(red: 0.114, green: 0.247, blue: 0.604, alpha: 1)
    })
}
