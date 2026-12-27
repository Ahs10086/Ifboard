import CoreGraphics
import Foundation

/// 键盘几何度量、长按气泡防裁切定位与候选宽度上限计算（纯 Foundation + CoreGraphics，供键盘与单元测试共用）
public struct KeyboardMetrics: Equatable {
    public let candidateBarHeight: CGFloat
    public let topInset: CGFloat
    public let bottomInset: CGFloat
    public let rowHeight: CGFloat
    public let rowGap: CGFloat
    public let keyGap: CGFloat
    public let sideInset: CGFloat
    public let numberRowGap: CGFloat
    public let numberKeyGap: CGFloat
    public let numberSideInset: CGFloat
    public let numberRowHeight: CGFloat
    public let isLandscape: Bool
    public let heightScalePercent: Int
    /// 键盘顶部临时让出的高度（翻译栏展开时 82pt）：总高不变，键区按比例压矮
    public var reservedTop: CGFloat = 0
    /// 键区被压矮的比例（未压矮为 1）：键帽上的文字和图标按它等比缩小
    public var keyContentScale: CGFloat = 1
    /// 键帽文字 / 图标的放大倍数（iPhone 为 1；iPad 按键大，字也跟着放大）
    public var labelScale: CGFloat = 1
    /// 是否使用 iPad 尺寸
    public var isPad: Bool = false

    /// 4 行键区总高度
    public var keyAreaTotalHeight: CGFloat {
        4 * rowHeight + 3 * rowGap
    }

    /// 键盘总高度（含候选栏与顶部让出的部分）。翻译栏开关时这个值不变——键盘弹出后绝不改自己的高度
    public var totalHeight: CGFloat {
        reservedTop + candidateBarHeight + topInset + keyAreaTotalHeight + bottomInset
    }
}

public enum KeyboardLayoutMetrics {
    /// 候选栏 / 工具栏高度。
    /// iOS 26 起系统会在第三方键盘视图上方、键盘窗口之外画一条约 16pt 的液态玻璃「顶冠」（键盘无法检测、也无法去掉），
    /// 少数情况下（键盘弹出后改过高度，系统在该 App 里重排键盘容器时）顶冠会消失直到 App 重进。
    /// 栏高 40pt（可点区域够大，不会「判定太严」）；图标中线 17pt（见 CandidateBarView.visualCenterY）：
    /// 有顶冠时只比「顶冠 + 栏」的正中低约 4pt，没顶冠时比正中高约 4pt、图标顶边离玻璃边缘约 6pt——两种状态都完整、都接近居中。
    /// v4.2 栏高始终 44pt（对齐苹果原生一排候选栏，空闲/打字同高不跳动、键盘整体紧凑）；
    /// 玻璃顶冠模糊靠候选栏不透明同色背景 + bringSubviewToFront 解决，不再靠加高避让。
    public static let idleCandidateBarHeight: CGFloat = 44
    public static let composingCandidateBarHeight: CGFloat = 44
    /// 兼容旧引用
    public static let candidateBarHeight: CGFloat = idleCandidateBarHeight
    public static let portraitRowHeight: CGFloat = 46
    public static let portraitRowGap: CGFloat = 9
    public static let landscapeRowHeight: CGFloat = 36
    public static let landscapeRowGap: CGFloat = 5
    public static let keyGap: CGFloat = 5
    public static let sideInset: CGFloat = 3
    public static let topInset: CGFloat = 4
    public static let bottomInset: CGFloat = 4
    public static let numberRowGap: CGFloat = 4.8
    public static let numberKeyGap: CGFloat = 4.8
    public static let numberSideInset: CGFloat = 4.8

    /// iPad 尺寸（参照 iPadOS 15 原生全尺寸键盘：iPad Air 2 横屏字母键帽约 62pt 高、竖屏约 54pt，
    /// 原生键区不含联想栏横屏约 352pt、竖屏约 264pt）。只在键盘宽度够宽（≥ `padMinimumWidth`）时使用，
    /// 侧拉 / 分屏下的窄键盘仍按 iPhone 竖屏尺寸。
    public struct PadSize: Equatable {
        public let rowHeight: CGFloat
        public let rowGap: CGFloat
        public let keyGap: CGFloat
        public let sideInset: CGFloat
        public let topInset: CGFloat
        public let bottomInset: CGFloat
        public let labelScale: CGFloat
    }
    public static let padPortrait = PadSize(rowHeight: 56, rowGap: 10, keyGap: 9, sideInset: 8, topInset: 4, bottomInset: 4, labelScale: 1.12)
    public static let padLandscape = PadSize(rowHeight: 66, rowGap: 12, keyGap: 11, sideInset: 10, topInset: 5, bottomInset: 5, labelScale: 1.22)
    /// 低于这个宽度的 iPad 键盘（侧拉、窄分屏）按 iPhone 竖屏尺寸
    public static let padMinimumWidth: CGFloat = 500

