module uim.infrastructure.ros_service.application.usecases.list_qos_profiles;

import uim.infrastructure.ros_service.domain.entities.ros_message : RosQosProfile;
import uim.infrastructure.ros_service.domain.ports.dds.dds_gateway : IDdsGateway;

class ListQosProfilesUseCase {
    private IDdsGateway gateway;

    this(IDdsGateway gateway) {
        this.gateway = gateway;
    }

    RosQosProfile[] execute() {
        return gateway.listQosProfiles();
    }
}
