module uim.infrastructure.ros_service.domain.entities.ros_message;

struct RosQosProfile {
    string name;
    string reliability;
    string durability;
    uint historyDepth;
}

struct RosMessage {
    string id;
    string topic;
    string payload;
    string encoding;
    string timestamp;
    string qosProfile;
}

struct PublishRequest {
    string topic;
    string payload;
    string encoding;
    string qosProfile;
}

struct PublishResult {
    bool success;
    int statusCode;
    string messageId;
    string transport;
    string error;
}

unittest {
    auto q = RosQosProfile("sensor", "best-effort", "volatile", 10);
    assert(q.name == "sensor");
}
