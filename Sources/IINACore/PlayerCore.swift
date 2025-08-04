//
//  PlayerCore.swift
//  iina
//
//  Created by lhc on 8/7/16.
//  Copyright © 2016 lhc. All rights reserved.
//

import Foundation

class PlayerCore {

  static var playerCoreCounter = 0

  // MARK: - Fields

  lazy var subsystem = Logger.makeSubsystem("player\(label!)")

  func log(_ message: @autoclosure () -> String, level: Logger.Level = .debug) {
    Logger.log(message, level: level, subsystem: subsystem)
  }

  var label: String!
  var disableUI = true // In headless mode, UI is always disabled

  let backgroundQueue: DispatchQueue
  let playlistQueue: DispatchQueue
  let thumbnailQueue: DispatchQueue

  @Atomic var backgroundQueueTicket = 0

  enum TicketExpiredError: Error {
    case ticketExpired
  }

  private var backgroundTaskInUse = false

  var mpv: MPVController!

  var receivedEndFileWhileLoading: Bool = false

  var events = EventController()
  lazy var info: PlaybackInfo = PlaybackInfo(self)

  var displayOSD: Bool = false

  let playerNumber: Int

  init() {
    playerNumber = PlayerCore.playerCoreCounter
    PlayerCore.playerCoreCounter += 1

    label = "\(playerNumber)"

    backgroundQueue = DispatchQueue(label: "IINAPlayerCoreTask\(playerNumber)", qos: .background)
    playlistQueue = DispatchQueue(label: "IINAPlaylistTask\(playerNumber)", qos: .utility)
    thumbnailQueue = DispatchQueue(label: "IINAPlayerCoreThumbnailTask\(playerNumber)", qos: .utility)

    self.mpv = MPVController(playerCore: self)

    startMPV()
  }

  // MARK: - Control

  private func open(_ url: URL?) {
    guard let url = url else {
      log("empty file path or url", level: .error)
      return
    }
    log("Open URL: \(url.absoluteString)")
    let isNetwork = !url.isFileURL
    let path = isNetwork ? url.absoluteString : url.path
    openPlayer(path: path, url: url, isNetwork: isNetwork)
  }

  @discardableResult
  func openURLs(_ urls: [URL]) -> Int? {
    guard !urls.isEmpty else { return 0 }
    let urls = Utility.resolveURLs(urls)

    let playableFiles = getPlayableFiles(in: urls)
    let count = playableFiles.count

    if count == 0 {
      return 0
    }

    open(playableFiles[0])

    playableFiles[1..<count].forEach { url in
      mpv.playlistAppend(url.isFileURL ? url.path : url.absoluteString)
    }

    return count
  }

  func openURL(_ url: URL) {
    openURLs([url])
  }

  func openURLString(_ str: String) {
    if str == "-" {
      openPlayer(path: str, url: URL(string: "stdin")!, isNetwork: false)
      return
    }
    if str.first == "/" {
      openURL(URL(fileURLWithPath: str))
    } else {
      var pstr = str
      if let encoded = str.addingPercentEncoding(withAllowedCharacters: .urlAllowed) {
        pstr = encoded
      }
      guard let url = URL(string: pstr) else {
        log("Cannot parse url for \(pstr)", level: .error)
        return
      }
      openURL(url)
    }
  }


  private func openPlayer(path: String, url: URL, isNetwork: Bool) {
    log("Opening \(path) in headless player")
    info.currentURL = url
    info.isNetworkResource = isNetwork
    info.audioTracks = []
    info.chapters = []
    info.playlist = []
    info.subTracks = []
    info.thumbnails = []
    info.thumbnailsReady = false
    info.videoDuration = nil
    info.videoHeight = nil
    info.videoPosition = nil
    info.videoTracks = []
    info.videoWidth = nil

    mpv.setFlag(MPVOption.PlaybackControl.pause, true, level: .verbose)

    info.justOpenedFile = true
    info.state = .loading
    mpv.command(.loadfile, args: [path], level: .verbose)
  }

  func startMPV() {
    mpv.mpvInit()
    events.emit(.init("mpv.initialized"))
  }

