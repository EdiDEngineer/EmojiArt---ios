//
//  EmojiArtDocument.swift
//  EmojiArt
//
//  Created by Edidiong Ekong on 01/03/2023.
//

import SwiftUI
import Combine
import UniformTypeIdentifiers

// L14 a constant for our EmojiArt document type custom doc type.
extension UTType {
    static let emojiart = UTType(exportedAs: "edu.stanford.cs193p.emojiart")
}

//ReferenceFileDocument inherits obsrevableobject so only a viewmodel uses and  FileDocument for types to access in sceneds
// protocol to getand put in file.
class EmojiArtDocument: ReferenceFileDocument
{
    
    // L14
    // implementation of the ReferenceFileDocument protocol
    // this simple protocol is used to read/write EmojiArtDocument from/to a file
    // it replaces all the "autosaving" code we wrote in the past
    // DocumentGroup (in EmojiArtApp) depends on our implementing this protocol here
    // it also requires us to implement Undo (see Undo section below)
    
    // MARK: - ReferenceFileDocument
    
    static var readableContentTypes = [UTType.emojiart]// array of what can be read or written.
    static var writeableContentTypes = [UTType.emojiart]

    required init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            emojiArt = try EmojiArtModel(json: data)
            fetchBackgroundImageDataIfNecessary()
        } else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }
    // snapshot genreric ususually generic data, writing done in background thread
    func snapshot(contentType: UTType) throws -> Data {
        try emojiArt.json()
    }
    
    func fileWrapper(snapshot: Data, configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: snapshot)
    }
        
    
    @Published private(set) var emojiArt: EmojiArtModel {
        didSet {
          //autosave is done by defualt in ReferenceFileDocument   scheduleAutosave()
            if emojiArt.background != oldValue.background {
                fetchBackgroundImageDataIfNecessary()
            }
        }
    }
    
    private var autosaveTimer: Timer?
    
    private func scheduleAutosave() {
        autosaveTimer?.invalidate()
        autosaveTimer = Timer.scheduledTimer(withTimeInterval: Autosave.coalescingInterval, repeats: false) { _ in
            self.autosave()
        }
    }
    
    private struct Autosave {
        static let filename = "Autosaved.emojiart"
        static var url: URL? {
            let documentDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            return documentDirectory?.appendingPathComponent(filename)
        }
        static let coalescingInterval = 5.0
    }
    
    private func autosave() {
        if let url = Autosave.url {
            save(to: url)
        }
    }
    
    private func save(to url: URL) {
        let thisfunction = "\(String(describing: self)).\(#function)"
        do {
            let data: Data = try emojiArt.json()
            print("\(thisfunction) json = \(String(data: data, encoding: .utf8) ?? "nil")")
            try data.write(to: url)
            print("\(thisfunction) success!")
        } catch let encodingError where encodingError is EncodingError {
            print("\(thisfunction) couldn't encode EmojiArt as JSON because \(encodingError.localizedDescription)")
        } catch {
            print("\(thisfunction) error = \(error)")
        }
    }
    
    init() {
        emojiArt = EmojiArtModel()
//        if let url = Autosave.url, let autosavedEmojiArt = try? EmojiArtModel(url: url) {
//            emojiArt = autosavedEmojiArt
//            fetchBackgroundImageDataIfNecessary()
//        } else {
//            emojiArt = EmojiArtModel()
//    //        emojiArt.addEmoji("😀", at: (-200, -100), size: 80)
//    //        emojiArt.addEmoji("😷", at: (50, 100), size: 40)
//        }
    }
    
    var emojis: [EmojiArtModel.Emoji] { emojiArt.emojis }
    var background: EmojiArtModel.Background { emojiArt.background }
    
    // MARK: - Background
    
    @Published var backgroundImage: UIImage?
    @Published var backgroundImageFetchStatus = BackgroundImageFetchStatus.idle
    
    enum BackgroundImageFetchStatus: Equatable {
        case idle
        case fetching
        case failed(URL) // L12 added
    }
    
    private var backgroundImageFetchCancellable: AnyCancellable?
    
    private func fetchBackgroundImageDataIfNecessary() {
        backgroundImage = nil
        switch emojiArt.background {
        case .url(let url):
            // fetch the url
            backgroundImageFetchStatus = .fetching
            // if there's a fetch in progress, abandon it
            backgroundImageFetchCancellable?.cancel()
            let session = URLSession.shared //fetch over internet
            // get a publisher for this background image url
            let publisher = session.dataTaskPublisher(for: url)
                // change the publisher's output to be UIImage? instead of (Data, URLResponse)
                .map { (data, urlResponse) in UIImage(data: data) }
                // if the publisher fails, just set the UIImage? to nil changes failure mode to never
                .replaceError(with: nil)
                // be sure to have all subscribers do their work on the main queue
                .receive(on: DispatchQueue.main)
            // subscribe to the (modified) URLSession dataTaskPublisher
            backgroundImageFetchCancellable = publisher
                // execute this closure whenever that publisher publishes
                // (set our background image and fetch status)
            // .assign can use this. but sink to set status of load
                .sink { [weak self] image in
                    self?.backgroundImage = image
                    self?.backgroundImageFetchStatus = (image != nil) ? .idle : .failed(url)
                }
            
//            DispatchQueue.global(qos: .userInitiated).async {
//                let imageData = try? Data(contentsOf: url)
//                DispatchQueue.main.async { [weak self] in
//                    if self?.emojiArt.background == EmojiArtModel.Background.url(url) {
//                        self?.backgroundImageFetchStatus = .idle
//                        if imageData != nil {
//                            self?.backgroundImage = UIImage(data: imageData!)
//                        }
//                        // L12 note failure if we couldn't load background image
//                        if self?.backgroundImage == nil {
//                            self?.backgroundImageFetchStatus = .failed(url)
//                        }
//                    }
//                }
//            }
        case .imageData(let data):
            backgroundImage = UIImage(data: data)
        case .blank:
            break
        }
    }
    
    // MARK: - Intent(s)
    
    func setBackground(_ background: EmojiArtModel.Background, undoManager: UndoManager?) {
        undoablyPerform(operation: "Set Background", with: undoManager) {
            emojiArt.background = background
        }
        
    }
    
    func addEmoji(_ emoji: String, at location: (x: Int, y: Int), size: CGFloat, undoManager: UndoManager?) {
        undoablyPerform(operation: "Add \(emoji)", with: undoManager) {
        emojiArt.addEmoji(emoji, at: location, size: Int(size))
    }
    }
    
    func moveEmoji(_ emoji: EmojiArtModel.Emoji, by offset: CGSize, undoManager: UndoManager?) {
        if let index = emojiArt.emojis.index(matching: emoji) {
            undoablyPerform(operation: "Move", with: undoManager) {
                emojiArt.emojis[index].x += Int(offset.width)
                emojiArt.emojis[index].y += Int(offset.height)
            }
        }
    }
    
    func scaleEmoji(_ emoji: EmojiArtModel.Emoji, by scale: CGFloat, undoManager: UndoManager?) {
        if let index = emojiArt.emojis.index(matching: emoji) {
            undoablyPerform(operation: "Scale", with: undoManager) {
                emojiArt.emojis[index].size = Int((CGFloat(emojiArt.emojis[index].size) * scale).rounded(.toNearestOrAwayFromZero))
            }
        }
    }
    
    // L14
    // MARK: - Undo
    //must be implement undo fo reference document.
    // a helper function
    // it performs the given closure (doit)
    // but before it does, it grabs our Model into a local variable
    // and then after it performs doit, it registers and undo with UndoManager
    // that registered undo simply goes back to the copy of the Model in the local var
    // (it does that "going back" undoably which then makes redo work)
    
    private func undoablyPerform(operation: String, with undoManager: UndoManager? = nil, doit: () -> Void) {
        let oldEmojiArt = emojiArt
        doit()
        // undo
        undoManager?.registerUndo(withTarget: self) { myself in
            myself.undoablyPerform(operation: operation, with: undoManager) {
                myself.emojiArt = oldEmojiArt
            } // redo
        }
        undoManager?.setActionName(operation)
    }
}