    /// 根据横竖屏与用户高度缩放百分比（60 ~ 160）计算键盘几何度量：
    /// - 竖屏 100% 时 45pt 行高 / 9pt 行距 / 249pt 总高；
    /// - 横屏时自动收敛为 36pt 行高 / 5pt 行距 / 201pt 总高，避免遮挡宿主输入框。
    /// - `reservedTop` > 0（翻译栏展开）时总高不变，四行键按比例压矮让出顶部空间。
    public static func metrics(isLandscape: Bool, heightScalePercent: Int = 100, reservedTop: CGFloat = 0, isPad: Bool = false, isComposing: Bool = false) -> KeyboardMetrics {
        let clampedScale = min(160, max(60, heightScalePercent))
        let scale = CGFloat(clampedScale) / 100.0
        let pad: PadSize? = isPad ? (isLandscape ? padLandscape : padPortrait) : nil
        let baseRowH = pad?.rowHeight ?? (isLandscape ? landscapeRowHeight : portraitRowHeight)
        let baseRowGap = pad?.rowGap ?? (isLandscape ? landscapeRowGap : portraitRowGap)
        var rowH = (clampedScale == 100) ? baseRowH : round(baseRowH * scale * 2) / 2
        var rowG = (clampedScale == 100) ? baseRowGap : round(baseRowGap * scale * 2) / 2
        var reserved: CGFloat = 0
        var contentScale: CGFloat = 1
        var numRowGap: CGFloat = pad.map { $0.rowGap * 0.6 } ?? (isLandscape ? 4.0 : numberRowGap)
        if reservedTop > 0 {
            let full = 4 * rowH + 3 * rowG
            // 至少留 60% 键区，避免横屏等极端情况下按键过小；实际让出的高度 = 键区缩掉的部分（总高严格不变）
            let f = max(0.6, (full - reservedTop) / full)
            rowH *= f
            rowG *= f
            numRowGap *= f
            contentScale = f
            reserved = full - (4 * rowH + 3 * rowG)
        }
        let totalKeyH = 4 * rowH + 3 * rowG
        let numRowH = (totalKeyH - 3 * numRowGap) / 4

        var m = KeyboardMetrics(
            candidateBarHeight: isComposing ? composingCandidateBarHeight : idleCandidateBarHeight,
            topInset: pad?.topInset ?? topInset,
            bottomInset: pad?.bottomInset ?? bottomInset,
            rowHeight: rowH,
            rowGap: rowG,
            keyGap: pad?.keyGap ?? keyGap,
            sideInset: pad?.sideInset ?? sideInset,
            numberRowGap: numRowGap,
            numberKeyGap: pad.map { $0.keyGap * 0.8 } ?? numberKeyGap,
            numberSideInset: pad?.sideInset ?? numberSideInset,
            numberRowHeight: numRowH,
            isLandscape: isLandscape,
            heightScalePercent: clampedScale
        )
        m.reservedTop = reserved
        m.keyContentScale = contentScale
        m.labelScale = pad?.labelScale ?? 1
        m.isPad = isPad
        return m
    }


    // MARK: 边距联合校验（GPT 审核：防左右组合把键区挤到不可用、上下+高度溢出）

    /// 键区最小可用宽度：左边距 150 单独用（单手右移）在 375pt 屏上还剩 225pt，不挡；
    /// 左右一起拉满时按此下限收右边距（优先保留左边距的单手右移意图）。
    public static let minimumContentWidth: CGFloat = 220

    public struct ValidatedInsets: Equatable {
        public let top: Int
        public let bottom: Int
        public let left: Int
        public let right: Int
        /// 校验后的键区内容宽度（容器宽未知时为 0，调用方拿到宽度后须重新校验）
        public let contentWidth: CGFloat
    }

