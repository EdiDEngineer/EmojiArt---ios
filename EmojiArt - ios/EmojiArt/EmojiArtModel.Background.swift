//
//  EmojiArtModel.Background.swift
//  EmojiArt
//
//  Created by Edidiong Ekong on 01/03/2023.
//

import Foundation

extension EmojiArtModel {
    enum Background: Equatable, Codable { // For enum with associated value, you need to conform enum from Equatable and all associated values should conform to Equatable.
        
        case blank
        case url(URL)
        case imageData(Data)
        // make codable init(:Decoder) && func encode(to encoder: Encoder)
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let url = try? container.decode(URL.self, forKey: .url) {
                self = .url(url)
            } else if let imageData = try? container.decode(Data.self, forKey: .imageData) {
                self = .imageData(imageData)
            } else {
                self = .blank
            }
        }
        
        enum CodingKeys: String, CodingKey {
            case url = "theURL"
            case imageData
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .url(let url): try container.encode(url, forKey: .url)
            case .imageData(let data): try container.encode(data, forKey: .imageData)
            case .blank: break
            }
        }
        
        
        var url: URL? {
            switch self {
            case .url(let url): return url
            default: return nil
            }
        }
        
        var imageData: Data? {
            switch self {
            case .imageData(let data): return data
            default: return nil
            }
        }
    }
}
