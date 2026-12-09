module uim.infrastructure.ros_service.domain.ports.dds.dds_gateway;

import uim.infrastructure.ros_service.domain.entities.ros_message :
    PublishRequest, PublishResult, RosMessage, RosQosProfile;

interface IDdsGateway {
    PublishResult publish(PublishRequest request);
    string[] listTopics();
    RosQosProfile[] listQosProfiles();
    RosMessage[] pullRecent(string topic, uint limit);
}
