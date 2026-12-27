import UIKit

extension UIScrollView {
    /// iOS 26 起 UIScrollView 顶部自带 scroll edge effect（玻璃模糊），
    /// 在键盘扩展里会把候选字等顶部内容糊住，统一关掉。
    func hideTopScrollEdgeEffect() {
        if #available(iOS 26.0, *) {
            topEdgeEffect.isHidden = true
        }
    }
}
