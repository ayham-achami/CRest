//
//  IOSerializer.swift
//

import Foundation

/// Протокол обработки ошибки происходящей при стерилизации ответа
public protocol IOErrorSerializationController: Sendable {
    
    /// Обработка ошибки происходящей при сериализации ответа
    /// - Parameters:
    ///   - error: Обишка
    ///   - request: Запрос
    ///   - response: Ответ
    ///   - decoder: Дикодер ответа
    ///   - data: Байты ответа
    /// - Returns: Ошибка
    func encountered(_ error: NetworkError, _ request: URLRequest?, _ response: HTTPURLResponse?, _ decoder: JSONDecoder, _ data: Data?) -> NetworkError
}

// MARK: - IOErrorSerializationController + Default
public extension IOErrorSerializationController {
    
    func encountered(_ error: NetworkError,
                     _ request: URLRequest?,
                     _ response: HTTPURLResponse?,
                     _ decoder: JSONDecoder,
                     _ data: Data?) -> NetworkError {
        error
    }
}

/// Протокол контроля ответа (обработка ответа на уровне байтов)
public protocol HTTPBodyController: Sendable {
    
    /// Контроля ответа
    /// - Parameter body: ответ
    /// - Returns: `Data`
    func didRequestProcessing(_ body: Data) throws -> Data
}

// MARK: - HTTPBodyController + Default
public extension HTTPBodyController {

    func didRequestProcessing(_ body: Data) throws -> Data {
        body
    }
}

/// Протокол сериализации ответа
public protocol IOResponseSerializer: HTTPBodyController, IOErrorSerializationController {
    
    /// Сериализации ответа
    /// - Parameters:
    ///   - data: Байты ответа
    ///   - decoder: Дикодер ответа
    ///   - request: Запрос
    ///   - response: Ответ
    /// - Returns: Новый объект после сериализации
    func serialize<T>(_ data: Data,
                      _ decoder: JSONDecoder,
                      _ request: URLRequest?,
                      _ response: HTTPURLResponse?) throws -> T where T: Response
}

// MARK: - IOResponseSerializer + Default
public extension IOResponseSerializer {

    func serialize<T>(_ data: Data,
                      _ decoder: JSONDecoder,
                      _ request: URLRequest?,
                      _ response: HTTPURLResponse?) throws -> T where T: Response {
        try decoder.decode(T.self, from: try didRequestProcessing(data))
    }
}

/// Протокол сериализации ответа для запросов скачивания
public protocol IODownloadResponseSerializer: HTTPBodyController, IOErrorSerializationController {
    
    /// Сериализации файла например расшифровать
    /// - Parameters:
    ///   - fileURL: Ссылка на скачанный файл
    ///   - request: Запрос
    ///   - response: Ответ
    func serialize(_ fileURL: URL,
                   _ request: URLRequest?,
                   _ response: HTTPURLResponse?) throws
    
    /// Сериализации ответа
    /// - Parameters:
    ///   - fileURL: Ссылка на скачанный файл
    ///   - decoder: Дикодер ответа
    ///   - request: Запрос
    ///   - response: Ответ
    /// - Returns: Новый объект после сериализации
    func serialize<T>(_ fileURL: URL,
                      _ decoder: JSONDecoder,
                      _ request: URLRequest?,
                      _ response: HTTPURLResponse?) throws -> T where T: Response
    
    /// Обрабатывает скачанный файл по записям и проверяет ожидаемый размер исходных данных.
    /// Реализация по умолчанию бросает ошибку неподдерживаемой операции.
    /// - Important: Сигнатура реализации должна точно совпадать с требованием протокола,
    ///   иначе будет вызвана реализация по умолчанию.
    /// - Parameters:
    ///   - fileURL: Локальный файл с полным телом ответа; результат обработки сохраняется по этому же URL.
    ///   - chunkSize: Ожидаемый размер исходных данных записи в байтах.
    ///   - expectedSize: Ожидаемый размер исходных данных до преобразования в формат передачи, в байтах.
    ///   - request: Фактически выполненный запрос.
    ///   - response: Ответ сервера.
    /// - Throws: Ошибка неподдерживаемого формата, проверки данных или файловой операции.
    func serialize(_ fileURL: URL,
                   _ chunkSize: Int,
                   _ expectedSize: UInt64,
                   _ request: URLRequest?,
                   _ response: HTTPURLResponse?) throws
}

// MARK: - IODownloadResponseSerializer + Default
public extension IODownloadResponseSerializer where Self: IOSerializer {

    func serialize(_ fileURL: URL,
                   _ request: URLRequest?,
                   _ response: HTTPURLResponse?) throws {}
    
    func serialize<T>(_ fileURL: URL,
                      _ decoder: JSONDecoder,
                      _ request: URLRequest?,
                      _ response: HTTPURLResponse?) throws -> T where T: Response {
        try serialize(try Data(contentsOf: fileURL), decoder, request, response)
    }
}

public extension IODownloadResponseSerializer {
    
    func serialize(_ fileURL: URL,
                   _ chunkSize: Int,
                   _ expectedSize: UInt64,
                   _ request: URLRequest?,
                   _ response: HTTPURLResponse?) throws {
        throw NetworkError.io("Chunked download serialization is not supported")
    }
}

/// Протокол сериализации ответа
public protocol IOSerializer: IOResponseSerializer & IODownloadResponseSerializer {}

/// Сериализатор по умолчанию
@frozen public struct DefaultSerializer: IOSerializer {
    
    public init() {}
}
