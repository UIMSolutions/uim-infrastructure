module uim.infrastructure.dlang_formatter_service.infrastructure.formatter.process_formatter_gateway;

import uim.infrastructure.dlang_formatter_service.domain.entities.format_result :
    FormatRequest, FormatResult, FormatterProfile;
import uim.infrastructure.dlang_formatter_service.domain.ports.formatter.formatter_gateway :
    IFormatterGateway;
import std.array : appender;
import std.exception : collectException;
import std.file : exists, mkdirRecurse, readText, rmdirRecurse, tempDir, write;
import std.path : buildPath;
import std.process : execute;
import std.random : uniform;
import std.string : join, replace;
import std.conv : to;

private alias ExecuteResult = typeof(execute(["true"]));

class ProcessFormatterGateway : IFormatterGateway {
    private uint timeoutSeconds;
    private size_t maxSourceBytes;
    private size_t maxFormattedBytes;

    this(uint timeoutSeconds = 5, size_t maxSourceBytes = 256 * 1024, size_t maxFormattedBytes = 1024 * 1024) {
        this.timeoutSeconds = timeoutSeconds == 0 ? 5 : timeoutSeconds;
        this.maxSourceBytes = maxSourceBytes == 0 ? cast(size_t) (256 * 1024) : maxSourceBytes;
        this.maxFormattedBytes = maxFormattedBytes == 0 ? cast(size_t) (1024 * 1024) : maxFormattedBytes;
    }

    override FormatResult format(FormatRequest request, FormatterProfile profile) {
        if (!isSourceWithinLimit(request.sourceCode)) {
            return FormatResult(
                false,
                413,
                "",
                "",
                "sourceCode exceeds configured MAX_SOURCE_BYTES",
                profile.executable
            );
        }

        auto workspace = buildPath(tempDir(), "uim-dlang-formatter-" ~ randomSuffix());
        mkdirRecurse(workspace);

        scope (exit) {
            if (workspace.length > 0) {
                collectException(rmdirRecurse(workspace));
            }
        }

        auto sourcePath = buildPath(workspace, sanitizeFileName(request.fileName));
        write(sourcePath, request.sourceCode);

        auto argList = profile.args ~ [sourcePath];
        auto command = [profile.executable] ~ argList;
        auto result = runCommandWithTimeout(command, timeoutSeconds);

        string formattedCode;
        if (result.status == 0) {
            if (result.output.length > 0) {
                formattedCode = result.output;
            } else if (exists(sourcePath)) {
                // Support formatters that rewrite the file in place.
                formattedCode = readText(sourcePath);
            } else {
                formattedCode = request.sourceCode;
            }
        }

        if (!isFormattedWithinLimit(formattedCode)) {
            return FormatResult(
                false,
                413,
                "",
                result.output,
                "formatted output exceeds configured MAX_FORMATTED_BYTES",
                join(command, " ")
            );
        }

        return FormatResult(
            result.status == 0,
            result.status,
            formattedCode,
            result.output,
            "",
            join(command, " ")
        );
    }

    bool isSourceWithinLimit(string sourceCode) {
        return sourceCode.length <= maxSourceBytes;
    }

    bool isFormattedWithinLimit(string sourceCode) {
        return sourceCode.length <= maxFormattedBytes;
    }

    private ExecuteResult runCommandWithTimeout(string[] command, uint timeoutSec) {
        if (timeoutSec == 0) {
            return execute(command);
        }

        auto timeoutCommand = ["timeout", "--signal=KILL", timeoutSec.to!string ~ "s"] ~ command;
        ExecuteResult wrappedResult;
        auto err = collectException(wrappedResult = execute(timeoutCommand));
        if (err is null) {
            return wrappedResult;
        }

        return execute(command);
    }

    private string sanitizeFileName(string raw) {
        auto name = raw.length == 0 ? "snippet.d" : raw;
        name = name.replace("/", "_").replace("\\", "_");
        return name;
    }

    private string randomSuffix() {
        auto buffer = appender!string();
        foreach (_; 0 .. 8) {
            buffer.put(cast(char) ('a' + uniform(0, 26)));
        }
        return buffer.data;
    }
}

unittest {
    auto gateway = new ProcessFormatterGateway(2, 4, 5);
    assert(gateway.isSourceWithinLimit("abcd"));
    assert(!gateway.isSourceWithinLimit("abcde"));
    assert(gateway.isFormattedWithinLimit("abcde"));
    assert(!gateway.isFormattedWithinLimit("abcdef"));
}
