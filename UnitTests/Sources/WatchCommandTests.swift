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
