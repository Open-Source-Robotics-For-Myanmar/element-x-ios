//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

@testable import ElementX
import Foundation
import Testing

struct WatchCommandTests {
    @Test("A payload with text is parsed as a voice command")
    func parseTextPayload() {
        let request = WatchCommandRequest(payload: ["text": "  hello  "])
        
        #expect(request == WatchCommandRequest(type: "voice_command", value: "hello"))
    }
    
    @Test("An action payload uses its explicit type")
    func parseActionPayload() {
        let request = WatchCommandRequest(payload: ["type": " message ", "action": "  hi  "])
        
        #expect(request == WatchCommandRequest(type: "message", value: "hi"))
    }
    
    @Test("A voice command is mapped to the AI prefix")
    func mapVoiceCommand() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "voice_command", value: "hello"))
        
        #expect(resolution == .message("!ai hello"))
    }
    
    @Test("An already prefixed AI prompt is left unchanged")
    func keepExistingAIPrefix() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "ai", value: "!ai hello"))
        
        #expect(resolution == .message("!ai hello"))
    }
    
    @Test("A command is mapped to the command prefix")
    func mapCommand() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "command", value: "uptime"))
        
        #expect(resolution == .message("!cmd uptime"))
    }
    
    @Test("A message is sent without a prefix")
    func mapMessage() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "message", value: "hello"))
        
        #expect(resolution == .message("hello"))
    }
    
    @Test("A status quick action is mapped to the AI status command")
    func mapQuickActionStatus() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "quick_action", value: "status"))
        
        #expect(resolution == .message("!ai status"))
    }
    
    @Test("A stop quick action is mapped to the AI stop command")
    func mapQuickActionStop() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "quick_action", value: "stop"))
        
        #expect(resolution == .message("!ai stop"))
    }
    
    @Test("A new session quick action is mapped to the AI new command")
    func mapQuickActionNew() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "quick_action", value: "new"))
        
        #expect(resolution == .message("!ai new"))
    }
    
    @Test("A help quick action is mapped to the AI help command")
    func mapQuickActionHelp() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "quick_action", value: "help"))
        
        #expect(resolution == .message("!ai help"))
    }
    
    @Test("An unknown quick action is rejected")
    func rejectUnknownQuickAction() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "quick_action", value: "summarize"))
        
        #expect(resolution == .failure("Unsupported quick action: summarize"))
    }
    
    @Test("A sync request replies ready when a room handler is registered")
    func syncReplyReady() {
        let reply = WatchCommandBridge.syncReply(handlerRegistered: true)
        
        #expect(reply.reply == "Ready")
        #expect(reply.status == "Synced")
    }
    
    @Test("A sync request replies unavailable when no room handler is registered")
    func syncReplyUnavailable() {
        let reply = WatchCommandBridge.syncReply(handlerRegistered: false)
        
        #expect(reply.reply == "No room open")
        #expect(reply.status == "Unavailable")
    }
    
    @Test("An unsupported command type is rejected")
    func rejectUnknownType() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "exec", value: "rm -rf"))
        
        #expect(resolution == .failure("Unsupported command: exec"))
    }
    
    @Test("An empty command is rejected")
    func rejectEmptyCommand() {
        let resolution = WatchCommandMapper.resolve(WatchCommandRequest(type: "voice_command", value: "   "))
        
        #expect(resolution == .failure("Empty command"))
    }
    
    @Test("A watch voice command is sent to the timeline with the AI prefix")
    func sendWatchVoiceCommand() async {
        let timelineController = TimelineControllerMock(.init(timelineItems: []))
        let viewModel = makeViewModel(timelineController: timelineController)
        
        let reply = await viewModel.sendWatchCommand(WatchCommandRequest(type: "voice_command", value: "hello"))
        
        #expect(reply == "Sent")
        #expect(timelineController.sendMessageHtmlInReplyToEventIDIntentionalMentionsCalled)
        let arguments = timelineController.sendMessageHtmlInReplyToEventIDIntentionalMentionsReceivedArguments
        #expect(arguments?.message == "!ai hello")
        #expect(arguments?.html == nil)
        #expect(arguments?.inReplyToEventID == nil)
        #expect(arguments?.intentionalMentions == .empty)
    }
    
    @Test("A quick action is sent to the timeline as an AI command")
    func sendWatchQuickAction() async {
        let timelineController = TimelineControllerMock(.init(timelineItems: []))
        let viewModel = makeViewModel(timelineController: timelineController)
        
        let reply = await viewModel.sendWatchCommand(WatchCommandRequest(type: "quick_action", value: "stop"))
        
        #expect(reply == "Sent")
        #expect(timelineController.sendMessageHtmlInReplyToEventIDIntentionalMentionsReceivedArguments?.message == "!ai stop")
    }
    
    @Test("An unsupported watch command is not sent")
    func rejectUnsupportedWatchCommand() async {
        let timelineController = TimelineControllerMock(.init(timelineItems: []))
        let viewModel = makeViewModel(timelineController: timelineController)
        
        let reply = await viewModel.sendWatchCommand(WatchCommandRequest(type: "exec", value: "rm -rf"))
        
        #expect(reply == "Unsupported command: exec")
        #expect(!timelineController.sendMessageHtmlInReplyToEventIDIntentionalMentionsCalled)
    }
    
    // MARK: - Helpers
    
    private func makeViewModel(timelineController: TimelineControllerProtocol) -> TimelineViewModel {
        TimelineViewModel(roomProxy: JoinedRoomProxyMock(.init(name: "")),
                          timelineController: timelineController,
                          userSession: UserSessionMock(.init(userSettings: .mock())),
                          mediaPlayerProvider: MediaPlayerProviderMock(),
                          userIndicatorController: UserIndicatorControllerMock(),
                          appMediator: AppMediatorMock(.init()),
                          analyticsService: AnalyticsServiceMock(.init()),
                          emojiProvider: EmojiProvider(userSettings: .mock()),
                          linkMetadataProvider: LinkMetadataProvider(userSession: UserSessionMock(.init())),
                          timelineControllerFactory: TimelineControllerFactoryMock(.init()))
    }
}
