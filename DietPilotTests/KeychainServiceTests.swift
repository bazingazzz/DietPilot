//
//  KeychainServiceTests.swift
//  DietPilotTests
//
//  Created by bruce on 2/20/26.
//

import XCTest
@testable import DietPilot

final class KeychainServiceTests: XCTestCase {

    let testKey = "test_api_key"
    let testValue = "sk-ant-test-12345"

    override func setUp() {
        super.setUp()
        // 清理测试数据
        try? KeychainService.delete(forKey: testKey)
    }

    override func tearDown() {
        // 清理测试数据
        try? KeychainService.delete(forKey: testKey)
        super.tearDown()
    }

    // MARK: - 基础功能测试

    func testSaveAndRetrieve() throws {
        // 保存数据
        try KeychainService.save(testValue, forKey: testKey)

        // 读取数据
        let retrieved = KeychainService.retrieve(forKey: testKey)

        XCTAssertEqual(retrieved, testValue, "读取的值应该与保存的值相同")
    }

    func testUpdate() throws {
        // 保存初始值
        try KeychainService.save("initial_value", forKey: testKey)

        // 更新值
        try KeychainService.save(testValue, forKey: testKey)

        // 读取更新后的值
        let retrieved = KeychainService.retrieve(forKey: testKey)

        XCTAssertEqual(retrieved, testValue, "读取的值应该是更新后的值")
    }

    func testDelete() throws {
        // 保存数据
        try KeychainService.save(testValue, forKey: testKey)

        // 删除数据
        try KeychainService.delete(forKey: testKey)

        // 验证已删除
        let retrieved = KeychainService.retrieve(forKey: testKey)
        XCTAssertNil(retrieved, "删除后应该读取不到数据")
    }

    func testExists() throws {
        // 初始状态不存在
        XCTAssertFalse(KeychainService.exists(forKey: testKey))

        // 保存后存在
        try KeychainService.save(testValue, forKey: testKey)
        XCTAssertTrue(KeychainService.exists(forKey: testKey))

        // 删除后不存在
        try KeychainService.delete(forKey: testKey)
        XCTAssertFalse(KeychainService.exists(forKey: testKey))
    }

    func testRetrieveNonExistentKey() {
        let retrieved = KeychainService.retrieve(forKey: "non_existent_key")
        XCTAssertNil(retrieved, "不存在的键应该返回 nil")
    }

    // MARK: - API Key 便利方法测试

    func testAPIKeyConvenience() {
        // 清理
        KeychainService.deleteAPIKey()

        // 初始状态
        XCTAssertFalse(KeychainService.hasAPIKey())
        XCTAssertNil(KeychainService.retrieveAPIKey())

        // 保存
        KeychainService.saveAPIKey(testValue)
        XCTAssertTrue(KeychainService.hasAPIKey())
        XCTAssertEqual(KeychainService.retrieveAPIKey(), testValue)

        // 删除
        KeychainService.deleteAPIKey()
        XCTAssertFalse(KeychainService.hasAPIKey())
    }

    // MARK: - 边界情况测试

    func testEmptyString() throws {
        try KeychainService.save("", forKey: testKey)
        let retrieved = KeychainService.retrieve(forKey: testKey)
        XCTAssertEqual(retrieved, "", "应该能够保存和读取空字符串")
    }

    func testLongString() throws {
        let longValue = String(repeating: "a", count: 10000)
        try KeychainService.save(longValue, forKey: testKey)
        let retrieved = KeychainService.retrieve(forKey: testKey)
        XCTAssertEqual(retrieved, longValue, "应该能够保存和读取长字符串")
    }

    func testSpecialCharacters() throws {
        let specialValue = "sk-ant-!@#$%^&*()_+-=[]{}|;':\",./<>?测试"
        try KeychainService.save(specialValue, forKey: testKey)
        let retrieved = KeychainService.retrieve(forKey: testKey)
        XCTAssertEqual(retrieved, specialValue, "应该能够保存和读取特殊字符")
    }

    // MARK: - 性能测试

    func testPerformanceSave() {
        measure {
            for i in 0..<100 {
                try? KeychainService.save("value_\(i)", forKey: "perf_test_\(i)")
            }
            // 清理
            for i in 0..<100 {
                try? KeychainService.delete(forKey: "perf_test_\(i)")
            }
        }
    }

    func testPerformanceRetrieve() {
        // 准备数据
        for i in 0..<100 {
            try? KeychainService.save("value_\(i)", forKey: "perf_test_\(i)")
        }

        measure {
            for i in 0..<100 {
                _ = KeychainService.retrieve(forKey: "perf_test_\(i)")
            }
        }

        // 清理
        for i in 0..<100 {
            try? KeychainService.delete(forKey: "perf_test_\(i)")
        }
    }
}
