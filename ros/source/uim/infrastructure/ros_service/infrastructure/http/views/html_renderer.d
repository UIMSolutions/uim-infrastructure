module uim.infrastructure.ros_service.infrastructure.http.views.html_renderer;

import uim.infrastructure.ros_service.domain.entities.ros_message :
    PublishResult, RosMessage, RosQosProfile;
import std.format : format;
import std.string : replace;

class HtmlRenderer {
    string renderHome(string[] topics, RosQosProfile[] qosProfiles) {
        string topicRows;
        foreach (topic; topics) {
            topicRows ~= "<tr><td>" ~ escapeHtml(topic) ~ "</td><td><a class=\"btn secondary\" href=\"/topics"
                ~ escapeHtml(topic) ~ "\">Open</a></td></tr>";
        }
        if (topicRows.length == 0) {
            topicRows = "<tr><td colspan=\"2\">No topics discovered.</td></tr>";
        }

        string qosRows;
        foreach (q; qosProfiles) {
            qosRows ~= format(
                "<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>",
                escapeHtml(q.name),
                escapeHtml(q.reliability),
                escapeHtml(q.durability),
                escapeHtml(format("%s", q.historyDepth))
            );
        }

        auto body = format(`
<section>
  <h1>ROS / ROS2 DDS Service</h1>
  <p>Clean + Hexagonal architecture service for topic publish/inspect workflows.</p>
  <p>
    <a class="btn" href="/publish">Publish Message</a>
    <a class="btn secondary" href="/health">Health</a>
  </p>
</section>
<section>
  <h2>Topics</h2>
  <table><thead><tr><th>Topic</th><th>Action</th></tr></thead><tbody>%s</tbody></table>
</section>
<section>
  <h2>QoS Profiles</h2>
  <table>
    <thead><tr><th>Name</th><th>Reliability</th><th>Durability</th><th>Depth</th></tr></thead>
    <tbody>%s</tbody>
  </table>
</section>
        `, topicRows, qosRows);

        return layout("ROS Service", body);
    }

    string renderPublishForm(
        string[] topics,
        RosQosProfile[] qosProfiles,
        string errorText = "",
        PublishResult* result = null,
        RosMessage[] recent = []
    ) {
        string topicOptions;
        foreach (topic; topics) {
            topicOptions ~= "<option value=\"" ~ escapeHtml(topic) ~ "\">" ~ escapeHtml(topic)
                ~ "</option>";
        }
        if (topicOptions.length == 0) {
            topicOptions = "<option value=\"/robot/status\">/robot/status</option>";
        }

        string qosOptions;
        foreach (q; qosProfiles) {
            qosOptions ~= "<option value=\"" ~ escapeHtml(q.name) ~ "\">" ~ escapeHtml(q.name)
                ~ "</option>";
        }

        string feedback;
        if (errorText.length > 0) {
            feedback ~= "<p class=\"notice error\">" ~ escapeHtml(errorText) ~ "</p>";
        }

        if (result !is null) {
            feedback ~= "<p class=\"notice " ~ (result.success ? "success" : "error") ~ "\">"
                ~ escapeHtml(result.success ? "Published" : "Publish failed")
                ~ " id=" ~ escapeHtml(result.messageId)
                ~ " transport=" ~ escapeHtml(result.transport)
                ~ "</p>";
        }

        string recentRows;
        foreach (msg; recent) {
            recentRows ~= format(
                "<tr><td>%s</td><td>%s</td><td>%s</td><td><pre>%s</pre></td></tr>",
                escapeHtml(msg.id),
                escapeHtml(msg.timestamp),
                escapeHtml(msg.qosProfile),
                escapeHtml(msg.payload)
            );
        }
        if (recentRows.length == 0) {
            recentRows = "<tr><td colspan=\"4\">No recent messages.</td></tr>";
        }

        auto body = format(`
<section>
  <h1>Publish ROS Message</h1>
  %s
  <form method="post" action="/publish">
    <label>Topic</label>
    <select name="topic">%s</select>
    <label>Encoding</label>
    <input type="text" name="encoding" value="json" />
    <label>QoS profile</label>
    <select name="qosProfile">%s</select>
    <label>Payload</label>
    <textarea name="payload" rows="12">{"cmd":"move","linear":0.2,"angular":0.0}</textarea>
    <button class="btn" type="submit">Publish</button>
  </form>
</section>
<section>
  <h2>Recent Messages</h2>
  <table>
    <thead><tr><th>ID</th><th>Timestamp</th><th>QoS</th><th>Payload</th></tr></thead>
    <tbody>%s</tbody>
  </table>
</section>
        `, feedback, topicOptions, qosOptions, recentRows);

        return layout("Publish", body);
    }