    /// 左右边距联合校验。oneHandedDock: -1 靠左单手 / 0 关闭 / 1 靠右单手。
    /// 单手时内容宽 = min(82% 容器宽, 容器宽 - 停靠侧边距)，且不低于最小可用宽度；
    /// 停靠侧边距大到挤破下限时收边距本身，避免约束冲突溢出。
    public static func validatedHorizontalInsets(
        containerWidth: CGFloat,
        left: Int,
        right: Int,
        oneHandedDock: Int = 0,
        oneHandedRatio: CGFloat = 0.82
    ) -> (left: Int, right: Int, contentWidth: CGFloat) {
        var l = min(150, max(-20, left))
        var r = min(120, max(-20, right))
        guard containerWidth > 0 else { return (l, r, 0) }
        let minW = min(minimumContentWidth, containerWidth)
        if oneHandedDock != 0 {
            let dockInset = oneHandedDock < 0 ? l : r
            let maxDock = Int((containerWidth - minW).rounded(.down))
            let clampedDock = min(dockInset, maxDock)
            if oneHandedDock < 0 { l = clampedDock } else { r = clampedDock }
            let desired = containerWidth * oneHandedRatio
            let available = containerWidth - CGFloat(clampedDock)
            return (l, r, max(minW, min(desired, available)))
        }
        let maxSum = Int((containerWidth - minW).rounded(.down))
        var excess = (l + r) - maxSum
        if excess > 0 {
            // 先收右边距正数部分，保住左边距（单手右移）；还不够再收左边距
            let cutRight = min(excess, max(0, r))
            r -= cutRight; excess -= cutRight
            if excess > 0 { l -= min(excess, max(0, l)) }
        }
        return (l, r, containerWidth - CGFloat(l + r))
    }

    /// 上下边距与高度缩放联合校验：边距折算进缩放后夹 60–160%，
    /// 再按屏幕高度封顶总高（竖屏 ≤48% 屏高、横屏 ≤62% 屏高），防横屏拉满遮住输入框。
    public static func validatedHeightScalePercent(
        baseScalePercent: Int,
        topInset: Int,
        bottomInset: Int,
        isLandscape: Bool,
        screenHeight: CGFloat,
        isPad: Bool = false
    ) -> Int {
        let top = min(60, max(-60, topInset))
        let bottom = min(60, max(-80, bottomInset))
        let delta = Int((Double(top + bottom) / 3.0).rounded())
        var scale = min(160, max(60, baseScalePercent + delta))
        guard screenHeight > 0, !isPad else { return scale }
        let maxTotal = screenHeight * (isLandscape ? 0.62 : 0.48)
        let total = metrics(isLandscape: isLandscape, heightScalePercent: scale).totalHeight
        if total > maxTotal {
            // 总高 = 候选栏+上下内边距(52) + 键区×scale/100，反解 scale 上限
            let baseKeyArea = metrics(isLandscape: isLandscape, heightScalePercent: 100).keyAreaTotalHeight
            let cap = Int(((maxTotal - 52) * 100 / baseKeyArea).rounded(.down))
            scale = min(scale, max(60, cap))
        }
        return scale
    }

    /// 气泡定位结果（保证完全落在容器边界内，四边绝不裁切）
    public struct PopupPlacement: Equatable {
        public let frame: CGRect
        public let belowTrigger: Bool
    }

    /// 计算长按候选气泡在 overlay 坐标系下的不越界 frame
    public static func popupPlacement(
        bubbleWidth: CGFloat,
        bubbleHeight: CGFloat,
        focusCenterX: CGFloat,
        triggerFrame: CGRect,
        in bounds: CGRect,
        edgeMarginX: CGFloat = 4,
        edgeMarginY: CGFloat = 2
    ) -> PopupPlacement {
        let safeW = min(bubbleWidth, max(1, bounds.width - edgeMarginX * 2))
        let safeH = min(bubbleHeight, max(1, bounds.height - edgeMarginY * 2))

        var x = triggerFrame.midX - focusCenterX
        let maxX = max(edgeMarginX, bounds.width - safeW - edgeMarginX)
        x = min(max(x, edgeMarginX), maxX)

        var y = triggerFrame.minY - safeH - 4
        var belowTrigger = false
        if triggerFrame.minY < 16 && triggerFrame.maxY + 4 + safeH <= bounds.height - edgeMarginY {
            y = triggerFrame.maxY + 4
            belowTrigger = true
        } else if y < edgeMarginY {
            y = edgeMarginY
            belowTrigger = false
        }
        let maxY = max(edgeMarginY, bounds.height - safeH - edgeMarginY)
        y = min(max(y, edgeMarginY), maxY)

        return PopupPlacement(
            frame: CGRect(x: round(x), y: round(y), width: round(safeW), height: round(safeH)),
            belowTrigger: belowTrigger
        )
    }

