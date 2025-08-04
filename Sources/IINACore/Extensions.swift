//
//  Extensions.swift
//  iina
//
//  Created by lhc on 12/8/16.
//  Copyright © 2016 lhc. All rights reserved.
//

import Foundation
import CryptoKit

extension Array {
  subscript(at index: Index) -> Element? {
    if indices.contains(index) {
      return self[index]
    } else {
      return nil
    }
  }
}

extension Double {
  func prettyFormat() -> String {
    let rounded = (self * 1000).rounded() / 1000
    if rounded.truncatingRemainder(dividingBy: 1) == 0 {
      return "\(Int(rounded))"
    } else {
      return "\(rounded)"
    }
  }

  func roundedHalfDown() -> Double {
    let floor = floor(self)
    return self <= floor + 0.5 ? floor : ceil(self)
  }

  func roundedTo2Decimals() -> Double {
    let scaledUp = self * 1e2
    let scaledUpRounded = scaledUp.rounded(.up)
    let finalVal = scaledUpRounded / 1e2
    return finalVal
  }

  var groupedStringUpTo6Decimals: String {
    return fmtDecimalGroupingMaxFractionDigits6.string(from: self as NSNumber) ?? "NaN"
  }
}

extension Comparable {
  func clamped(to range: ClosedRange<Self>) -> Self {
    if self < range.lowerBound {
      return range.lowerBound
    } else if self > range.upperBound {
      return range.upperBound
    } else {
      return self
    }
  }
}

fileprivate let fmtDecimalGroupingMaxFractionDigits6: NumberFormatter = {
  let fmt = NumberFormatter()
  fmt.numberStyle = .decimal
  fmt.usesGroupingSeparator = true
  fmt.minimumFractionDigits = 0
  fmt.maximumFractionDigits = 6
  fmt.usesSignificantDigits = false
  return fmt
}()

extension Data {
  var md5: String { Insecure.MD5.hash(data: self).map { String(format: "%02x", $0) }.joined() }
}

extension String {
  var md5: String {
    get {
      return self.data(using: .utf8)!.md5
    }
  }

  var isDirectoryAsPath: Bool {
    get {
      var isDir: ObjCBool = false
      if FileManager.default.fileExists(atPath: self, isDirectory: &isDir) {
          return isDir.boolValue
      }
      return false
    }
  }

  var lowercasedPathExtension: String {
    return (self as NSString).pathExtension.lowercased()
  }
}


extension URL {
  var isExistingDirectory: Bool {
    return (try? self.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
  }
}

// Dummy protocol needed for a stub
protocol BitwiseCopyable {}

// StreamReader class that was likely in the original Extensions.swift
// From: https://stackoverflow.com/a/24574108/1271134
class StreamReader  {

    let encoding : String.Encoding
    let chunkSize : Int
    let fileHandle : FileHandle
    var buffer : Data
    let delimData : Data
    var atEof : Bool = false

    init?(path: String, delimiter: String = "\n", encoding : String.Encoding = .utf8, chunkSize : Int = 4096) {
        guard let fileHandle = FileHandle(forReadingAtPath: path),
            let delimData = delimiter.data(using: encoding) else {
                return nil
        }
        self.encoding = encoding
        self.chunkSize = chunkSize
        self.fileHandle = fileHandle
        self.buffer = Data(capacity: chunkSize)
        self.delimData = delimData
    }

    deinit {
        self.close()
    }

    func nextLine() -> String? {
        if atEof {
            return nil
        }

        while true {
            if let range = buffer.range(of: delimData) {
                let subData = buffer.subdata(in: 0..<range.lowerBound)
                let line = String(data: subData, encoding: encoding)
                buffer.replaceSubrange(0..<range.upperBound, with: [])
                return line
            }
            let tempData = fileHandle.readData(ofLength: chunkSize)
            if tempData.count == 0 {
                atEof = true
                if buffer.count > 0 {
                    let line = String(data: buffer, encoding: encoding)
                    buffer.count = 0
                    return line
                }
                return nil
            }
            buffer.append(tempData)
        }
    }

    func rewind() -> Void {
        fileHandle.seek(toFileOffset: 0)
        buffer.count = 0
        atEof = false
    }

    func close() -> Void {
        fileHandle.closeFile()
    }
}
