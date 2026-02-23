//
//  NotificationManager.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import UserNotifications
import Combine

/// 通知管理器 - 管理本地通知推送
@MainActor
class NotificationManager: ObservableObject {

    static let shared = NotificationManager()

    @Published var notificationsEnabled: Bool = false

    private let center = UNUserNotificationCenter.current()

    // MARK: - Initialization

    private init() {
        Task {
            await checkNotificationStatus()
        }
    }

    // MARK: - Permission Management

    /// 请求通知权限
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            notificationsEnabled = granted

            if granted {
                print("✅ 通知权限已授予")
            } else {
                print("❌ 通知权限被拒绝")
            }

            return granted
        } catch {
            print("❌ 请求通知权限失败: \(error.localizedDescription)")
            return false
        }
    }

    /// 检查通知权限状态
    func checkNotificationStatus() async {
        let settings = await center.notificationSettings()
        notificationsEnabled = settings.authorizationStatus == .authorized
    }

    // MARK: - Insight Notifications

    /// 推送高优先级建议通知
    func sendInsightNotification(title: String, body: String, insightId: String, priority: Int) async {
        guard notificationsEnabled else { return }

        // 只推送优先级 >= 4 的建议
        guard priority >= 4 else { return }

        let content = UNMutableNotificationContent()
        content.title = "💡 \(title)"
        content.body = body
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "INSIGHT"
        content.userInfo = ["insightId": insightId, "priority": priority]

        // 立即推送
        let request = UNNotificationRequest(
            identifier: "insight-\(insightId)",
            content: content,
            trigger: nil  // 立即触发
        )

        do {
            try await center.add(request)
            print("✅ 建议通知已推送: \(title)")
        } catch {
            print("❌ 推送通知失败: \(error.localizedDescription)")
        }
    }

    /// 推送周报通知
    func sendWeeklyReportNotification() async {
        guard notificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "📊 本周总结已生成"
        content.body = "查看您本周的健康数据和进步情况"
        content.sound = .default
        content.badge = 1
        content.categoryIdentifier = "WEEKLY_REPORT"

        let request = UNNotificationRequest(
            identifier: "weekly-report-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )

        do {
            try await center.add(request)
            print("✅ 周报通知已推送")
        } catch {
            print("❌ 推送周报通知失败: \(error.localizedDescription)")
        }
    }

    // MARK: - Scheduled Notifications

    /// 定时提醒：周总结生成（每周日 20:00）
    func scheduleWeeklyReportReminder() async {
        guard notificationsEnabled else { return }

        // 取消旧的提醒
        center.removePendingNotificationRequests(withIdentifiers: ["weekly-report-reminder"])

        let content = UNMutableNotificationContent()
        content.title = "📊 查看本周总结"
        content.body = "您的本周健康总结已生成，快来看看您的进步吧！"
        content.sound = .default
        content.categoryIdentifier = "WEEKLY_REPORT"

        // 每周日晚 20:00
        var dateComponents = DateComponents()
        dateComponents.weekday = 1  // 周日
        dateComponents.hour = 20
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

        let request = UNNotificationRequest(
            identifier: "weekly-report-reminder",
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            print("✅ 周报定时提醒已设置（每周日 20:00）")
        } catch {
            print("❌ 设置定时提醒失败: \(error.localizedDescription)")
        }
    }

    /// 定时提醒：记录饮食（可选功能）
    func scheduleMealReminders(breakfast: Date?, lunch: Date?, dinner: Date?) async {
        guard notificationsEnabled else { return }

        // 取消旧的提醒
        center.removePendingNotificationRequests(withIdentifiers: [
            "meal-reminder-breakfast",
            "meal-reminder-lunch",
            "meal-reminder-dinner"
        ])

        let meals = [
            ("breakfast", "早餐", breakfast),
            ("lunch", "午餐", lunch),
            ("dinner", "晚餐", dinner)
        ]

        for (id, name, time) in meals {
            guard let time = time else { continue }

            let content = UNMutableNotificationContent()
            content.title = "🍽️ 记录\(name)"
            content.body = "别忘了记录您的\(name)哦"
            content.sound = .default
            content.categoryIdentifier = "MEAL_REMINDER"

            let calendar = Calendar.current
            var dateComponents = calendar.dateComponents([.hour, .minute], from: time)
            dateComponents.second = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

            let request = UNNotificationRequest(
                identifier: "meal-reminder-\(id)",
                content: content,
                trigger: trigger
            )

            do {
                try await center.add(request)
                print("✅ \(name)定时提醒已设置")
            } catch {
                print("❌ 设置\(name)提醒失败: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Badge Management

    /// 更新角标数量
    func updateBadgeCount(_ count: Int) async {
        do {
            try await center.setBadgeCount(count)
        } catch {
            print("❌ 更新角标失败: \(error.localizedDescription)")
        }
    }

    /// 清除角标
    func clearBadge() async {
        await updateBadgeCount(0)
    }

    // MARK: - Management

    /// 取消所有通知
    func cancelAllNotifications() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        Task {
            await clearBadge()
        }
        print("✅ 已取消所有通知")
    }

    /// 取消指定通知
    func cancelNotification(identifier: String) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        print("✅ 已取消通知: \(identifier)")
    }

    /// 获取待发送的通知列表
    func getPendingNotifications() async -> [UNNotificationRequest] {
        return await center.pendingNotificationRequests()
    }
}

// MARK: - Notification Categories

extension NotificationManager {
    /// 注册通知类别（带操作按钮）
    func registerNotificationCategories() {
        // 建议通知类别（带"查看"和"忽略"按钮）
        let viewAction = UNNotificationAction(
            identifier: "VIEW_INSIGHT",
            title: "查看",
            options: .foreground
        )
        let dismissAction = UNNotificationAction(
            identifier: "DISMISS_INSIGHT",
            title: "忽略",
            options: .destructive
        )
        let insightCategory = UNNotificationCategory(
            identifier: "INSIGHT",
            actions: [viewAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )

        // 周报通知类别
        let viewReportAction = UNNotificationAction(
            identifier: "VIEW_REPORT",
            title: "查看周报",
            options: .foreground
        )
        let reportCategory = UNNotificationCategory(
            identifier: "WEEKLY_REPORT",
            actions: [viewReportAction],
            intentIdentifiers: [],
            options: []
        )

        // 餐食提醒类别
        let recordMealAction = UNNotificationAction(
            identifier: "RECORD_MEAL",
            title: "立即记录",
            options: .foreground
        )
        let mealCategory = UNNotificationCategory(
            identifier: "MEAL_REMINDER",
            actions: [recordMealAction],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([insightCategory, reportCategory, mealCategory])
        print("✅ 通知类别已注册")
    }
}
