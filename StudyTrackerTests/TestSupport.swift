import Foundation
import XCTest

enum TestSupport {
    static func makeCalendar(firstWeekday: Int = 1) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? TimeZone(secondsFromGMT: 0) ?? .current
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    static func date(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 12,
        calendar: Calendar
    ) -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    static func dayKey(
        year: Int,
        month: Int,
        day: Int,
        calendar: Calendar
    ) -> String {
        StudyCalendar.dayKey(
            for: date(year: year, month: month, day: day, calendar: calendar),
            calendar: calendar
        )
    }

    static func makeTemporaryStoreURL() -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("StudyTrackerTests-\(UUID().uuidString)", isDirectory: true)
        return directory.appendingPathComponent("study-data.json", isDirectory: false)
    }

    static func removeTemporaryStore(at url: URL) {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    static func writeRawFile(_ data: Data, to url: URL) throws {
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
    }
}

func storeSuccess<T>(
    _ result: Result<T, StudyStoreError>,
    file: StaticString = #filePath,
    line: UInt = #line
) -> T? {
    switch result {
    case .success(let value):
        return value
    case .failure(let error):
        XCTFail("Expected success, got \(error).", file: file, line: line)
        return nil
    }
}

func successValue<T, E: Error>(
    _ result: Result<T, E>,
    file: StaticString = #filePath,
    line: UInt = #line
) -> T? {
    switch result {
    case .success(let value):
        return value
    case .failure(let error):
        XCTFail("Expected success, got \(error).", file: file, line: line)
        return nil
    }
}

func loadedStoreDocument(
    at url: URL,
    fileManager: FileManager = .default,
    file: StaticString = #filePath,
    line: UInt = #line
) -> StudyDocument? {
    switch StudyStore.read(from: url, fileManager: fileManager) {
    case .loaded(let document):
        return document
    case .missing:
        XCTFail("Expected a data file at \(url.path), but it is missing.", file: file, line: line)
        return nil
    case .failed(let message):
        XCTFail("Expected a readable data file, got: \(message)", file: file, line: line)
        return nil
    }
}

final class ProtectedValue<Value> {
    private let lock = NSLock()
    private var storedValue: Value

    init(_ value: Value) {
        self.storedValue = value
    }

    func withLock<ResultType>(_ body: (inout Value) -> ResultType) -> ResultType {
        lock.lock()
        defer { lock.unlock() }
        return body(&storedValue)
    }
}

func assertStoreFailure<T>(
    _ result: Result<T, StudyStoreError>,
    _ expected: StudyStoreError,
    file: StaticString = #filePath,
    line: UInt = #line
) {
    switch result {
    case .success:
        XCTFail("Expected \(expected), but the operation succeeded.", file: file, line: line)
    case .failure(let error):
        XCTAssertEqual(error, expected, file: file, line: line)
    }
}

func assertStoreFailure<T>(
    _ result: Result<T, StudyStoreError>,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ message: @escaping (String) -> Bool
) {
    switch result {
    case .success:
        XCTFail("Expected the operation to fail.", file: file, line: line)
    case .failure(let error):
        guard case .unreadableData(let detail) = error else {
            XCTFail("Expected unreadableData, got \(error).", file: file, line: line)
            return
        }
        XCTAssertTrue(message(detail), "Unexpected unreadableData message: \(detail)", file: file, line: line)
    }
}
