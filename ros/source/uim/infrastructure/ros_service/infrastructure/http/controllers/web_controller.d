module uim.infrastructure.ros_service.infrastructure.http.controllers.web_controller;

import uim.infrastructure.ros_service.application.dto.publish_command : PublishCommand;
import uim.infrastructure.ros_service.application.usecases.list_qos_profiles :
    ListQosProfilesUseCase;
import uim.infrastructure.ros_service.application.usecases.list_topics :
    ListTopicsUseCase;
import uim.infrastructure.ros_service.application.usecases.peek_topic_messages :
    PeekTopicMessagesUseCase;
import uim.infrastructure.ros_service.application.usecases.publish_message :
    PublishMessageUseCase;
import uim.infrastructure.ros_service.domain.entities.ros_message :
    PublishResult, RosMessage;
import uim.infrastructure.ros_service.infrastructure.http.security.auth_guard : AuthGuard;
import uim.infrastructure.ros_service.infrastructure.http.views.html_renderer : HtmlRenderer;
import std.conv : to;
import std.string : replace, split;
import std.uri : decodeComponent;
import vibe.http.common : HTTPStatus;
import vibe.http.router : URLRouter;
import vibe.http.server : HTTPServerRequest, HTTPServerResponse;
import vibe.stream.operations : readAllUTF8;

class WebController {
    private PublishMessageUseCase publishUseCase;
    private ListTopicsUseCase listTopicsUseCase;
    private ListQosProfilesUseCase listQosProfilesUseCase;
    private PeekTopicMessagesUseCase peekTopicMessagesUseCase;
    private AuthGuard authGuard;
    private HtmlRenderer renderer;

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
        this.renderer = new HtmlRenderer();
    }

    void registerRoutes(URLRouter router) {
        router.get("/", &home);
        router.get("/publish", &publishForm);
        router.post("/publish", &publishSubmit);
        router.get("/topics/*", &topicView);
    }

    void home(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeWeb(req, res)) {
            return;
        }

        writeHtml(
            res,
            renderer.renderHome(
                listTopicsUseCase.execute(),
                listQosProfilesUseCase.execute()
            ),
            HTTPStatus.ok
        );
    }

    void publishForm(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeWeb(req, res)) {
            return;
        }

        writeHtml(
            res,
            renderer.renderPublishForm(
                listTopicsUseCase.execute(),
                listQosProfilesUseCase.execute()
            ),
            HTTPStatus.ok
        );
    }

    void topicView(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeWeb(req, res)) {
            return;
        }

        auto path = req.requestPath.to!string;
        auto prefix = "/topics/";
        if (path.length <= prefix.length) {
            writeHtml(res, renderer.renderTopic("", []), HTTPStatus.badRequest);
            return;
        }

        auto topic = "/" ~ path[prefix.length .. $];
        auto messages = peekTopicMessagesUseCase.execute(topic, 50);
        writeHtml(res, renderer.renderTopic(topic, messages), HTTPStatus.ok);
    }

    void publishSubmit(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeWeb(req, res)) {
            return;
        }

        try {
            auto form = parseForm(req.bodyReader.readAllUTF8());
            auto result = publishUseCase.execute(
                PublishCommand(
                    form.get("topic", ""),
                    form.get("payload", ""),
                    form.get("encoding", "json"),
                    form.get("qosProfile", "default")
                )
            );

            RosMessage[] messages;
            if (result.success) {
                messages = peekTopicMessagesUseCase.execute(form.get("topic", ""), 20);
            }

            auto status = result.success ? HTTPStatus.ok : HTTPStatus.badRequest;
            writeHtml(
                res,
                renderer.renderPublishForm(
                    listTopicsUseCase.execute(),
                    listQosProfilesUseCase.execute(),
                    "",
                    &result,
                    messages
                ),
                status
            );
        } catch (Exception ex) {
            writeHtml(
                res,
                renderer.renderPublishForm(
                    listTopicsUseCase.execute(),
                    listQosProfilesUseCase.execute(),
                    ex.msg
                ),
                HTTPStatus.badRequest
            );
        }
    }

    private string[string] parseForm(string body) {
        string[string] result;

        foreach (pair; body.split("&")) {
            if (pair.length == 0) {
                continue;
            }

            auto parts = pair.split("=");
            auto key = decodeForm(parts.length > 0 ? parts[0] : "");
            auto value = decodeForm(parts.length > 1 ? parts[1] : "");
            result[key] = value;
        }

        return result;
    }

    private string decodeForm(string value) {
        return decodeComponent(value.replace("+", " "));
    }

    private void writeHtml(HTTPServerResponse res, string html, HTTPStatus status) {
        res.writeBody(html, cast(int) status, "text/html; charset=utf-8");
    }
}
