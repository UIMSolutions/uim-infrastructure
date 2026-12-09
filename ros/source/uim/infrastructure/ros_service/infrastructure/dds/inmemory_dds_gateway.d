module uim.infrastructure.ros_service.infrastructure.dds.inmemory_dds_gateway;

import uim.infrastructure.ros_service.domain.entities.ros_message :
    PublishRequest, PublishResult, RosMessage, RosQosProfile;
import uim.infrastructure.ros_service.domain.ports.dds.dds_gateway : IDdsGateway;
import std.algorithm.sorting : sort;
import std.datetime : Clock;
import std.conv : to;

class InMemoryDdsGateway : IDdsGateway {
    private string transport;
    private string domainId;
    private RosQosProfile[] qosProfiles;
    private RosMessage[][string] topicStore;
    private ulong sequence;

    this(string transport, string domainId) {
        this.transport = transport;
        this.domainId = domainId;
        this.qosProfiles = [
            RosQosProfile("default", "reliable", "volatile", 10),
            RosQosProfile("sensor", "best-effort", "volatile", 5),
            RosQosProfile("state", "reliable", "transient-local", 20)
        ];

        topicStore["/robot/status"] = [];
        topicStore["/robot/cmd_vel"] = [];
        topicStore["/diagnostics"] = [];
    }

    override PublishResult publish(PublishRequest request) {
        if (!(request.topic in topicStore)) {
            topicStore[request.topic] = [];
        }

        sequence += 1;
        auto id = "rosmsg-" ~ sequence.to!string;

        topicStore[request.topic] ~= RosMessage(
            id,
            request.topic,
            request.payload,
            request.encoding,
            Clock.currTime.toISOExtString(),
            request.qosProfile
        );

        return PublishResult(true, 200, id, transport ~ "(domain=" ~ domainId ~ ")", "");
    }

    override string[] listTopics() {
        string[] topics;
        foreach (topic, _; topicStore) {
            topics ~= topic;
        }
        topics.sort();
        return topics;
    }

    override RosQosProfile[] listQosProfiles() {
        return qosProfiles.dup;
    }

    override RosMessage[] pullRecent(string topic, uint limit) {
        if (!(topic in topicStore)) {
            return [];
        }

        auto source = topicStore[topic];
        if (source.length <= limit) {
            return source.dup;
        }

        return source[$ - limit .. $].dup;
    }
}

unittest {
    auto gateway = new InMemoryDdsGateway("simulated-dds", "0");
    auto result = gateway.publish(PublishRequest("/robot/status", "{}", "json", "default"));
    assert(result.success);
    assert(gateway.pullRecent("/robot/status", 10).length == 1);
}
