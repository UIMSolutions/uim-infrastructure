module uim.infrastructure.dlang_formatter_service.infrastructure.http.security.auth_guard;

import std.string : split, startsWith, strip, toLower;
import vibe.http.server : HTTPServerRequest, HTTPServerResponse;

class AuthGuard {
    private string authMode;
    private string bearerToken;
    private string tenantMode;
    private string[string] tenantMap;

    this(string authMode, string bearerToken, string tenantMode, string allowedTenantsCsv) {
        this.authMode = authMode.toLower.strip;
        this.bearerToken = bearerToken.strip;
        this.tenantMode = tenantMode.toLower.strip;
        this.tenantMap = parseTenantMap(allowedTenantsCsv);
    }

    bool authorizeApi(HTTPServerRequest req, HTTPServerResponse res) {
        if (!isAuthorizedHeader(req.headers.get("Authorization", ""))) {
            res.writeBody("{ \"error\": \"unauthorized\" }", 401, "application/json");
            return false;
        }

        auto tenantId = req.headers.get("X-Tenant-Id", "").strip;
        if (!isTenantAllowed(tenantId)) {
            res.writeBody("{ \"error\": \"tenant_forbidden\" }", 403, "application/json");
            return false;
        }

        return true;
    }

    bool authorizeWeb(HTTPServerRequest req, HTTPServerResponse res) {
        if (!isAuthorizedHeader(req.headers.get("Authorization", ""))) {
            res.writeBody("<h1>401 Unauthorized</h1>", 401, "text/html; charset=utf-8");
            return false;
        }

        auto tenantId = req.headers.get("X-Tenant-Id", "").strip;
        if (!isTenantAllowed(tenantId)) {
            res.writeBody("<h1>403 Forbidden Tenant</h1>", 403, "text/html; charset=utf-8");
            return false;
        }

        return true;
    }

    bool isAuthorizedHeader(string authHeader) {
        if (authMode == "none" || authMode.length == 0) {
            return true;
        }

        auto token = extractBearerToken(authHeader);
        if (token.length == 0) {
            return false;
        }

        if (authMode == "bearer") {
            return bearerToken.length > 0 && token == bearerToken;
        }

        return false;
    }

    bool isTenantAllowed(string tenantId) {
        if (tenantMode == "optional" || tenantMode.length == 0) {
            if (tenantMap.length == 0) {
                return true;
            }

            if (tenantId.length == 0) {
                return true;
            }

            return (tenantId in tenantMap) !is null;
        }

        if (tenantMode == "required") {
            if (tenantId.length == 0) {
                return false;
            }
            if (tenantMap.length == 0) {
                return true;
            }
            return (tenantId in tenantMap) !is null;
        }

        return false;
    }

    private string extractBearerToken(string authHeader) {
        auto header = authHeader.strip;
        if (!header.startsWith("Bearer ")) {
            return "";
        }
        return header[7 .. $].strip;
    }

    private string[string] parseTenantMap(string source) {
        string[string] map;
        foreach (entry; split(source, ",")) {
            auto tenant = entry.strip;
            if (tenant.length > 0) {
                map[tenant] = tenant;
            }
        }
        return map;
    }
}

unittest {
    auto guard = new AuthGuard("none", "", "optional", "");
    assert(guard.isAuthorizedHeader(""));
    assert(guard.isTenantAllowed(""));
}

unittest {
    auto guard = new AuthGuard("bearer", "secret", "required", "team-a,team-b");
    assert(guard.isAuthorizedHeader("Bearer secret"));
    assert(!guard.isAuthorizedHeader("Bearer wrong"));
    assert(guard.isTenantAllowed("team-a"));
    assert(!guard.isTenantAllowed(""));
    assert(!guard.isTenantAllowed("unknown"));
}
