module uim.infrastructure.ros_service.infrastructure.http.controllers.api_controller;

import uim.infrastructure.ros_service.application.dto.publish_command : PublishCommand;
import uim.infrastructure.ros_service.application.usecases.list_qos_profiles :
    ListQosProfilesUseCase;
import uim.infrastructure.ros_service.application.usecases.list_topics :
    ListTopicsUseCase;
import uim.infrastructure.ros_service.application.usecases.peek_topic_messages :
    PeekTopicMessagesUseCase;
import uim.infrastructure.ros_service.application.usecases.publish_message :
    PublishMessageUseCase;
import uim.infrastructure.ros_service.infrastructure.http.security.auth_guard : AuthGuard;
import std.conv : to;
import vibe.data.json : Json, parseJsonString, serializeToJsonString;
import vibe.http.common : HTTPStatus;
import vibe.http.router : URLRouter;
import vibe.http.server : HTTPServerRequest, HTTPServerResponse;
import vibe.stream.operations : readAllUTF8;

class ApiController {
    private PublishMessageUseCase publishUseCase;
    private ListTopicsUseCase listTopicsUseCase;
    private ListQosProfilesUseCase listQosProfilesUseCase;
    private PeekTopicMessagesUseCase peekTopicMessagesUseCase;
    private AuthGuard authGuard;

    this(
        PublishMessageUseCase publishUseCase,
        ListTopicsUseCase listTopicsUseCase,
        ListQosProfilesUseCase listQosProfilesUseCase,
        PeekTopicMessagesUseCase peekTopicMessagesUseCase,
        AuthGuard authGuard
    ) {
        this.publishUseCase = publishUseCase;
        this.listTopicsUseCase = listTopicsUseCase;
        this.listQosProfilesUseCase = listQosProfilesUseCase;
        this.peekTopicMessagesUseCase = peekTopicMessagesUseCase;
        this.authGuard = authGuard;
    }

    void registerRoutes(URLRouter router) {
        router.get("/health", &health);
        router.get("/v1/ros/topics", &listTopics);
        router.get("/v1/ros/qos", &listQosProfiles);
        router.get("/v1/ros/topics/*", &peekTopic);
        router.post("/v1/ros/publish", &publishMessage);
    }

    void health(HTTPServerRequest req, HTTPServerResponse res) {
        writeJson(res, "{ \"status\": \"ok\", \"service\": \"uim-ros-service\" }", HTTPStatus.ok);
    }

    void listTopics(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeApi(req, res)) {
            return;
        }

        writeJson(res, serializeToJsonString(listTopicsUseCase.execute()), HTTPStatus.ok);
    }

    void listQosProfiles(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeApi(req, res)) {
            return;
        }

        writeJson(res, serializeToJsonString(listQosProfilesUseCase.execute()), HTTPStatus.ok);
    }

    void peekTopic(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeApi(req, res)) {
            return;
        }

        auto path = req.requestPath.to!string;
        auto prefix = "/v1/ros/topics/";
        if (path.length <= prefix.length) {
            writeJson(res, "{ \"error\": \"topic is required\" }", HTTPStatus.badRequest);
            return;
        }

        auto topic = "/" ~ path[prefix.length .. $];
        auto messages = peekTopicMessagesUseCase.execute(topic, 20);
        writeJson(res, serializeToJsonString(messages), HTTPStatus.ok);
    }

    void publishMessage(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeApi(req, res)) {
            return;
        }

        try {
            auto payload = parseJsonString(req.bodyReader.readAllUTF8());
            auto result = publishUseCase.execute(
                PublishCommand(
                    requiredString(payload, "topic"),
                    requiredString(payload, "payload"),
                    optionalString(payload, "encoding", "json"),
                    optionalString(payload, "qosProfile", "default")
                )
            );

            auto status = result.success ? HTTPStatus.ok : HTTPStatus.badRequest;
            writeJson(res, serializeToJsonString(result), status);
        } catch (Exception ex) {
            writeJson(res, "{ \"error\": \"" ~ ex.msg ~ "\" }", HTTPStatus.badRequest);
        }
    }

    private string requiredString(Json j, string key) {
        if (!(key in j)) {
            throw new Exception(key ~ " is required");
        }

        auto value = j[key].get!string;
        if (value.length == 0) {
            throw new Exception(key ~ " cannot be empty");
        }
        return value;
    }

    private string optionalString(Json j, string key, string fallback) {
        if (!(key in j)) {
            return fallback;
        }
        return j[key].get!string;
    }

    private void writeJson(HTTPServerResponse res, string body_, HTTPStatus status) {
        res.writeBody(body_, cast(int) status, "application/json");
    }
}
