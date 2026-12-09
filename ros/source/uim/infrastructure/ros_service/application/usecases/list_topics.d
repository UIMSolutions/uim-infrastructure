module uim.infrastructure.ros_service.application.usecases.list_topics;

import uim.infrastructure.ros_service.domain.ports.dds.dds_gateway : IDdsGateway;

class ListTopicsUseCase {
    private IDdsGateway gateway;

    this(IDdsGateway gateway) {
        this.gateway = gateway;
    }

    string[] execute() {
        return gateway.listTopics();
    }
}
