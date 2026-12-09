module uim.infrastructure.ros_service.application.usecases.peek_topic_messages;

import uim.infrastructure.ros_service.domain.entities.ros_message : RosMessage;
import uim.infrastructure.ros_service.domain.ports.dds.dds_gateway : IDdsGateway;

class PeekTopicMessagesUseCase {
    private IDdsGateway gateway;

    this(IDdsGateway gateway) {
        this.gateway = gateway;
    }

    RosMessage[] execute(string topic, uint limit = 20) {
        if (topic.length == 0) {
            throw new Exception("topic is required");
        }

        auto clamped = limit == 0 ? 20 : limit;
        if (clamped > 200) {
            clamped = 200;
        }

        return gateway.pullRecent(topic, clamped);
    }
}