    string renderTopic(string topic, RosMessage[] messages) {
        string rows;
        foreach (msg; messages) {
            rows ~= format(
                "<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td><pre>%s</pre></td></tr>",
                escapeHtml(msg.id),
                escapeHtml(msg.timestamp),
                escapeHtml(msg.encoding),
                escapeHtml(msg.qosProfile),
                escapeHtml(msg.payload)
            );
        }

        if (rows.length == 0) {
            rows = "<tr><td colspan=\"5\">No messages for this topic.</td></tr>";
        }

        auto body = format(`
<section>
  <h1>Topic %s</h1>
  <p><a class="btn" href="/publish">Publish</a> <a class="btn secondary" href="/">Back</a></p>
  <table>
    <thead><tr><th>ID</th><th>Timestamp</th><th>Encoding</th><th>QoS</th><th>Payload</th></tr></thead>
    <tbody>%s</tbody>
  </table>
</section>
        `, escapeHtml(topic), rows);

        return layout("Topic", body);
    }

    private string layout(string title, string body) {
        return format(`
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>%s</title>
  <style>
    body {
      margin: 0;
      font-family: "IBM Plex Sans", "Segoe UI", sans-serif;
      background: linear-gradient(150deg, #eff6ff 0%%, #f8fafc 45%%, #ecfeff 100%%);
      color: #142336;
    }
    main {
      max-width: 1100px;
      margin: 2rem auto;
      padding: 0 1rem;
      display: grid;
      gap: 1rem;
    }
    section {
      background: #fff;
      border: 1px solid #d7e0ec;
      border-radius: 14px;
      box-shadow: 0 16px 30px rgba(20, 35, 54, 0.08);
      padding: 1.2rem;
    }
    table { width: 100%%; border-collapse: collapse; }
    th, td {
      text-align: left;
      border-bottom: 1px solid #e4ebf3;
      padding: 0.55rem;
      vertical-align: top;
    }
    label { display: block; margin: 0.7rem 0 0.2rem; font-weight: 600; }
    input, select, textarea {
      width: 100%%;
      box-sizing: border-box;
      border: 1px solid #bcccdc;
      border-radius: 8px;
      padding: 0.55rem;
      font: inherit;
    }
    .btn {
      display: inline-block;
      text-decoration: none;
      margin-top: 0.7rem;
      background: #155e75;
      color: #fff;
      border: 0;
      border-radius: 8px;
      padding: 0.6rem 0.95rem;
      cursor: pointer;
      font: inherit;
    }
    .btn.secondary { background: #334155; }
    .notice { border-radius: 8px; padding: 0.7rem; font-weight: 600; }
    .notice.error { background: #fee2e2; color: #7f1d1d; }
    .notice.success { background: #dcfce7; color: #14532d; }
    pre {
      margin: 0;
      background: #0b1220;
      color: #eaf0ff;
      border-radius: 8px;
      padding: 0.7rem;
      white-space: pre-wrap;
    }
  </style>
</head>
<body>
  <main>%s</main>
</body>
</html>
        `, escapeHtml(title), body);
    }

    private string escapeHtml(string value) {
        auto escaped = value.replace("&", "&amp;");
        escaped = escaped.replace("<", "&lt;");
        escaped = escaped.replace(">", "&gt;");
        escaped = escaped.replace("\"", "&quot;");
        escaped = escaped.replace("'", "&#39;");
        return escaped;
    }
}
