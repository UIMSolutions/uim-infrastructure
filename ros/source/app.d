module app;

import uim.infrastructure.ros_service.application.usecases.list_qos_profiles :
    ListQosProfilesUseCase;
import uim.infrastructure.ros_service.application.usecases.list_topics :
    ListTopicsUseCase;
import uim.infrastructure.ros_service.application.usecases.peek_topic_messages :
    PeekTopicMessagesUseCase;
import uim.infrastructure.ros_service.application.usecases.publish_message :
    PublishMessageUseCase;
import uim.infrastructure.ros_service.infrastructure.dds.inmemory_dds_gateway :
    InMemoryDdsGateway;
import uim.infrastructure.ros_service.infrastructure.http.controllers.api_controller :
    ApiController;
import uim.infrastructure.ros_service.infrastructure.http.controllers.web_controller :
    WebController;
import uim.infrastructure.ros_service.infrastructure.http.security.auth_guard :
    AuthGuard;
import core.stdc.stdlib : getenv;
import std.conv : to;
import std.exception : collectException;
import std.string : fromStringz, toStringz;
import vibe.vibe;

void main() {
    auto settings = new HTTPServerSettings;
    settings.port = readPort();
    settings.bindAddresses = [readBindAddress()];

    auto gateway = new InMemoryDdsGateway(
        readEnv("ROS_MIDDLEWARE", "simulated-dds"),
        readEnv("ROS_DOMAIN_ID", "0")
    );

    auto publishUseCase = new PublishMessageUseCase(gateway, readMaxPayloadBytes());
    auto listTopicsUseCase = new ListTopicsUseCase(gateway);
    auto listQosProfilesUseCase = new ListQosProfilesUseCase(gateway);
    auto peekTopicMessagesUseCase = new PeekTopicMessagesUseCase(gateway);

    auto authGuard = new AuthGuard(
        readEnv("AUTH_MODE", "none"),
        readEnv("AUTH_BEARER_TOKEN", ""),
        readEnv("TENANT_MODE", "optional"),
        readEnv("ALLOWED_TENANTS", "")
    );

    auto apiController = new ApiController(
        publishUseCase,
        listTopicsUseCase,
        listQosProfilesUseCase,
        peekTopicMessagesUseCase,
        authGuard
    );

    auto webController = new WebController(
        publishUseCase,
        listTopicsUseCase,
        listQosProfilesUseCase,
        peekTopicMessagesUseCase,
        authGuard
    );

    auto router = new URLRouter;
    apiController.registerRoutes(router);
    webController.registerRoutes(router);

    logInfo("ROS service starting on %s:%d", settings.bindAddresses[0], settings.port);
    listenHTTP(settings, router);
    runApplication();
}

private ushort readPort() {
    auto raw = getenv("PORT");
    if (raw is null) {
        return 8080;
    }

    ushort parsed;
    auto err = collectException(parsed = fromStringz(raw).to!ushort);
    return err is null ? parsed : cast(ushort) 8080;
}

private string readBindAddress() {
    auto raw = getenv("BIND_ADDRESS");
    return raw is null ? "0.0.0.0".idup : fromStringz(raw).idup;
}

private string readEnv(string key, string fallback) {
    auto raw = getenv(toStringz(key));
    return raw is null ? fallback.idup : fromStringz(raw).idup;
}

private size_t readMaxPayloadBytes() {
    auto raw = getenv("MAX_PAYLOAD_BYTES");
    if (raw is null) {
        return cast(size_t) (1024 * 1024);
    }

    size_t parsed;
    auto err = collectException(parsed = fromStringz(raw).to!size_t);
    if (err !is null || parsed == 0) {
        return cast(size_t) (1024 * 1024);
    }
    return parsed;
}