    /// 按键预览气泡在 overlay 坐标系下的不越界 frame
    public static func previewBubbleFrame(
        keyFrame: CGRect,
        in bounds: CGRect,
        bubbleHeight: CGFloat = 48,
        bubbleGap: CGFloat = 4
    ) -> CGRect {
        let bubbleW = min(max(keyFrame.width, 38), max(1, bounds.width - 4))
        var x = keyFrame.midX - bubbleW / 2
        x = min(max(x, 2), max(2, bounds.width - bubbleW - 2))
        var y = keyFrame.minY - bubbleGap - bubbleHeight
        let maxY = max(2, bounds.height - bubbleHeight - 2)
        y = min(max(y, 2), maxY)
        return CGRect(x: round(x), y: round(y), width: round(bubbleW), height: bubbleHeight)
    }

    /// 候选栏单条候选词宽度约束（防止超长句子/URL 霸占整条候选栏）
    public static func candidateBarItemWidth(
        rawWidth: CGFloat,
        containerWidth: CGFloat,
        minWidth: CGFloat = 40
    ) -> CGFloat {
        let base = max(minWidth, rawWidth)
        guard containerWidth > 0 else { return base }
        let maxAllowed = max(160, floor(containerWidth * 0.72))
        return min(base, maxAllowed)
    }

    /// 状态面板自适应列数（横屏宽屏 3 列，竖屏 2 列）
    public static func statusPanelColumns(forWidth width: CGFloat) -> Int {
        width >= 540 ? 3 : 2
    }

    /// 竖向滑选弹窗布局结果（对齐安卓 `PopupChoiceMenuUi.kt`）
    public struct VerticalChoiceMenuPlacement: Equatable {
        public let frame: CGRect
        public let rowWidth: CGFloat
        public let rowHeight: CGFloat
        public let padX: CGFloat
        public let padY: CGFloat
        public let belowTrigger: Bool
    }

    /// 计算竖向语言滑选气泡的尺寸与不越界定位（对齐安卓 `PopupChoiceMenuUi`）
    public static func verticalChoiceMenuPlacement(
        itemCount: Int,
        maxTextWidth: CGFloat,
        triggerFrame: CGRect,
        in bounds: CGRect,
        padX: CGFloat = 6,
        padY: CGFloat = 6,
        gap: CGFloat = 4
    ) -> VerticalChoiceMenuPlacement {
        let count = max(1, itemCount)
        let availBelow = (bounds.maxY - 4) - (triggerFrame.maxY + gap)
        let availAbove = (triggerFrame.minY - gap) - (bounds.minY + 4)
        let placeBelow = availBelow >= availAbove || availBelow >= CGFloat(count) * 24 + padY * 2
        let availHeight = max(120, placeBelow ? availBelow : availAbove)

        let rawRowH = floor((availHeight - padY * 2) / CGFloat(count))
        let rowHeight = min(32, max(24, rawRowH))
        let containerHeight = padY * 2 + rowHeight * CGFloat(count)

        let desiredRowW = max(triggerFrame.width + 16, maxTextWidth + 28, 92)
        let maxContainerW = max(92, bounds.width - 8)
        let containerWidth = min(desiredRowW + padX * 2, maxContainerW)
        let rowWidth = max(1, containerWidth - padX * 2)

        let minX = bounds.minX + 4
        let maxX = max(minX, bounds.maxX - 4 - containerWidth)
        let x = min(max(triggerFrame.midX - containerWidth / 2, minX), maxX)

        let rawY = placeBelow ? (triggerFrame.maxY + gap) : (triggerFrame.minY - gap - containerHeight)
        let minY = bounds.minY + 4
        let maxY = max(minY, bounds.maxY - 4 - containerHeight)
        let y = min(max(rawY, minY), maxY)

        return VerticalChoiceMenuPlacement(
            frame: CGRect(x: round(x), y: round(y), width: round(containerWidth), height: round(containerHeight)),
            rowWidth: round(rowWidth),
            rowHeight: rowHeight,
            padX: padX,
            padY: padY,
            belowTrigger: placeBelow
        )
    }
}

// 简化版构建触发
