module uim.infrastructure.ros_service.application.usecases.publish_message;

import uim.infrastructure.ros_service.application.dto.publish_command : PublishCommand;
import uim.infrastructure.ros_service.domain.entities.ros_message :
    PublishRequest, PublishResult;
import uim.infrastructure.ros_service.domain.ports.dds.dds_gateway : IDdsGateway;

class PublishMessageUseCase {
    private IDdsGateway gateway;
    private size_t maxPayloadBytes;

    this(IDdsGateway gateway, size_t maxPayloadBytes = 1024 * 1024) {
        this.gateway = gateway;
        this.maxPayloadBytes = maxPayloadBytes == 0 ? cast(size_t) (1024 * 1024) : maxPayloadBytes;
    }

    PublishResult execute(PublishCommand command) {
        if (command.topic.length == 0) {
            throw new Exception("topic is required");
        }
        if (command.payload.length == 0) {
            throw new Exception("payload is required");
        }
        if (command.payload.length > maxPayloadBytes) {
            throw new Exception("payload exceeds MAX_PAYLOAD_BYTES");
        }

        auto request = PublishRequest(
            command.topic,
            command.payload,
            command.encoding.length == 0 ? "json" : command.encoding,
            command.qosProfile.length == 0 ? "default" : command.qosProfile
        );

        return gateway.publish(request);
    }
}

unittest {
    import std.exception : assertThrown;
    import uim.infrastructure.ros_service.domain.entities.ros_message :
        PublishRequest, PublishResult, RosMessage, RosQosProfile;

    class DummyGateway : IDdsGateway {
        override PublishResult publish(PublishRequest request) {
            return PublishResult(true, 200, "msg-1", "simulated-dds", "");
        }

        override string[] listTopics() {
            return [];
        }

        override RosQosProfile[] listQosProfiles() {
            return [];
        }

        override RosMessage[] pullRecent(string topic, uint limit) {
            return [];
        }
    }

    auto useCase = new PublishMessageUseCase(new DummyGateway, 32);
    assert(useCase.execute(PublishCommand("/t", "{}", "json", "default")).success);
    assertThrown!Exception(useCase.execute(PublishCommand("", "{}", "json", "default")));
    assertThrown!Exception(useCase.execute(PublishCommand("/t", "", "json", "default")));
}
