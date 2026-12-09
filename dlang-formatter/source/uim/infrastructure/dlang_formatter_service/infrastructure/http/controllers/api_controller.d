module uim.infrastructure.dlang_formatter_service.infrastructure.http.controllers.api_controller;

import uim.infrastructure.dlang_formatter_service.application.dto.format_command :
    FormatCommand;
import uim.infrastructure.dlang_formatter_service.application.usecases.format_source :
    FormatSourceUseCase;
import uim.infrastructure.dlang_formatter_service.application.usecases.list_profiles :
    ListProfilesUseCase;
import uim.infrastructure.dlang_formatter_service.domain.entities.format_result :
    FormatRequest, FormatResult, FormatterProfile;
import uim.infrastructure.dlang_formatter_service.domain.ports.formatter.formatter_gateway :
    IFormatterGateway;
import uim.infrastructure.dlang_formatter_service.infrastructure.http.security.auth_guard :
    AuthGuard;
import vibe.data.json : Json, parseJsonString, serializeToJsonString;
import vibe.http.common : HTTPStatus;
import vibe.http.router : URLRouter;
import vibe.http.server : HTTPServerRequest, HTTPServerResponse;
import vibe.stream.operations : readAllUTF8;

class ApiController {
    private FormatSourceUseCase formatUseCase;
    private ListProfilesUseCase listProfilesUseCase;
    private AuthGuard authGuard;

    this(FormatSourceUseCase formatUseCase, ListProfilesUseCase listProfilesUseCase, AuthGuard authGuard) {
        this.formatUseCase = formatUseCase;
        this.listProfilesUseCase = listProfilesUseCase;
        this.authGuard = authGuard;
    }

    void registerRoutes(URLRouter router) {
        router.get("/health", &health);
        router.get("/v1/formatter/profiles", &listProfiles);
        router.post("/v1/formatter/format", &formatSource);
    }

    void health(HTTPServerRequest req, HTTPServerResponse res) {
        writeJson(res, "{ \"status\": \"ok\", \"service\": \"uim-dlang-formatter-service\" }", HTTPStatus.ok);
    }

    void listProfiles(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeApi(req, res)) {
            return;
        }

        writeJson(res, serializeToJsonString(listProfilesUseCase.execute()), HTTPStatus.ok);
    }

    void formatSource(HTTPServerRequest req, HTTPServerResponse res) {
        if (!authGuard.authorizeApi(req, res)) {
            return;
        }

        try {
            auto payload = parseJsonString(req.bodyReader.readAllUTF8());
            auto result = formatUseCase.execute(
                FormatCommand(
                    requiredString(payload, "sourceCode"),
                    optionalString(payload, "fileName", "snippet.d"),
                    optionalString(payload, "profile", "default")
                )
            );

            writeJson(res, serializeToJsonString(result), result.success ? HTTPStatus.ok : HTTPStatus.badRequest);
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

unittest {
    import vibe.data.json : parseJsonString;

    class DummyGateway : IFormatterGateway {
        override FormatResult format(FormatRequest request, FormatterProfile profile) {
            return FormatResult(
                true,
                0,
                request.sourceCode,
                "",
                "",
                profile.executable
            );
        }
    }

    auto profiles = [FormatterProfile("default", "dfmt", [])];
    auto useCase = new FormatSourceUseCase(
        new DummyGateway,
        profiles
    );
    auto listProfiles = new ListProfilesUseCase(profiles);
    auto controller = new ApiController(useCase, listProfiles, new AuthGuard("none", "", "optional", ""));

    auto j = parseJsonString(`{"sourceCode":"module x;","profile":"default"}`);
    assert(controller.requiredString(j, "sourceCode") == "module x;");
    assert(controller.optionalString(j, "fileName", "snippet.d") == "snippet.d");
}
