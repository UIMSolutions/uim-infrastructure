module uim.infrastructure.ros_service.application.dto.publish_command;

struct PublishCommand {
    string topic;
    string payload;
    string encoding;
    string qosProfile;
}