  func shutdown() {
    info.state = .shuttingDown
    guard !backgroundTaskInUse else { return }
    log("Shutting down")
    mpv.mpvQuit()
  }

  func mpvHasShutdown() {
    log("Player has shutdown")
    info.state = .shutDown
  }

  func togglePause(_ set: Bool? = nil) {
    info.state == .paused ? resume() : pause()
  }

  func pause() {
    guard info.state.active else { return }
    mpv.setFlag(MPVOption.PlaybackControl.pause, true, level: .verbose)
  }

  func resume() {
    mpv.setFlag(MPVOption.PlaybackControl.pause, false, level: .verbose)
  }

  func stop() {
    guard info.state != .shutDown else { return }
    if info.state != .idle {
      info.state = .stopping
    }
    guard info.state != .idle else { return }
    mpv.command(.stop, level: .verbose)
  }

  func seek(absoluteSecond: Double) {
    mpv.command(.seek, args: ["\(absoluteSecond)", "absolute+exact"])
  }

  // MARK: - Listeners

  func fileStarted(path: String) {
    guard info.state.active else { return }
    log("File started")
    info.justStartedFile = true
    info.currentURL = path.contains("://") ?
      URL(string: path.addingPercentEncoding(withAllowedCharacters: .urlAllowed) ?? path) :
      URL(fileURLWithPath: path)
    info.isNetworkResource = !info.currentURL!.isFileURL
    events.emit(.init("mpv.file-started"))
  }

  func fileLoaded() {
    guard info.state.active else { return }
    log("File loaded")

    info.state = .paused
    mpv.setFlag(MPVOption.PlaybackControl.pause, true, level: .verbose)

    let width = mpv.getInt(MPVProperty.width)
    let height = mpv.getInt(MPVProperty.height)
    let duration = mpv.getDouble(MPVProperty.duration)
    let pos = mpv.getDouble(MPVProperty.timePos)
    info.videoHeight = height
    info.videoWidth = width
    info.videoDuration = VideoTime(duration)
    info.videoPosition = VideoTime(pos)

    getTrackInfo()

    if !(info.justOpenedFile && /* Preference.bool(for: .pauseWhenOpen) */ true) {
      mpv.setFlag(MPVOption.PlaybackControl.pause, false, level: .verbose)
    }
  }

  func fileEnded(dueToStopCommand: Bool) {
    log("File ended. Due to stop command: \(dueToStopCommand)")
  }

  func pauseChanged(_ paused: Bool) {
    guard info.state.loaded else { return }
    if (info.state == .paused) != paused {
      info.state = paused ? .paused : .playing
    }
  }

  func playbackRestarted() {
    log("Playback restarted")
  }

  func idleActiveChanged() {
    log("Playback has stopped")
    info.state = .idle
  }

  func getTrackInfo() {
    info.audioTracks.removeAll(keepingCapacity: true)
    info.videoTracks.removeAll(keepingCapacity: true)
    info.$subTracks.withLock {
      $0.removeAll(keepingCapacity: true)
      let trackCount = mpv.getInt(MPVProperty.trackListCount)
      for index in 0..<trackCount {
        // Simplified track info fetching for CLI
        guard let trackTypeStr = mpv.getString(MPVProperty.trackListNType(index)),
              let trackType = MPVTrack.TrackType(rawValue: trackTypeStr) else { continue }

        let track = MPVTrack() // Using a dummy track object

        switch trackType {
        case .audio:
          info.audioTracks.append(track)
        case .video:
          info.videoTracks.append(track)
        case .sub:
          $0.append(track)
        default:
          break
        }
      }
    }
  }

  // MARK: - Utils

  func checkTicket(_ ticket: Int) throws {
    if backgroundQueueTicket != ticket {
      throw TicketExpiredError.ticketExpired
    }
  }

  func getPlayableFiles(in urls: [URL]) -> [URL] {
    var files: [URL] = []
    for url in urls {
        if url.isExistingDirectory {
            // For simplicity, don't recursively search directories in the CLI
            log("Skipping directory: \(url.path)")
        } else {
            if Utility.playableFileExt.contains(url.pathExtension.lowercased()) {
                files.append(url)
            }
        }
    }
    return files
  }
}
